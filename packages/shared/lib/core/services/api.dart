import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String _configuredBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://100.109.241.111:8088',
);

const String _authBaseUrl = String.fromEnvironment(
  'API_AUTH_BASE_URL',
  defaultValue: 'http://100.127.193.109:8000',
);
const String _clientBaseUrl = String.fromEnvironment(
  'API_CLIENT_BASE_URL',
  defaultValue: 'http://100.97.98.52:8001',
);
const String _livreurBaseUrl = String.fromEnvironment(
  'API_LIVREUR_BASE_URL',
  defaultValue: 'http://100.86.107.34:8002',
);

String get baseUrl => _configuredBaseUrl
    .replaceAll(RegExp(r'\s+'), '')
    .replaceFirst(RegExp(r'/+$'), '');

String _serviceBaseUrl(String path) {
  final String configuredUrl;
  if (path.startsWith('/api/auth/')) {
    configuredUrl = _authBaseUrl;
  } else if (path.startsWith('/api/demandes/') ||
      path.startsWith('/api/notifications/')) {
    configuredUrl = _clientBaseUrl;
  } else if (path.startsWith('/api/tournee/') ||
      path.startsWith('/api/stock/')) {
    configuredUrl = _livreurBaseUrl;
  } else {
    configuredUrl = _configuredBaseUrl;
  }
  return configuredUrl
      .replaceAll(RegExp(r'\s+'), '')
      .replaceFirst(RegExp(r'/+$'), '');
}

class ApiException implements Exception {
  final int status; // 0 = no connection, 401 = login needed, 409 = conflict
  final String message;
  ApiException(this.status, this.message);
  @override
  String toString() => message;
}

/// كل الاتصال مع الـ backend بمكان واحد.
class Api {
  static String? token;
  static String? role; // "client" or "livreur"
  static int? userId;
  static Future<void> Function()? onSessionReady;
  static const _storage = FlutterSecureStorage();

