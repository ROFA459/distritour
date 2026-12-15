import 'dart:async';

import 'package:distritour_client/data/distributor_state.dart';
import 'package:distritour_client/data/mock_distributor_repositories.dart';
import 'package:distritour_client/data/mock_merchant_repositories.dart';
import 'package:distritour_client/models/distributor_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _PendingTourRepository extends MockDistributorRepository {
  _PendingTourRepository({required super.demandes});

  final tourneeCompleter = Completer<Tournee>();
  int tourneeCalls = 0;
  int arretsCalls = 0;

  @override
  Future<List<ProduitStock>> getStock() =>
      Future.error(StateError('stock offline'));

  @override
  Future<Tournee> getTournee() {
    tourneeCalls++;
    return tourneeCompleter.future;
  }

  @override
  Future<List<Arret>> getArrets() async {
    arretsCalls++;
    return [];
  }
}

void main() {
  test('requests load independently and the tour is fetched once', () async {
    final repository = _PendingTourRepository(
      demandes: MockDemandeRepository(),
    );
    final controller = DistributorDataController(repository: repository);
    addTearDown(controller.dispose);

    final loading = controller.load();
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(controller.demandes, isNotEmpty);
    expect(controller.demandesLoading, isFalse);
    expect(controller.tourneeLoading, isTrue);
    expect(controller.error, contains('stock offline'));
    expect(repository.tourneeCalls, 1);
    expect(repository.arretsCalls, 0);

    repository.tourneeCompleter.complete(
      const Tournee(
        stops: [],
        distanceKm: 0,
        durationMinutes: 0,
        isActive: false,
      ),
    );
    await loading;

    expect(controller.tourneeLoading, isFalse);
    expect(controller.loading, isFalse);
  });
}
