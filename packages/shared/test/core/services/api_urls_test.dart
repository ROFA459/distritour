import 'package:distritour_shared/core/services/api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    customBaseUrl = '';
    Api.token = null;
  });

  group('Choix du serveur', () {
    test('sans session, plusieurs adresses sont essayées', () {
      final adresses = adressesCandidates(avecSession: false);

      expect(adresses.length, greaterThan(1));
      expect(adresses, contains('http://127.0.0.1:8088'));
    });

    test('avec une session, une seule adresse : celle qui a émis le jeton', () {
      customBaseUrl = 'http://127.0.0.1:8088';

      expect(adressesCandidates(avecSession: true), ['http://127.0.0.1:8088']);
    });

    test('une session ne bascule jamais vers un autre serveur', () {
      // Le bug corrigé : un appel lent (la tournée interroge OSRM) dépassait le
      // délai, l'app basculait sur une autre adresse, le jeton y était refusé
      // (401) et l'utilisateur se retrouvait déconnecté sur /welcome.
      customBaseUrl = 'http://127.0.0.1:8088';
      final avecSession = adressesCandidates(avecSession: true);

      for (final autre in adressesCandidates(avecSession: false)) {
        if (autre == 'http://127.0.0.1:8088') continue;
        expect(
          avecSession,
          isNot(contains(autre)),
          reason: '$autre ne doit pas être tenté pendant une session',
        );
      }
    });

    test('l’adresse retenue est nettoyée de son slash final', () {
      customBaseUrl = 'http://10.0.0.5:8088/';

      expect(baseUrl, 'http://10.0.0.5:8088');
    });
  });
}
