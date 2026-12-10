import 'package:distritour_client/data/distributor_state.dart';
import 'package:distritour_client/data/merchant_state.dart';
import 'package:distritour_client/data/mock_distributor_repositories.dart';
import 'package:distritour_client/data/mock_merchant_repositories.dart';
import 'package:distritour_client/routing/app_router.dart';
import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/distri_tour_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'distributor routes and requested demo flows work on a small screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final merchantRequests = MockDemandeRepository();
      final distributorRepository = MockDistributorRepository(
        demandes: merchantRequests,
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => MerchantDataController(
                demandes: merchantRequests,
                stock: MockStockRepository(),
                profil: MockProfilRepository(),
                distributeurs: MockDistributeurRepository(),
                notifications: MockNotificationRepository(),
              )..load(),
            ),
            ChangeNotifierProvider(
              create: (_) =>
                  DistributorDataController(repository: distributorRepository)
                    ..load(),
            ),
          ],
          child: DistriTourApp(
            title: 'DistriTour',
            appType: AppType.merchant,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'Route /accueil');
      expect(find.text('Bon retour !'), findsNothing);
      expect(find.text('Bonjour, Épicerie El Baraka'), findsOneWidget);

      const routes = [
        '/distributeur/demandes',
        '/distributeur/demandes/ouvertes',
        '/distributeur/tournee',
        '/distributeur/tournee/carte',
        '/distributeur/tournee/contacts',
        '/distributeur/stock',
        '/distributeur/stock/ajouter',
        '/distributeur/stats',
        '/distributeur/stats/detail',
        '/distributeur/compte',
        '/distributeur/compte/profil',
        '/distributeur/notifications',
        '/distributeur/demande/d1',
        '/distributeur/demande/o2/accepter',
        '/distributeur/rayon',
        '/distributeur/arret/d1/confirmer',
        '/distributeur/arret/d1/validee',
        '/distributeur/arret/d1/contact',
      ];

      for (final route in routes) {
        appRouter.go(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Route $route');
      }

      appRouter.go('/distributeur/demandes');
      await tester.pumpAndSettle();
      expect(find.text('Épicerie El Baraka'), findsOneWidget);
      expect(find.text('Supérette Nour'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Kiosque de la Place'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Kiosque de la Place'), findsOneWidget);

      await tester.tap(find.text('Voir les demandes ouvertes (2)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Boulangerie Amine'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accepter la demande'));
      await tester.pumpAndSettle();
      expect(find.text('1 620 kg'), findsOneWidget);
      expect(find.text('Capacité : 1 500 kg'), findsOneWidget);
      await tester.tap(find.text('Accepter quand même'));
      await tester.pumpAndSettle();
      expect(find.text('Boulangerie Amine'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Préparer la tournée'));
      await tester.pumpAndSettle();
      expect(find.text('Ma tournée'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ouvrir la carte'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Ouvrir la carte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Valider la livraison'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer les 3 produits livrés'));
      await tester.pumpAndSettle();
      expect(find.text('Livraison validée'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Livraison validée'), findsOneWidget);
      await tester.tap(find.text('Terminer ce parcours'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(find.text('1 / 4 livrés'), findsOneWidget);

      await tester.tap(find.text('Stock').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('+ Ajouter un produit'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('+ Ajouter un produit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Produit démo');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Carton de démonstration',
      );
      await tester.tap(find.text('Enregistrer le produit'));
      await tester.pumpAndSettle();
      expect(find.text('Produit démo'), findsOneWidget);
      expect(find.text('4 alertes de réapprovisionnement'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Stats').last);
      await tester.pumpAndSettle();
      expect(find.text('Statistiques'), findsOneWidget);
      await tester.tap(find.text('Mois'));
      await tester.pumpAndSettle();
      expect(find.text('152'), findsOneWidget);
      await tester.tap(find.text('Année'));
      await tester.pumpAndSettle();
      expect(find.text('1 636'), findsOneWidget);
      await tester.tap(find.text('Mois'));
      await tester.pumpAndSettle();
      appRouter.go('/distributeur/stats/detail');
      await tester.pumpAndSettle();
      expect(find.text('Détail des statistiques'), findsOneWidget);
      expect(find.text('36 livraisons'), findsOneWidget);
      expect(find.text('37 livraisons'), findsOneWidget);
      expect(find.text('41 livraisons'), findsOneWidget);
      expect(find.text('38 livraisons'), findsOneWidget);

      appRouter.go('/distributeur/stats');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mon profil'));
      await tester.pumpAndSettle();
      expect(find.text('Informations de votre activité'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(2), '0');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Capacité et limite doivent être des nombres supérieurs à 0.',
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextFormField).at(2), '1600');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.text('Profil enregistré'), findsOneWidget);

      appRouter.go('/distributeur/demandes/ouvertes');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.notifications_none));
      await tester.pumpAndSettle();
      expect(find.text('Notifications'), findsOneWidget);
      appRouter.go('/distributeur/demandes/ouvertes');
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Kiosque de la Place'));
      await tester.pumpAndSettle();
      expect(
        find.text('Demande déjà prise par un autre distributeur'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
