import 'dart:convert';
import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../models/app_user.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8088',
  );

  static const _storage = FlutterSecureStorage();
  static const _requestTimeout = Duration(seconds: 15);

  static Future<String?> get accessToken => _storage.read(key: 'access_token');

  static Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    await _storage.write(key: 'access_token', value: access);
    await _storage.write(key: 'refresh_token', value: refresh);
  }

  static Future<void> logout() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
  }

  static Future<Map<String, dynamic>> login(
    String username,
    String password, {
    required UserRole expectedRole,
  }) async {
    await logout();
    final trimmedUsername = username.trim();
    final normalizedUsername = trimmedUsername.contains('@')
        ? trimmedUsername.toLowerCase()
        : trimmedUsername;

    late http.Response response;
    try {
      response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': normalizedUsername,
              'password': password,
            }),
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw ApiException('Le serveur ne répond pas. Vérifiez votre connexion.');
    } on http.ClientException {
      throw ApiException('Impossible de contacter le serveur.');
    } catch (_) {
      throw ApiException('Erreur réseau lors de la connexion.');
    }

    final data = await _decode(response);
    final AppUser user;
    try {
      user = AppUser.fromJson(data);
    } on FormatException catch (error) {
      throw ApiException(error.message);
    }
    if (user.role != expectedRole) {
      throw ApiException(
        'Ce compte n’a pas le rôle requis pour cette application.',
      );
    }

    final access = data['access'];
    final refresh = data['refresh'];
    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty) {
      throw ApiException(
        'Le serveur n’a pas retourné les jetons JWT attendus.',
      );
    }
    await saveTokens(access: access, refresh: refresh);
    return data;
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final parts = name.trim().split(RegExp(r'\s+'));
    final serverRole = switch (role) {
      UserRole.merchant => 'client',
      UserRole.driver => 'livreur',
      _ => throw ApiException('Ce rôle ne peut pas créer de compte.'),
    };

    late http.Response response;
    try {
      response = await http
          .post(
            Uri.parse('$baseUrl/api/auth/register/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': email.trim().toLowerCase(),
              'email': email.trim(),
              'password': password,
              'first_name': parts.isEmpty ? '' : parts.first,
              'last_name': parts.length > 1 ? parts.sublist(1).join(' ') : '',
              'role': serverRole,
            }),
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw ApiException('Le serveur ne répond pas. Vérifiez votre connexion.');
    } on http.ClientException {
      throw ApiException('Impossible de contacter le serveur.');
    } catch (_) {
      throw ApiException('Erreur réseau lors de l’inscription.');
    }

    final data = await _decode(response);
    await login(email.trim().toLowerCase(), password, expectedRole: role);
    return data;
  }

  static Future<Map<String, dynamic>> getMe() async {
    final token = await accessToken;
    if (token == null) throw ApiException('Aucune session active.');
    try {
      final parts = token.split('.');
      if (parts.length != 3) throw const FormatException();
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      return jsonDecode(payload) as Map<String, dynamic>;
    } on FormatException {
      await logout();
      throw ApiException(
        'Le jeton de session est invalide. Veuillez vous reconnecter.',
      );
    } on TypeError {
      await logout();
      throw ApiException(
        'Le jeton de session est invalide. Veuillez vous reconnecter.',
      );
    }
  }

  static Future<Map<String, dynamic>> get(String path) async {
    await _ensureAccessTokenIsValid();
    final response = await http
        .get(Uri.parse('$baseUrl$path'), headers: await _headers())
        .timeout(_requestTimeout);
    if (response.statusCode == 401) await logout();
    return _decode(response);
  }

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    await _ensureAccessTokenIsValid();
    final response = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: await _headers(),
          body: jsonEncode(body),
        )
        .timeout(_requestTimeout);
    if (response.statusCode == 401) await logout();
    return _decode(response);
  }

  static Future<void> _ensureAccessTokenIsValid() async {
    final token = await accessToken;
    if (token == null) {
      throw ApiException('Veuillez vous connecter pour continuer.');
    }
    final claims = await getMe();
    final expiry = claims['exp'];
    if (expiry is! num ||
        DateTime.now().millisecondsSinceEpoch >= expiry * 1000) {
      await logout();
      throw ApiException('Votre session a expiré. Veuillez vous reconnecter.');
    }
  }

  static Future<Map<String, dynamic>> _decode(http.Response response) async {
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'Réponse invalide du serveur (${response.statusCode}).',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = data['detail'];
      if (detail is String) throw ApiException(detail);
      throw ApiException(
        data.entries.map((entry) => '${entry.key}: ${entry.value}').join('\n'),
      );
    }
    return data;
  }

  static Future<Map<String, String>> _headers() async {
    final token = await accessToken;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }
}