  // ---------- session (survives app restart) ----------
  static Future<void> chargerSession() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token') ?? await _storage.read(key: 'access_token');
    role = p.getString('role');
    userId = p.getInt('userId');
    // Older builds stored whichever fallback host happened to answer first.
    await p.remove('customBaseUrl');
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
    }
  }

  static bool get connecte => token != null;

  static Future<void> deconnexion() async {
    token = role = userId = null;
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
    return 'Erreur $status';
  }

  static Future<dynamic> _requete(
    String methode,
    String chemin, {
    Map<String, dynamic>? corps,
    Map<String, String>? query,
  }) async {
    final isPublicAuthRoute =
        chemin == '/api/auth/login/' || chemin == '/api/auth/register/';
    if (!isPublicAuthRoute && token == null) {
      throw ApiException(401, 'Veuillez vous connecter.');
    }

    final serviceUrl = _serviceBaseUrl(chemin);
    final candidateUrls = [serviceUrl];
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
            r = await http
                .post(uri, headers: headers, body: body)
                .timeout(const Duration(seconds: 5));
            break;
          case 'PATCH':
            r = await http
                .patch(uri, headers: headers, body: body)
                .timeout(const Duration(seconds: 5));
            break;
          case 'DELETE':
            r = await http
                .delete(uri, headers: headers)
                .timeout(const Duration(seconds: 5));
            break;
          default:
            r = await http
                .get(uri, headers: headers)
                .timeout(const Duration(seconds: 5));
        }
        break;
      } catch (_) {
        continue;
      }
    }

    if (r == null) {
      throw ApiException(
        0,
        'Impossible de joindre le service API ($serviceUrl). '
        'Vérifiez Tailscale et que le service correspondant est démarré.',
      );
    }

    final texte = utf8.decode(r.bodyBytes);
    dynamic data;
    if (texte.isNotEmpty) {
      try {
        data = jsonDecode(texte);
      } catch (_) {}
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    if (r.statusCode == 401 && token != null) await deconnexion();
    throw ApiException(r.statusCode, _message(data, r.statusCode));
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
    token = d['access'];
    role = d['role'];
    userId = d['id'];
    await _sauverSession();
    return d;
  }

  static Future<Map> profil() async {
    return await _requete('GET', '/api/auth/me/');
  }

  static Future<Map> majProfil(Map<String, dynamic> champs) async {
    return await _requete('PATCH', '/api/auth/me/', corps: champs);
  }

  static Future<void> supprimerCompte() async {
    await _requete('DELETE', '/api/auth/me/');
    await deconnexion();
  }

  // ---------- client (commerçant) ----------
  /// lignes: [{"produit": "Eau", "quantite": 10, "unite": "caisse"}], urgence: aujourdhui | 48h | aucune
  static Future<Map> creerDemande({
    required List<Map<String, dynamic>> lignes,
    required double lat,
    required double lng,
    String urgence = 'aucune',
    String remarque = '',
  }) async {
    return await _requete(
      'POST',
      '/api/demandes/',
      corps: {
        'lignes': lignes,
        'lat': lat,
        'lng': lng,
        'urgence': urgence,
        'remarque': remarque,
      },
    );
  }

  static Future<List> mesDemandes({String? statut}) async {
    return await _requete(
      'GET',
      '/api/demandes/',
      query: statut == null ? null : {'statut': statut},
    );
  }

  static Future<void> annulerOuverte(int id) async {
    await _requete('DELETE', '/api/demandes/$id/');
  }

  static Future<void> annuler(int id, String motif) async {
    await _requete(
      'POST',
      '/api/demandes/$id/annuler/',
      corps: {'motif': motif},
    );
  }

  // ---------- livreur (distributeur) ----------
  static Future<List> demandesProches(
    double lat,
    double lng, {
    int rayon = 10,
  }) async {
    return await _requete(
      'GET',
      '/api/demandes/',
      query: {'lat': '$lat', 'lng': '$lng', 'rayon': '$rayon'},
    );
  }

  static Future<void> accepter(int id) async {
    await _requete('POST', '/api/demandes/$id/accepter/');
  }

  static Future<void> liberer(int id) async {
    await _requete('POST', '/api/demandes/$id/liberer/');
  }

  static Future<void> demarrerTournee() =>
      _requete('POST', '/api/demandes/demarrer/');

  static Future<void> livrer(int id) async {
    await _requete('POST', '/api/demandes/$id/livrer/');
  }

  static Future<List> acceptees() async {
    return await _requete('GET', '/api/demandes/acceptees/');
  }

  /// {stops: [...ordered...], distance_km, distance_non_optimisee_km, gain_km, source, avertissement}
  static Future<Map> tournee(
    double lat,
    double lng, {
    bool boucle = false,
  }) async {
    return await _requete(
      'GET',
      '/api/tournee/',
      query: {'lat': '$lat', 'lng': '$lng', if (boucle) 'boucle': '1'},
    );
  }

  // ---------- both ----------
  static Future<List> historique() async {
    return await _requete('GET', '/api/demandes/historique/');
  }

  static Future<Map> stats() async {
    return await _requete('GET', '/api/demandes/stats/');
  }

  static Future<void> evaluer(
    int id,
    int note, {
    String commentaire = '',
  }) async {
    await _requete(
      'POST',
      '/api/demandes/$id/evaluer/',
      corps: {'note': note, 'commentaire': commentaire},
    );
  }

  static Future<List> notifications() async {
    return await _requete('GET', '/api/notifications/');
  }

  static Future<void> lireNotification(int id) async {
    await _requete('POST', '/api/notifications/$id/lire/');
  }

  // ---------- stock ----------
  static Future<List> stock({bool faibleSeulement = false}) async {
    return await _requete(
      'GET',
      '/api/stock/',
      query: faibleSeulement ? {'faible': '1'} : null,
    );
  }

  static Future<Map> ajouterProduit(
    String produit,
    int quantite, {
    int seuilMin = 0,
  }) async {
    return await _requete(
      'POST',
      '/api/stock/',
      corps: {'produit': produit, 'quantite': quantite, 'seuil_min': seuilMin},
    );
  }

  static Future<Map> ajusterStock(
    int id,
    int delta, {
    String raison = '',
  }) async {
    return await _requete(
      'POST',
      '/api/stock/$id/ajuster/',
      corps: {'delta': delta, 'raison': raison},
    );
  }

  static Future<void> supprimerProduit(int id) async {
    await _requete('DELETE', '/api/stock/$id/');
  }
}
