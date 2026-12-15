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
  String? error;
  double searchRadiusKm = 25;
  ChangeNotifier? _repositoryNotifier;
  bool _disposed = false;

  void setSearchRadius(double value) {
    searchRadiusKm = value;
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    final errors = <String>[];
    await Future.wait([
      _loadSection('Demandes', () async {
        demandes = await repository.getDemandes();
      }, errors),
      _loadSection('Arrêts', () async {
        arrets = await repository.getArrets();
      }, errors),
      _loadSection('Stock', () async {
        stock = await repository.getStock();
      }, errors),
      _loadSection('Tournée', () async {
        tournee = await repository.getTournee();
      }, errors),
      _loadSection('Profil', () async {
        profil = await repository.getProfil();
      }, errors),
    ]);
    error = errors.isEmpty ? null : errors.join('\n');
    loading = false;
    notifyListeners();
  }

  Future<void> _loadSection(
    String section,
    Future<void> Function() load,
    List<String> errors,
  ) async {
    try {
      await load();
    } on Exception catch (exception) {
      errors.add('$section: $exception');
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
    final errors = <String>[];
    await Future.wait([
      _loadSection('Demandes', () async {
        demandes = await repository.getDemandes();
      }, errors),
      _loadSection('Arrêts', () async {
        arrets = await repository.getArrets();
      }, errors),
      _loadSection('Tournée', () async {
        tournee = await repository.getTournee();
      }, errors),
    ]);
    if (_disposed) return;
    if (errors.isNotEmpty) error = errors.join('\n');
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repositoryNotifier?.removeListener(_refreshSharedData);
    super.dispose();
  }
}
