import 'package:distritour_client/data/distributor_state.dart';
import 'package:distritour_client/data/merchant_state.dart';
import 'package:distritour_client/data/mock_distributor_repositories.dart';
import 'package:distritour_client/data/mock_merchant_repositories.dart';
import 'package:distritour_client/models/merchant_models.dart';
import 'package:distritour_client/routing/app_router.dart';
import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/services/api.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/distri_tour_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

MerchantDataController controleur({MockDemandeRepository? demandes}) =>
    MerchantDataController(
      demandes: demandes ?? MockDemandeRepository(),
      stock: MockStockRepository(),
      profil: MockProfilRepository(),
      distributeurs: MockDistributeurRepository(),
      notifications: MockNotificationRepository(),
      catalogue: MockCatalogueRepository(),
    );

void main() {
  group('Catalogue of the distributors', () {
    test('the shop reads the published products', () async {
      final state = controleur();
      await state.chargerCatalogue();

      expect(state.catalogueLoading, isFalse);
      expect(state.catalogueError, isNull);
      expect(state.catalogueItems, hasLength(4));
      final lait = state.produitCatalogue('101')!;
      expect(lait.nom, 'Lait UHT');
      expect(lait.distributeurNom, 'Distri Nord');
      expect(lait.disponible, 48);
      expect(lait.sousTitre, 'carton · Carton de 12 × 1 L');
    });

    test('an out-of-stock product is flagged', () async {
      final state = controleur();
      await state.chargerCatalogue();

      expect(state.produitCatalogue('103')!.enRupture, isTrue);
      expect(state.produitCatalogue('101')!.enRupture, isFalse);
    });

    test('searching narrows the list', () async {
      final state = controleur();
      await state.chargerCatalogue(recherche: 'lait');

      expect(
        state.catalogueItems.map((produit) => produit.nom),
        ['Lait UHT'],
      );
    });

    test('a request keeps the catalogue id and its distributor', () async {
      final demandes = MockDemandeRepository();
      final state = controleur(demandes: demandes);
      await state.chargerCatalogue();
      final lait = state.produitCatalogue('101')!;

      await state.creerDemande(
        Demande(
          id: 'brouillon',
          titre: lait.nom,
          date: 'Aujourd’hui',
          statut: StatutDemande.enAttente,
          distributeurId: lait.distributeurId,
          urgency: 'aujourdhui',
          lignes: [
            LigneDemande(
              produit: Produit(
                id: lait.id,
                nom: lait.nom,
                description: lait.unite,
              ),
              quantite: 6,
            ),
          ],
        ),
      );

      final envoyee = state.derniereDemande!;
      expect(envoyee.distributeurId, 7);
      expect(envoyee.lignes.single.produit.id, '101');
      expect(envoyee.lignes.single.quantite, 6);
    });
  });

  testWidgets('the shop picks a product, chooses a quantity and orders', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final demandes = MockDemandeRepository();
    final merchant = MerchantDataController(
      demandes: demandes,
      stock: MockStockRepository(),
      profil: MockProfilRepository(),
      distributeurs: MockDistributeurRepository(),
      notifications: MockNotificationRepository(),
      catalogue: MockCatalogueRepository(),
    )..load();

    Api.token = 'test-access-token';
    Api.role = 'client';
    Api.sessionChanges.value++;
    addTearDown(() {
      Api.token = null;
      Api.role = null;
      Api.sessionChanges.value++;
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: merchant),
          ChangeNotifierProvider(
            create: (_) => DistributorDataController(
              repository: MockDistributorRepository(demandes: demandes),
            ),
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

    appRouter.go(AppRoutes.nouvelleDemande);
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle demande'), findsOneWidget);

    // 1. open the catalogue
    await tester.tap(find.text('+ Ajouter un produit'));
    await tester.pumpAndSettle();
    expect(find.text('Ajouter un produit'), findsOneWidget);
    expect(find.text('Catalogue des distributeurs'), findsOneWidget);
    expect(find.textContaining('Distri Nord'), findsWidgets);
    expect(
      find.text('En rupture chez ce distributeur'),
      findsOneWidget,
      reason: 'Eau minérale is out of stock',
    );

    // 2. an out-of-stock product cannot be added
    final carteRupture = find
        .ancestor(
          of: find.text('Eau minérale'),
          matching: find.byType(AppCard),
        )
        .first;
    final boutonRupture = tester.widget<IconButton>(
      find.descendant(
        of: carteRupture,
        matching: find.byWidgetPredicate((widget) => widget is IconButton),
      ),
    );
    expect(boutonRupture.onPressed, isNull);

    // 3. add an available product
    final carteLait = find
        .ancestor(of: find.text('Lait UHT'), matching: find.byType(AppCard))
        .first;
    await tester.tap(
      find.descendant(of: carteLait, matching: find.byIcon(Icons.add_circle)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle demande'), findsOneWidget);
    expect(find.text('Distributeur : Distri Nord · 2.4 km'), findsOneWidget);
    expect(find.textContaining('48 carton(s) disponibles'), findsOneWidget);
    expect(
      find.text('Distri Nord réservera ces quantités en acceptant.'),
      findsOneWidget,
    );

    // 4. raise the quantity
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);

    // 5. send: the request carries the distributor and the catalogue id
    await tester.tap(find.text('Envoyer ma demande'));
    await tester.pumpAndSettle();

    final envoyee = merchant.derniereDemande!;
    expect(envoyee.distributeurId, 7);
    expect(envoyee.lignes.single.produit.id, '101');
    expect(envoyee.lignes.single.quantite, 3);
    expect(envoyee.urgency, 'aujourdhui');
    expect(tester.takeException(), isNull);
  });

  testWidgets('one request cannot mix two distributors', (tester) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final demandes = MockDemandeRepository();
    final merchant = MerchantDataController(
      demandes: demandes,
      stock: MockStockRepository(),
      profil: MockProfilRepository(),
      distributeurs: MockDistributeurRepository(),
      notifications: MockNotificationRepository(),
      catalogue: MockCatalogueRepository(),
    )..load();

    Api.token = 'test-access-token';
    Api.role = 'client';
    Api.sessionChanges.value++;
    addTearDown(() {
      Api.token = null;
      Api.role = null;
      Api.sessionChanges.value++;
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: merchant),
          ChangeNotifierProvider(
            create: (_) => DistributorDataController(
              repository: MockDistributorRepository(demandes: demandes),
            ),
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

    appRouter.go(AppRoutes.nouvelleDemande);
    await tester.pumpAndSettle();

    Future<void> ajouter(String produit) async {
      await tester.tap(find.text('+ Ajouter un produit'));
      await tester.pumpAndSettle();
      final carte = find
          .ancestor(of: find.text(produit), matching: find.byType(AppCard))
          .first;
      await tester.tap(
        find.descendant(of: carte, matching: find.byIcon(Icons.add_circle)),
      );
      await tester.pumpAndSettle();
    }

    await ajouter('Lait UHT'); // Distri Nord
    expect(find.text('Distributeur : Distri Nord · 2.4 km'), findsOneWidget);

    await ajouter('Sucre blanc'); // Proxi Distribution
    expect(
      find.textContaining('Une demande s’adresse à un seul distributeur'),
      findsOneWidget,
    );
    expect(
      find.text('Distributeur : Distri Nord · 2.4 km'),
      findsOneWidget,
      reason: 'the request stays on the first distributor',
    );
    expect(find.text('Sucre blanc'), findsNothing);
  });
}
