import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Server answer deadline. The tour endpoint chains client_service then the
/// external routing service (OSRM), so it needs more than a couple of seconds.
const _delaiRequete = Duration(seconds: 20);

/// Fixed address, when given: `flutter run --dart-define=API_URL=http://...`.
const _apiUrlFromBuild = String.fromEnvironment('API_URL');

String? _apiUrlOverrideForTesting;

List<String> get _candidateBaseUrls {
  final configured = _apiUrlOverrideForTesting ?? _apiUrlFromBuild;
  final url = _sansSlashFinal(configured.trim());
  return url.isEmpty ? <String>[] : <String>[url];
}

String _sansSlashFinal(String url) => url.replaceFirst(RegExp(r'/$'), '');

String get baseUrl {
  final candidates = _candidateBaseUrls;
  return candidates.isEmpty ? '' : candidates.first;
}

@visibleForTesting
set apiUrlForTesting(String? url) => _apiUrlOverrideForTesting = url;

/// Addresses a request is allowed to try.
///
/// A session always stays on the explicitly configured server that issued its
/// token; the client never falls back to another environment or host.
@visibleForTesting
List<String> adressesCandidates({required bool avecSession}) =>
    _candidateBaseUrls;

class ApiException implements Exception {
  final int status; // 0 = no connection, 401 = login needed, 409 = conflict
  final String message;
  final Map<String, String> fieldErrors;
  ApiException(this.status, this.message, {this.fieldErrors = const {}});
  @override
  String toString() => message;
}

/// كل الاتصال مع الـ backend بمكان واحد.
class Api {
  static String? token;
  static String? role; // "client" or "livreur"
  static int? userId;
  static String? refreshToken;
  static final ValueNotifier<int> sessionChanges = ValueNotifier(0);

  /// Appelé une fois la session ouverte, pour ne charger que les données du
  /// rôle connecté au lieu de tout précharger avant même la connexion.
  static Future<void> Function()? onSessionReady;
  static const _storage = FlutterSecureStorage();
  static Future<void>? _refreshing;
  static http.Client _httpClient = http.Client();

  @visibleForTesting
  static set httpClientForTesting(http.Client client) {
    _httpClient = client;
  }

