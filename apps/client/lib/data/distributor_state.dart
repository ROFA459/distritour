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
    Api.sessionChanges.addListener(_clearOnLogout);
  }

  final DistributorRepository repository;

  List<Demande> demandes = [];
  List<Arret> arrets = [];
  List<ProduitStock> stock = [];
  List<NotificationMerchant> notifications = [];
  Tournee? tournee;
  ProfilDistributeur? profil;
  bool loading = false;
  String? error;
  double searchRadiusKm = 25;
  ChangeNotifier? _repositoryNotifier;
  bool _disposed = false;

  void _clearOnLogout() {
    if (Api.connecte || _disposed) return;
    demandes = [];
    arrets = [];
    stock = [];
    notifications = [];
    tournee = null;
    profil = null;
    error = null;
    notifyListeners();
  }

  void setSearchRadius(double value) {
    searchRadiusKm = value;
    repository.setSearchRadius(value);
    notifyListeners();
    _reloadDemandes();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    final erreurs = <String>[];
    await Future.wait([
      _chargerSection('Demandes', () async {
        demandes = await repository.getDemandes();
      }, erreurs),
      _chargerSection('Arrêts', () async {
        arrets = await repository.getArrets();
      }, erreurs),
      _chargerSection('Stock', () async {
        stock = await repository.getStock();
      }, erreurs),
      _chargerSection('Tournée', () async {
        tournee = await repository.getTournee();
      }, erreurs),
      _chargerSection('Profil', () async {
        profil = await repository.getProfil();
      }, erreurs),
      _chargerSection('Notifications', () async {
        notifications = await repository.getNotifications();
      }, erreurs),
    ]);
    final profilCharge = profil;
    if (profilCharge != null) {
      searchRadiusKm = profilCharge.serviceRadiusKm.toDouble();
      repository.setSearchRadius(searchRadiusKm);
    }
    // une section en panne n'efface plus les autres écrans
    error = erreurs.isEmpty ? null : erreurs.join('\n');
    loading = false;
    notifyListeners();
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

  Future<void> rafraichirNotifications() async {
    notifications = await repository.getNotifications();
    notifyListeners();
  }

  Future<void> marquerNotificationLue(String id) async {
    await repository.marquerNotificationLue(id);
    notifications = await repository.getNotifications();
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

  Future<void> _reloadDemandes() async {
    try {
      demandes = await repository.getDemandes();
      if (_disposed) return;
      notifyListeners();
    } catch (loadError) {
      if (_disposed) return;
      error = '$loadError';
      notifyListeners();
    }
  }

  Future<void> _reloadSharedData() async {
    final erreurs = <String>[];
    await Future.wait([
      _chargerSection('Demandes', () async {
        demandes = await repository.getDemandes();
      }, erreurs),
      _chargerSection('Arrêts', () async {
        arrets = await repository.getArrets();
      }, erreurs),
      _chargerSection('Tournée', () async {
        tournee = await repository.getTournee();
      }, erreurs),
    ]);
    if (_disposed) return;
    error = erreurs.isEmpty ? null : erreurs.join('\n');
    notifyListeners();
  }

  /// Charge une section sans faire tomber les autres : une panne isolée
  /// n'efface plus tout l'écran, elle s'ajoute simplement aux erreurs.
  Future<void> _chargerSection(
    String section,
    Future<void> Function() charger,
    List<String> erreurs,
  ) async {
    try {
      await charger();
    } on Exception catch (exception) {
      erreurs.add('$section: $exception');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    Api.sessionChanges.removeListener(_clearOnLogout);
    _repositoryNotifier?.removeListener(_refreshSharedData);
    super.dispose();
  }
}
