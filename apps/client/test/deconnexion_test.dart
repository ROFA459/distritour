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
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Les deux stockages passent par des canaux de plateforme absents en test.
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null,
        );
    Api.token = 'test-access-token';
    Api.userId = 7;
  });

  tearDown(() {
    Api.token = null;
    Api.role = null;
    Api.userId = null;
    Api.sessionChanges.value++;
  });

  Future<void> ouvrir(WidgetTester tester, {required String role}) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Api.role = role;
    Api.sessionChanges.value++;

    final demandes = MockDemandeRepository();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => MerchantDataController(
              demandes: demandes,
              stock: MockStockRepository(),
              profil: MockProfilRepository(),
              distributeurs: MockDistributeurRepository(),
              notifications: MockNotificationRepository(),
              catalogue: MockCatalogueRepository(),
            )..load(),
          ),
          ChangeNotifierProvider(
            create: (_) => DistributorDataController(
              repository: MockDistributorRepository(demandes: demandes),
            )..load(),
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
  }

  Future<void> confirmerDeconnexion(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Se déconnecter').first);
    await tester.tap(find.text('Se déconnecter').first);
    await tester.pumpAndSettle();

    expect(
      find.text('Voulez-vous vraiment vous déconnecter ?'),
      findsOneWidget,
      reason: 'une confirmation est demandée avant de fermer la session',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Déconnexion'));
    await tester.pumpAndSettle();
  }

  testWidgets('le commerçant se déconnecte et revient sur l’accueil public', (
    tester,
  ) async {
    await ouvrir(tester, role: 'client');
    appRouter.go(AppRoutes.compte);
    await tester.pumpAndSettle();

    await confirmerDeconnexion(tester);

    // Le bug corrigé : le bouton allait sur /login sans vider la session, et le
    // routeur renvoyait aussitôt sur /accueil, donc rien ne semblait se passer.
    expect(Api.connecte, isFalse, reason: 'la session doit être fermée');
    expect(appRouter.state.matchedLocation, AppRoutes.welcome);
    expect(find.text('Se connecter'), findsWidgets);
  });

  testWidgets('le distributeur se déconnecte et revient sur l’accueil public', (
    tester,
  ) async {
    await ouvrir(tester, role: 'livreur');
    appRouter.go(AppRoutes.distributorAccount);
    await tester.pumpAndSettle();

    await confirmerDeconnexion(tester);

    expect(Api.connecte, isFalse);
    expect(appRouter.state.matchedLocation, AppRoutes.welcome);
  });

  testWidgets('annuler la confirmation garde la session ouverte', (
    tester,
  ) async {
    await ouvrir(tester, role: 'client');
    appRouter.go(AppRoutes.compte);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Se déconnecter').first);
    await tester.tap(find.text('Se déconnecter').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Annuler'));
    await tester.pumpAndSettle();

    expect(Api.connecte, isTrue);
    expect(appRouter.state.matchedLocation, AppRoutes.compte);
  });
}
