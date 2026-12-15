import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/app_user.dart';
import 'api.dart';

export 'api.dart' show ApiException;

class ApiClient {
  ApiClient._();

  static String get currentBaseUrl => baseUrl;
  static const _storage = FlutterSecureStorage();

  static Future<String?> get accessToken async =>
      Api.token ?? await _storage.read(key: 'access_token');

  static Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    Api.token = access;
    Api.refreshToken = refresh;
    await _storage.write(key: 'access_token', value: access);
    await _storage.write(key: 'refresh_token', value: refresh);
  }

  static Future<void> logout() async {
    await Api.deconnexion();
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

    final rawData = await Api.connexion(normalizedUsername, password);
    final data = Map<String, dynamic>.from(rawData);
    final AppUser user;
    try {
      user = AppUser.fromJson(data);
    } on FormatException catch (error) {
      await logout();
      throw ApiException(0, error.message);
    }
    if (user.role != expectedRole) {
      await logout();
      throw ApiException(
        403,
        'Ce compte n’a pas le rôle requis pour cette application.',
      );
    }

    final access = data['access'];
    final refresh = data['refresh'];
    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty) {
      await logout();
      throw ApiException(502, 'Réponse de connexion sans jetons valides.');
    }
    await saveTokens(access: access, refresh: refresh);
    final loadSessionData = Api.onSessionReady;
    if (loadSessionData != null) unawaited(loadSessionData());
    return data;
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final serverRole = switch (role) {
      UserRole.merchant => 'client',
      UserRole.driver => 'livreur',
      _ => throw ApiException(400, 'Ce rôle ne peut pas créer de compte.'),
    };

    final payload = <String, dynamic>{
      'username': email.trim().toLowerCase(),
      'password': password,
      'role': serverRole,
      if (serverRole == 'client') 'nom_commerce': name.trim(),
    };

    await Api.inscription(payload);
    return await login(
      email.trim().toLowerCase(),
      password,
      expectedRole: role,
    );
  }

  static Future<Map<String, dynamic>> getMe() async {
    final rawData = await Api.profil();
    return Map<String, dynamic>.from(rawData);
  }
}
