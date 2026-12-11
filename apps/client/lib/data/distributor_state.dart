import 'package:flutter/foundation.dart';
import 'package:distritour_shared/core/services/api.dart';

import '../models/distributor_models.dart';
import '../models/merchant_models.dart';
import 'distributor_repositories.dart';

class DistributorDataController extends ChangeNotifier {
  DistributorDataController({required this.repository}) {
    if (repository is ChangeNotifier) {
      _repositoryNotifier = repository as ChangeNotifier;
      _repositoryNotifier!.addListener(_refreshSharedData);
    }
  }

  final DistributorRepository repository;

  List<Demande> demandes = [];
  List<Arret> arrets = [];
  List<ProduitStock> stock = [];
  Tournee? tournee;
  ProfilDistributeur? profil;
  bool loading = false;
  double searchRadiusKm = 25;
  ChangeNotifier? _repositoryNotifier;
  bool _disposed = false;

  void setSearchRadius(double value) {
    searchRadiusKm = value;
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      final results = await Future.wait<Object>([
        repository.getDemandes(),
        repository.getArrets(),
        repository.getStock(),
        repository.getTournee(),
        repository.getProfil(),
      ]);
      demandes = results[0] as List<Demande>;
      arrets = results[1] as List<Arret>;
      stock = results[2] as List<ProduitStock>;
      tournee = results[3] as Tournee;
      profil = results[4] as ProfilDistributeur;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> updateDemandeStatus(String id, StatutDemande status) async {
    await repository.updateDemandeStatus(id, status);
    demandes = await repository.getDemandes();
    arrets = await repository.getArrets();
    tournee = await repository.getTournee();
    notifyListeners();
  }

  Future<void> confirmerLivraison(String id) async {
    await repository.confirmerLivraison(id);
    demandes = await repository.getDemandes();
    arrets = await repository.getArrets();
    stock = await repository.getStock();
    tournee = await repository.getTournee();
    notifyListeners();
  }

  Future<void> refreshStock() async {
    stock = await repository.getStock();
    notifyListeners();
  }

  Future<void> updateProfile(ProfilDistributeur updated) async {
    profil = await repository.updateProfil(updated);
    notifyListeners();
  }

  void _refreshSharedData() {
    _reloadSharedData();
  }

  Future<void> _reloadSharedData() async {
    final loaded = await Future.wait<Object>([
      repository.getDemandes(),
      repository.getArrets(),
      repository.getTournee(),
    ]);
    if (_disposed) return;
    demandes = loaded[0] as List<Demande>;
    arrets = loaded[1] as List<Arret>;
    tournee = loaded[2] as Tournee;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repositoryNotifier?.removeListener(_refreshSharedData);
    super.dispose();
  }
}
