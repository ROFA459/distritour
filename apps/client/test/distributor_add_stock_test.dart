import 'package:distritour_client/data/distributor_state.dart';
import 'package:distritour_client/data/merchant_state.dart';
import 'package:distritour_client/data/mock_distributor_repositories.dart';
import 'package:distritour_client/data/mock_merchant_repositories.dart';
import 'package:distritour_client/models/distributor_models.dart';
import 'package:distritour_client/routing/app_router.dart';
import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/services/api.dart';
import 'package:distritour_shared/distri_tour_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Records what the screen asks the repository to save.
class _RepositoryEspion extends MockDistributorRepository {
  _RepositoryEspion({required super.demandes});

  final List<ProduitStock> enregistres = [];

  @override
  Future<void> saveProduit(ProduitStock produit) async {
    enregistres.add(produit);
    await super.saveProduit(produit);
  }
}

void main() {
  late _RepositoryEspion repository;

  Future<DistributorDataController> ouvrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final demandes = MockDemandeRepository();
    repository = _RepositoryEspion(demandes: demandes);
    final distributeur = DistributorDataController(repository: repository)
      ..load();

    Api.token = 'test-access-token';
    Api.role = 'livreur';
    Api.sessionChanges.value++;
    addTearDown(() {
      Api.token = null;
      Api.role = null;
      Api.sessionChanges.value++;
    });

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
            ),
          ),
          ChangeNotifierProvider.value(value: distributeur),
        ],
        child: DistriTourApp(
          title: 'DistriTour',
          appType: AppType.merchant,
          routerConfig: appRouter,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return distributeur;
  }

  Future<void> remplir(WidgetTester tester, String label, String valeur) async {
    final champ = find.ancestor(
      of: find.text(label),
      matching: find.byType(Column),
    );
    await tester.enterText(
      find.descendant(of: champ.first, matching: find.byType(TextField)),
      valeur,
    );
    await tester.pump();
  }

  testWidgets('un nouveau produit part sans identifiant, donc en création', (
    tester,
  ) async {
    final state = await ouvrir(tester);
    final avant = state.stock.length;

    appRouter.go(AppRoutes.distributorAddStock);
    await tester.pumpAndSettle();
    expect(find.text('Ajouter au stock'), findsOneWidget);

    await remplir(tester, 'Nom du produit', 'Semoule fine');
    await remplir(tester, 'Conditionnement', 'Sac de 10 kg');
    await remplir(tester, 'Unité de commande', 'sac');
    await remplir(tester, 'Quantité disponible', '25');
    await remplir(tester, 'Seuil d’alerte', '5');

    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();

    final envoye = repository.enregistres.single;
    // Le bug corrigé : l'écran fabriquait un microsecondsSinceEpoch, que le
    // repository prenait pour un vrai id de stock et envoyait en PATCH sur un
    // produit inexistant. Un id vide force bien la création.
    expect(
      envoye.id,
      isEmpty,
      reason: 'un id généré serait interprété comme une modification',
    );
    expect(int.tryParse(envoye.id), isNull);
    expect(envoye.name, 'Semoule fine');
    expect(envoye.quantity, 25);
    expect(envoye.alertThreshold, 5);
    expect(envoye.unit, 'sac');
    expect(envoye.packaging, 'Sac de 10 kg');
    expect(state.stock.length, avant + 1);
  });

  testWidgets('modifier un produit existant conserve son identifiant', (
    tester,
  ) async {
    final state = await ouvrir(tester);
    final existant = state.stock.first;

    appRouter.go(AppRoutes.distributorAddStock, extra: existant);
    await tester.pumpAndSettle();
    expect(find.text('Modifier le produit'), findsOneWidget);

    await remplir(tester, 'Quantité disponible', '99');
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();

    final envoye = repository.enregistres.single;
    expect(envoye.id, existant.id, reason: 'c’est une modification');
    expect(envoye.quantity, 99);
  });
}
