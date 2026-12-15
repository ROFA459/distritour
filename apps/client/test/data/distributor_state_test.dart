import 'package:distritour_client/data/distributor_state.dart';
import 'package:distritour_client/data/distributor_repositories.dart';
import 'package:distritour_client/models/distributor_models.dart';
import 'package:distritour_client/models/merchant_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps requests visible when route data fails to load', () async {
    final controller = DistributorDataController(
      repository: _PartiallyUnavailableRepository(),
    );
    addTearDown(controller.dispose);

    await controller.load();

    expect(controller.demandes.map((item) => item.id), ['request-1']);
    expect(controller.error, contains('Arrêts'));
    expect(controller.error, contains('Tournée'));
    expect(controller.loading, isFalse);
  });
}

class _PartiallyUnavailableRepository implements DistributorRepository {
  @override
  Future<List<Demande>> getDemandes() async => [
    Demande(
      id: 'request-1',
      titre: 'Commande',
      date: '2026-12-15',
      statut: StatutDemande.enAttente,
      lignes: [],
    ),
  ];

  @override
  Future<List<Arret>> getArrets() async =>
      throw Exception('client service is unavailable');

  @override
  Future<List<ProduitStock>> getStock() async => [];

  @override
  Future<Tournee> getTournee() async =>
      throw Exception('routing service is unavailable');

  @override
  Future<ProfilDistributeur> getProfil() async => const ProfilDistributeur(
    telephone: '',
    vehicle: '',
    capacityKg: 100,
    serviceArea: '',
    maxSimultaneousRequests: 1,
  );

  @override
  Future<void> updateDemandeStatus(String id, StatutDemande status) =>
      throw UnimplementedError();

  @override
  Future<void> confirmerLivraison(String id) => throw UnimplementedError();

  @override
  Future<void> saveProduit(ProduitStock produit) => throw UnimplementedError();

  @override
  Future<ProfilDistributeur> updateProfil(ProfilDistributeur profil) =>
      throw UnimplementedError();

  @override
  Future<StatsPeriode> getStats(StatsPeriod period) =>
      throw UnimplementedError();

  @override
  Future<List<NotificationMerchant>> getNotifications() async => const [];

  @override
  Future<void> marquerNotificationLue(String id) => throw UnimplementedError();

  @override
  void setSearchRadius(double value) {}
}
