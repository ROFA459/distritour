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
  bool demandesLoading = false;
  bool tourneeLoading = false;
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
    demandesLoading = false;
    tourneeLoading = false;
    loading = false;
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
    demandesLoading = true;
    tourneeLoading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait([
        _loadSection('Demandes', () async {
          final loaded = await repository.getDemandes();
          if (!_disposed) demandes = loaded;
        }, onComplete: () => demandesLoading = false),
        _loadSection('Stock', () async {
          final loaded = await repository.getStock();
          if (!_disposed) stock = loaded;
        }),
        _loadSection('Arrêts / Tournée', () async {
          final loadedTournee = await repository.getTournee();
          if (!_disposed) {
            tournee = loadedTournee;
            arrets = loadedTournee.stops;
          }
        }, onComplete: () => tourneeLoading = false),
        _loadSection('Profil', () async {
          final loaded = await repository.getProfil();
          if (_disposed) return;
          profil = loaded;
          searchRadiusKm = loaded.serviceRadiusKm.toDouble();
          repository.setSearchRadius(searchRadiusKm);
        }),
        _loadSection('Notifications', () async {
          final loaded = await repository.getNotifications();
          if (!_disposed) notifications = loaded;
        }),
      ]);
    } finally {
      if (!_disposed) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadSection(
    String section,
    Future<void> Function() loadSection, {
    VoidCallback? onComplete,
  }) async {
    try {
      await loadSection();
    } catch (loadError) {
      if (!_disposed) error ??= '$section: $loadError';
    } finally {
      onComplete?.call();
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> updateDemandeStatus(String id, StatutDemande status) async {
    await repository.updateDemandeStatus(id, status);
    await _reloadDemandesAndTournee();
  }

  Future<void> confirmerLivraison(String id) async {
    await repository.confirmerLivraison(id);
    await Future.wait([_reloadDemandesAndTournee(), refreshStock()]);
  }

  Future<void> _reloadDemandesAndTournee() async {
    final results = await Future.wait<Object>([
      repository.getDemandes(),
      repository.getTournee(),
    ]);
    if (_disposed) return;
    demandes = results[0] as List<Demande>;
    tournee = results[1] as Tournee;
    arrets = tournee!.stops;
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
      final loaded = await repository.getDemandes();
      if (_disposed) return;
      demandes = loaded;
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
        final loaded = await repository.getDemandes();
        if (!_disposed) demandes = loaded;
      }, erreurs),
      _chargerSection('Arrêts / Tournée', () async {
        final loaded = await repository.getTournee();
        if (!_disposed) {
          tournee = loaded;
          arrets = loaded.stops;
        }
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
