import 'dart:convert';

import 'package:distritour_shared/core/services/api.dart';
import 'package:distritour_shared/core/services/api_client.dart';
import 'package:distritour_shared/models/app_user.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final secureStorage = <String, String>{};

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    secureStorage.clear();
    apiUrlForTesting = 'https://api.example.test';
    Api.token = null;
    Api.refreshToken = null;
    Api.role = null;
    Api.userId = null;
    Api.httpClientForTesting = MockClient((_) async => http.Response('', 500));

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async {
            final arguments = Map<String, dynamic>.from(call.arguments as Map);
            final key = arguments['key'] as String?;
            switch (call.method) {
              case 'read':
                return key == null ? null : secureStorage[key];
              case 'write':
                secureStorage[key!] = arguments['value'] as String;
                return null;
              case 'delete':
                secureStorage.remove(key);
                return null;
              case 'deleteAll':
                secureStorage.clear();
                return null;
              default:
                return null;
            }
          },
        );
  });

  tearDown(() {
    Api.httpClientForTesting = http.Client();
    Api.token = null;
    Api.refreshToken = null;
    Api.role = null;
    Api.userId = null;
    apiUrlForTesting = null;
  });

  test(
    'login saves access and refresh tokens and authenticated calls send Bearer',
    () async {
      final authorizationHeaders = <String?>[];
      Api.httpClientForTesting = MockClient((request) async {
        if (request.url.path == '/api/auth/login/') {
          return http.Response(
            jsonEncode({
              'access': 'access.jwt.signature',
              'refresh': 'refresh.jwt.signature',
              'id': 42,
              'role': 'client',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        authorizationHeaders.add(
          request.headers.entries
              .where((entry) => entry.key.toLowerCase() == 'authorization')
              .map((entry) => entry.value)
              .firstOrNull,
        );
        return http.Response('[]', 200);
      });

      await ApiClient.login(
        'shop@example.test',
        'password',
        expectedRole: UserRole.merchant,
      );
      await Api.stock();

      expect(Api.token, 'access.jwt.signature');
      expect(Api.refreshToken, 'refresh.jwt.signature');
      expect(secureStorage['access_token'], 'access.jwt.signature');
      expect(secureStorage['refresh_token'], 'refresh.jwt.signature');
      expect(authorizationHeaders, ['Bearer access.jwt.signature']);

      Api.token = null;
      Api.refreshToken = null;
      Api.role = null;
      await Api.chargerSession();
      expect(Api.token, 'access.jwt.signature');
      expect(Api.refreshToken, 'refresh.jwt.signature');
      expect(Api.role, 'client');
    },
  );

  test(
    'refreshes an access token after a 401 and retries with the new token',
    () async {
      Api.token = 'expired.access';
      Api.refreshToken = 'valid.refresh';
      Api.role = 'client';
      var stockCalls = 0;
      final authorizationHeaders = <String?>[];

      Api.httpClientForTesting = MockClient((request) async {
        if (request.url.path == '/api/auth/refresh/') {
          return http.Response(
            jsonEncode({'access': 'renewed.access'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        authorizationHeaders.add(
          request.headers.entries
              .where((entry) => entry.key.toLowerCase() == 'authorization')
              .map((entry) => entry.value)
              .firstOrNull,
        );
        stockCalls++;
        return http.Response(
          stockCalls == 1 ? '{"detail":"Token expired"}' : '[]',
          stockCalls == 1 ? 401 : 200,
          headers: {'content-type': 'application/json'},
        );
      });

      await Api.stock();

      expect(authorizationHeaders, [
        'Bearer expired.access',
        'Bearer renewed.access',
      ]);
      expect(Api.token, 'renewed.access');
      expect(Api.connecte, isTrue);
    },
  );

  test(
    'surfaces refresh rejection body instead of hiding the server reason',
    () async {
      Api.token = 'bad.access';
      Api.refreshToken = 'bad.refresh';
      Api.role = 'client';
      Api.httpClientForTesting = MockClient((request) async {
        if (request.url.path == '/api/auth/refresh/') {
          return http.Response(
            '{"detail":"Refresh signature is invalid","code":"token_not_valid"}',
            401,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"detail":"Access token is invalid"}', 401);
      });

      await expectLater(
        Api.stock(),
        throwsA(
          isA<ApiException>()
              .having((error) => error.status, 'status', 401)
              .having(
                (error) => error.message,
                'message',
                'Refresh signature is invalid',
              ),
        ),
      );
      expect(Api.connecte, isFalse);
    },
  );

  test('a server error during refresh does not erase the session', () async {
    Api.token = 'access';
    Api.refreshToken = 'refresh';
    Api.role = 'client';
    Api.httpClientForTesting = MockClient((request) async {
      if (request.url.path == '/api/auth/refresh/') {
        return http.Response('{"detail":"Service unavailable"}', 503);
      }
      return http.Response('{"detail":"Access token invalid"}', 401);
    });

    await expectLater(
      Api.stock(),
      throwsA(
        isA<ApiException>()
            .having((error) => error.status, 'status', 503)
            .having((error) => error.message, 'message', 'Service unavailable'),
      ),
    );
    expect(Api.connecte, isTrue);
    expect(Api.token, 'access');
  });
}