  // ---------- session (survives app restart) ----------
  static Future<void> chargerSession() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('customBaseUrl');
    await p.remove('baseUrl');
    token = await _storage.read(key: 'access_token') ?? p.getString('token');
    refreshToken = await _storage.read(key: 'refresh_token');
    role = p.getString('role');
    userId = p.getInt('userId');
    sessionChanges.value++;
  }

  static Future<void> _sauverSession() async {
    final p = await SharedPreferences.getInstance();
    if (token == null) {
      await p.remove('token');
      await p.remove('role');
      await p.remove('userId');
      await _storage.delete(key: 'access_token');
      await _storage.delete(key: 'refresh_token');
    } else {
      await p.setString('token', token!);
      await p.setString('role', role ?? '');
      await p.setInt('userId', userId ?? 0);
      await _storage.write(key: 'access_token', value: token!);
      if (refreshToken != null) {
        await _storage.write(key: 'refresh_token', value: refreshToken!);
      }
    }
    sessionChanges.value++;
  }

  static bool get connecte => token != null && role != null;

  static Future<void> deconnexion() async {
    token = role = userId = null;
    refreshToken = null;
    await _sauverSession();
  }

  // ---------- low level ----------
  static String _message(dynamic data, int status) {
    if (data is Map) {
      if (data['detail'] != null) return '${data['detail']}';
      // validation errors: {"produit": ["..."]}
      return data.entries
          .map(
            (e) =>
                '${e.key}: ${e.value is List ? (e.value as List).join(', ') : e.value}',
          )
          .join('\n');
    }
    if (data is List && data.isNotEmpty) return '${data.first}';
    if (data is String && data.isNotEmpty) return data;
    return 'Erreur $status';
  }

  static dynamic _decodeBody(List<int> bytes) {
    final texte = utf8.decode(bytes);
    if (texte.isEmpty) return null;
    try {
      return jsonDecode(texte);
    } catch (_) {
      return texte;
    }
  }

  static Map<String, String> _fieldErrors(dynamic data) {
    if (data is! Map) return const {};
    return {
      for (final entry in data.entries)
        if (entry.key != 'detail')
          entry.key.toString(): entry.value is List
              ? (entry.value as List).join(', ')
              : entry.value.toString(),
    };
  }

  static Future<void> _refreshSession() async {
    if (_refreshing != null) return _refreshing!;
    final pending = () async {
      final savedRefresh = refreshToken;
      if (savedRefresh == null || savedRefresh.isEmpty) {
        await deconnexion();
        throw ApiException(401, 'Votre session a expiré. Reconnectez-vous.');
      }

      try {
        final response = await _httpClient
            .post(
              Uri.parse('$baseUrl/api/auth/refresh/'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({'refresh': savedRefresh}),
            )
            .timeout(const Duration(seconds: 10));
        final data = _decodeBody(response.bodyBytes);
        if (response.statusCode < 200 || response.statusCode >= 300) {
          final message = _message(data, response.statusCode);
          if (kDebugMode) {
            debugPrint(
              'JWT refresh failed (HTTP ${response.statusCode}): $message',
            );
          }
          if (response.statusCode == 400 ||
              response.statusCode == 401 ||
              response.statusCode == 403) {
            await deconnexion();
          }
          throw ApiException(
            response.statusCode,
            message,
            fieldErrors: _fieldErrors(data),
          );
        }
        if (data is! Map ||
            data['access'] is! String ||
            (data['access'] as String).isEmpty) {
          throw ApiException(
            502,
            'Réponse de renouvellement de session invalide.',
          );
        }
        token = data['access'] as String;
        if (data['refresh'] is String) refreshToken = data['refresh'] as String;
        await _sauverSession();
      } on ApiException {
        rethrow;
      } on TimeoutException {
        throw ApiException(
          0,
          'Le serveur ne répond pas. Vérifiez votre connexion.',
        );
      } catch (_) {
        // SocketException on mobile/desktop, XHR failure on the web: dart:io
        // cannot be imported here or the web build stops compiling.
        throw ApiException(
          0,
          'Connexion impossible au serveur. Vérifiez votre réseau.',
        );
      }
    }();
    _refreshing = pending;
    try {
      await pending;
    } finally {
      _refreshing = null;
    }
  }

  static Future<dynamic> _requete(
    String methode,
    String chemin, {
    Map<String, dynamic>? corps,
    Map<String, String>? query,
    bool retriedAfterRefresh = false,
  }) async {
    final candidateUrls = adressesCandidates(avecSession: token != null);
    if (candidateUrls.isEmpty) {
      throw ApiException(
        0,
        'Aucune URL API configurée. Définissez API_URL au lancement.',
      );
    }
    http.Response? r;

    for (final host in candidateUrls) {
      final uri = Uri.parse('$host$chemin').replace(queryParameters: query);
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      final body = corps == null ? null : jsonEncode(corps);

      try {
        switch (methode) {
          case 'POST':
            r = await _httpClient
                .post(uri, headers: headers, body: body)
                .timeout(_delaiRequete);
            break;
          case 'PATCH':
            r = await _httpClient
                .patch(uri, headers: headers, body: body)
                .timeout(_delaiRequete);
            break;
          case 'DELETE':
            r = await _httpClient
                .delete(uri, headers: headers)
                .timeout(_delaiRequete);
            break;
          default:
            r = await _httpClient
                .get(uri, headers: headers)
                .timeout(_delaiRequete);
        }
        break;
      } catch (_) {
        continue;
      }
    }

    if (r == null) {
      throw ApiException(
        0,
        'Connexion impossible au serveur. Vérifiez que le serveur est démarré.',
      );
    }

    final data = _decodeBody(r.bodyBytes);
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    if (r.statusCode == 401 &&
        token != null &&
        chemin != '/api/auth/refresh/') {
      if (kDebugMode) {
        debugPrint('API $chemin returned HTTP 401: ${_message(data, 401)}');
      }
      if (!retriedAfterRefresh && refreshToken != null) {
        await _refreshSession();
        return _requete(
          methode,
          chemin,
          corps: corps,
          query: query,
          retriedAfterRefresh: true,
        );
      }
      await deconnexion();
    }
    throw ApiException(
      r.statusCode,
      _message(data, r.statusCode),
      fieldErrors: _fieldErrors(data),
    );
  }

  // ---------- account ----------
  static Future<void> inscription(Map<String, dynamic> champs) => _requete(
    'POST',
    '/api/auth/register/',
    corps: champs,
  ); // username, password, role, ...

  static Future<Map> connexion(String username, String password) async {
    final d = await _requete(
      'POST',
      '/api/auth/login/',
      corps: {'username': username, 'password': password},
    );
    if (d is! Map ||
        d['access'] is! String ||
        (d['access'] as String).isEmpty ||
        d['refresh'] is! String ||
        (d['refresh'] as String).isEmpty) {
      throw ApiException(502, 'Réponse de connexion sans jetons valides.');
    }
    token = d['access'] as String;
    refreshToken = d['refresh'] as String;
    role = d['role'];
    userId = d['id'];
    await _sauverSession();
    return d;
  }

  static Future<Map> profil() async => await _requete('GET', '/api/auth/me/');
  static Future<Map> majProfil(Map<String, dynamic> champs) async =>
      await _requete('PATCH', '/api/auth/me/', corps: champs);
  static Future<void> supprimerCompte() async {
    await _requete('DELETE', '/api/auth/me/');
    await deconnexion();
  }

  // ---------- catalogue (products published by the distributors) ----------
  /// [{id, produit, description, unite, quantite, distributeur_id, distributeur_nom,
  /// distributeur_tel, distributeur_vehicule, distance_km}]
  static Future<List> catalogue({
    String recherche = '',
    int? distributeur,
    double? lat,
    double? lng,
  }) async => await _requete(
    'GET',
    '/api/catalogue/',
    query: {
      if (recherche.isNotEmpty) 'q': recherche,
      if (distributeur != null) 'distributeur': '$distributeur',
      if (lat != null && lng != null) ...{'lat': '$lat', 'lng': '$lng'},
    },
  );

  // ---------- client (commerçant) ----------
  /// lignes: [{"produit": "Eau", "produit_id": 3, "quantite": 10, "unite": "caisse"}],
  /// urgence: aujourdhui | 48h | aucune. [distributeurId] addresses the request to one
  /// distributor: mandatory as soon as a line comes from their catalogue.
  static Future<Map> creerDemande({
    required List<Map<String, dynamic>> lignes,
    required double lat,
    required double lng,
    String urgence = 'aucune',
    String remarque = '',
    int? distributeurId,
  }) async => await _requete(
    'POST',
    '/api/demandes/',
    corps: {
      'lignes': lignes,
      'lat': lat,
      'lng': lng,
      'urgence': urgence,
      'remarque': remarque,
      'distributeur_id': ?distributeurId,
    },
  );

  static Future<List> mesDemandes({String? statut}) async => await _requete(
    'GET',
    '/api/demandes/',
    query: statut == null ? null : {'statut': statut},
  );

  static Future<Map> modifierDemande(
    int id, {
    required List<Map<String, dynamic>> lignes,
    required String urgence,
    required String remarque,
  }) async => await _requete(
    'PATCH',
    '/api/demandes/$id/',
    corps: {'lignes': lignes, 'urgence': urgence, 'remarque': remarque},
  );

  static Future<void> annulerOuverte(int id) =>
      _requete('DELETE', '/api/demandes/$id/');
  static Future<void> annuler(int id, String motif) =>
      _requete('POST', '/api/demandes/$id/annuler/', corps: {'motif': motif});

  // ---------- livreur (distributeur) ----------
  static Future<List> demandesProches(
    double lat,
    double lng, {
    int rayon = 10,
  }) async => await _requete(
    'GET',
    '/api/demandes/',
    query: {'lat': '$lat', 'lng': '$lng', 'rayon': '$rayon'},
  );

  static Future<void> accepter(int id) =>
      _requete('POST', '/api/demandes/$id/accepter/'); // 409 = already taken
  static Future<void> liberer(int id) =>
      _requete('POST', '/api/demandes/$id/liberer/');
  static Future<void> demarrerTournee() =>
      _requete('POST', '/api/demandes/demarrer/');
  static Future<void> livrer(int id) =>
      _requete('POST', '/api/demandes/$id/livrer/');
  static Future<List> acceptees() async =>
      await _requete('GET', '/api/demandes/acceptees/');

  /// {stops: [...ordered...], distance_km, distance_non_optimisee_km, gain_km, source, avertissement}
  static Future<Map> tournee(
    double lat,
    double lng, {
    bool boucle = false,
  }) async => await _requete(
    'GET',
    '/api/tournee/',
    query: {'lat': '$lat', 'lng': '$lng', if (boucle) 'boucle': '1'},
  );

  // ---------- both ----------
  static Future<List> historique() async =>
      await _requete('GET', '/api/demandes/historique/');
  static Future<Map> stats({String? period}) async => await _requete(
    'GET',
    '/api/demandes/stats/',
    query: period == null ? null : {'period': period},
  );
  static Future<void> evaluer(int id, int note, {String commentaire = ''}) =>
      _requete(
        'POST',
        '/api/demandes/$id/evaluer/',
        corps: {'note': note, 'commentaire': commentaire},
      );

  static Future<List> notifications() async =>
      await _requete('GET', '/api/notifications/');
  static Future<void> lireNotification(int id) =>
      _requete('POST', '/api/notifications/$id/lire/');

  // ---------- stock ----------
  static Future<List> stock({bool faibleSeulement = false}) async =>
      await _requete(
        'GET',
        '/api/stock/',
        query: faibleSeulement ? {'faible': '1'} : null,
      );
  static Future<Map> ajouterProduit(
    String produit,
    int quantite, {
    int seuilMin = 0,
    String unite = '',
    String description = '',
  }) async => await _requete(
    'POST',
    '/api/stock/',
    corps: {
      'produit': produit,
      'quantite': quantite,
      'seuil_min': seuilMin,
      'unite': unite,
      'description': description,
    },
  );
  static Future<Map> ajusterStock(
    int id,
    int delta, {
    String raison = '',
  }) async => await _requete(
    'POST',
    '/api/stock/$id/ajuster/',
    corps: {'delta': delta, 'raison': raison},
  );
  static Future<void> supprimerProduit(int id) =>
      _requete('DELETE', '/api/stock/$id/');

  static Future<Map> modifierProduitStock(
    int id, {
    required int quantite,
    required int seuilMinimum,
    String? unite,
    String? description,
  }) async => await _requete(
    'PATCH',
    '/api/stock/$id/',
    corps: {
      'quantite': quantite,
      'seuil_min': seuilMinimum,
      'unite': ?unite,
      'description': ?description,
    },
  );

  static Future<Map> capaciteLivreur() async =>
      await _requete('GET', '/api/demandes/capacite/');
}
