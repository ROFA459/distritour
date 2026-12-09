import 'dart:convert';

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
    defaultValue: 'http://127.0.0.1:8001',
  );

  static const _storage = FlutterSecureStorage();

  static Future<String?> get accessToken => _storage.read(key: 'access_token');

  static Future<void> saveTokens(Map<String, dynamic> data) async {
    await _storage.write(key: 'access_token', value: data['access'] as String);
    await _storage.write(key: 'refresh_token', value: data['refresh'] as String);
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
    final response = await http.post(
      Uri.parse('$baseUrl/api/accounts/login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    final data = await _decode(response);
    await saveTokens(data);
    try {
      final user = AppUser.fromJson(await getMe());
      if (user.role != expectedRole) {
        throw ApiException('Ce compte n’a pas le rôle requis pour cette application.');
      }
    } on ApiException {
      await logout();
      rethrow;
    } on FormatException catch (error) {
      await logout();
      throw ApiException(error.message);
    } on http.ClientException {
      await logout();
      rethrow;
    }
    return data;
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final parts = name.trim().split(RegExp(r'\s+'));
    final response = await http.post(
      Uri.parse('$baseUrl/api/accounts/register/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': email,
        'email': email,
        'password': password,
        'first_name': parts.isEmpty ? '' : parts.first,
        'last_name': parts.length > 1 ? parts.sublist(1).join(' ') : '',
        'role': role.name,
      }),
    );
    final data = await _decode(response);
    await login(email, password, expectedRole: role);
    return data;
  }

  static Future<Map<String, dynamic>> getMe() async {
    return get('/api/accounts/me/');
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
    );
    return _decode(response);
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  static Future<Map<String, dynamic>> _decode(http.Response response) async {
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Réponse invalide du serveur (${response.statusCode}).');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = data['detail'];
      if (detail is String) throw ApiException(detail);
      throw ApiException(data.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join('\n'));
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
