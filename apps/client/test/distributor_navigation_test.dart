import 'package:distritour_client/data/distributor_state.dart';
import 'package:distritour_client/data/merchant_state.dart';
import 'package:distritour_client/data/mock_distributor_repositories.dart';
import 'package:distritour_client/data/mock_merchant_repositories.dart';
import 'package:distritour_client/routing/app_router.dart';
import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/services/api.dart';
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
                catalogue: MockCatalogueRepository(),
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

      expect(tester.takeException(), isNull, reason: 'Route /welcome');
      expect(find.text('Commandez. Livrez.\nSans détour.'), findsOneWidget);

      await tester.ensureVisible(find.text('Se connecter'));
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();
      expect(find.text('Commerçant'), findsOneWidget);
      expect(find.text('Distributeur'), findsOneWidget);

      Api.token = 'test-access-token';
      Api.refreshToken = 'test-refresh-token';
      Api.role = 'client';
      Api.sessionChanges.value++;
      addTearDown(() {
        Api.token = null;
        Api.refreshToken = null;
        Api.role = null;
        Api.sessionChanges.value++;
      });

      appRouter.go(AppRoutes.accueil);
      await tester.pumpAndSettle();
      expect(find.text('Bonjour, Épicerie El Baraka'), findsOneWidget);

      for (final route in [
        AppRoutes.demandes,
        AppRoutes.nouvelleDemande,
        AppRoutes.ajouterProduit,
        AppRoutes.stock,
      ]) {
        appRouter.go(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Route $route');
      }

      Api.role = 'livreur';
      Api.sessionChanges.value++;

      const routes = [
        '/distributeur/demandes',
        '/distributeur/demandes/ouvertes',
        '/distributeur/demandes/rayon',
        '/distributeur/demandes/1',
        '/distributeur/tournee',
        '/distributeur/tournee/carte',
        '/distributeur/tournee/contacts',
        '/distributeur/tournee/arret/1/confirmer',
        '/distributeur/tournee/arret/1/validee',
        '/distributeur/tournee/arret/1/contact',
        '/distributeur/stock',
        '/distributeur/stock/ajouter',
        '/distributeur/stats',
        '/distributeur/stats/detail',
        '/distributeur/compte',
        '/distributeur/compte/profil',
        '/distributeur/compte/aide',
        '/distributeur/compte/parametres',
        '/distributeur/notifications',
      ];

      for (final route in routes) {
        appRouter.go(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Route $route');
      }

      appRouter.go('/distributeur/demandes');
      await tester.pumpAndSettle();
      expect(find.text('Demandes'), findsWidgets);
      expect(find.textContaining('demandes à traiter'), findsOneWidget);

      appRouter.go('/distributeur/demandes/ouvertes');
      await tester.pumpAndSettle();
      expect(find.text('Demandes ouvertes'), findsOneWidget);

      appRouter.go('/distributeur/tournee');
      await tester.pumpAndSettle();
      expect(find.text('Ma tournée'), findsOneWidget);

      appRouter.go('/distributeur/stock');
      await tester.pumpAndSettle();
      expect(find.text('Mon stock'), findsOneWidget);

      appRouter.go('/distributeur/stats');
      await tester.pumpAndSettle();
      expect(find.text('Statistiques'), findsOneWidget);

      appRouter.go('/distributeur/compte');
      await tester.pumpAndSettle();
      expect(find.text('Mon espace distributeur'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
