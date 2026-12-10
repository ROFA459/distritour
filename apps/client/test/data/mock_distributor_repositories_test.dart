import 'package:distritour_client/data/mock_distributor_repositories.dart';
import 'package:distritour_client/data/mock_merchant_repositories.dart';
import 'package:distritour_client/models/distributor_models.dart';
import 'package:distritour_client/models/merchant_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MockDistributorRepository', () {
    test(
      'shares request status changes with the merchant repository',
      () async {
        final merchantRepository = MockDemandeRepository();
        final distributorRepository = MockDistributorRepository(
          demandes: merchantRepository,
        );

        final request = (await distributorRepository.getDemandes()).first;
        await distributorRepository.updateDemandeStatus(
          request.id,
          StatutDemande.livree,
        );

        final merchantRequests = await merchantRepository.getDemandes();
        expect(
          merchantRequests.firstWhere((item) => item.id == request.id).statut,
          StatutDemande.livree,
        );
      },
    );

    test('derives stock status from quantity and alert threshold', () {
      const available = ProduitStock(
        id: '1',
        name: 'Lait',
        packaging: 'Carton',
        quantity: 11,
        alertThreshold: 10,
        unit: 'colis',
      );
      const low = ProduitStock(
        id: '2',
        name: 'Huile',
        packaging: 'Carton',
        quantity: 10,
        alertThreshold: 10,
        unit: 'colis',
      );
      const outOfStock = ProduitStock(
        id: '3',
        name: 'Eau',
        packaging: 'Pack',
        quantity: 0,
        alertThreshold: 10,
        unit: 'colis',
      );

      expect(available.status, StockStatus.available);
      expect(low.status, StockStatus.low);
      expect(outOfStock.status, StockStatus.outOfStock);
    });

    test('delivery updates merchant status, stock and statistics', () async {
      final merchantRepository = MockDemandeRepository();
      final distributorRepository = MockDistributorRepository(
        demandes: merchantRepository,
      );
      final request = (await distributorRepository.getDemandes()).firstWhere(
        (item) => item.id == '1',
      );

      await distributorRepository.updateDemandeStatus(
        request.id,
        StatutDemande.enCours,
      );
      expect((await distributorRepository.getArrets()).length, 4);

      await distributorRepository.confirmerLivraison(request.id);

      final updatedMerchantRequest = (await merchantRepository.getDemandes())
          .firstWhere((item) => item.id == request.id);
      final updatedStock = await distributorRepository.getStock();
      final updatedStats = await distributorRepository.getStats(
        StatsPeriod.week,
      );
      final tournee = await distributorRepository.getTournee();

      expect(updatedMerchantRequest.statut, StatutDemande.livree);
      expect(updatedStock.first.quantity, 36);
      expect(updatedStats.deliveries, 39);
      expect(tournee.deliveredCount, 1);
      expect(tournee.totalStops, 4);
    });
  });
}
