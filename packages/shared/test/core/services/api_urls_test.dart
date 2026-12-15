import 'package:distritour_shared/core/services/api.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    apiUrlForTesting = null;
    Api.token = null;
    Api.role = null;
    Api.refreshToken = null;
  });

  group('Choix du serveur', () {
    test('sans configuration, aucune adresse de secours n’est tentée', () {
      expect(adressesCandidates(avecSession: false), isEmpty);
    });

    test(
      'sans URL explicite, les requêtes échouent avec un message clair',
      () async {
        apiUrlForTesting = null;

        await expectLater(
          Api.stock(),
          throwsA(
            isA<ApiException>()
                .having((error) => error.status, 'status', 0)
                .having(
                  (error) => error.message,
                  'message',
                  'Aucune URL API configurée. Définissez API_URL au lancement.',
                ),
          ),
        );
      },
    );

    test(
      'une adresse locale n’est utilisée qu’après configuration explicite',
      () {
        apiUrlForTesting = 'http://127.0.0.1:8088';

        expect(adressesCandidates(avecSession: false), [
          'http://127.0.0.1:8088',
        ]);
      },
    );

    test('avec une session, le serveur qui a émis le jeton est conservé', () {
      apiUrlForTesting = 'https://api.example.test';

      expect(adressesCandidates(avecSession: true), [
        'https://api.example.test',
      ]);
    });

    test('une session ne bascule jamais vers un autre serveur', () {
      apiUrlForTesting = 'https://api.example.test';
      final avecSession = adressesCandidates(avecSession: true);

      expect(avecSession, ['https://api.example.test']);
      expect(avecSession, isNot(contains('http://127.0.0.1')));
    });

    test('l’adresse retenue est nettoyée de son slash final', () {
      apiUrlForTesting = 'https://api.example.test/';

      expect(baseUrl, 'https://api.example.test');
    });

    test('supprime une adresse legacy mémorisée', () async {
      SharedPreferences.setMockInitialValues({
        'baseUrl': 'http://100.109.241.111:8088',
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (_) async => null,
          );

      await Api.chargerSession();

      expect(baseUrl, isEmpty);
      expect(adressesCandidates(avecSession: false), isEmpty);
    });
  });
}
