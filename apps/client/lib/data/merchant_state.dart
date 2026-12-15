import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:distritour_shared/core/services/api.dart';

import '../models/merchant_models.dart';
import 'merchant_repositories.dart';

class MerchantDataController extends ChangeNotifier {
  MerchantDataController({
    required this.demandes,
    required this.stock,
    required this.profil,
    required this.distributeurs,
    required this.notifications,
    required this.catalogue,
  }) {
    if (demandes is ChangeNotifier) {
      _sharedDemandeNotifier = demandes as ChangeNotifier;
      _sharedDemandeNotifier!.addListener(_refreshSharedDemandes);
    }
    Api.sessionChanges.addListener(_clearOnLogout);
  }

  final DemandeRepository demandes;
  final StockRepository stock;
  final ProfilRepository profil;
  final DistributeurRepository distributeurs;
  final NotificationRepository notifications;
  final CatalogueRepository catalogue;

  List<Demande> demandesItems = [];
  List<Produit> stockItems = [];
  List<Distributeur> distributeursItems = [];
  List<NotificationMerchant> notificationsItems = [];
  List<ProduitCatalogue> catalogueItems = [];
  Commercant? commercant;
  Demande? derniereDemande;
  bool loading = false;
  bool demandesLoading = false;
  bool catalogueLoading = false;
  String? catalogueError;
  String? error;
  ChangeNotifier? _sharedDemandeNotifier;
  bool _disposed = false;

  void _clearOnLogout() {
    if (Api.connecte || _disposed) return;
    demandesItems = [];
    stockItems = [];
    distributeursItems = [];
    notificationsItems = [];
    catalogueItems = [];
    commercant = null;
    derniereDemande = null;
    error = null;
    catalogueError = null;
    loading = false;
    demandesLoading = false;
    catalogueLoading = false;
    notifyListeners();
  }

  void _refreshSharedDemandes() {
    unawaited(_loadSharedDemandes());
  }

  Future<void> _loadSharedDemandes() async {
    try {
      final items = await demandes.getDemandes();
      if (_disposed) return;
      demandesItems = items;
      error = null;
    } catch (loadError) {
      if (_disposed) return;
      error = 'Impossible de rafraîchir vos demandes.';
    }
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    demandesLoading = true;
    error = null;
    notifyListeners();
    try {
      await Future.wait([
        _loadSection(() async {
          final loaded = await demandes.getDemandes();
          if (!_disposed) demandesItems = loaded;
        }, onComplete: () => demandesLoading = false),
        _loadSection(() async {
          final loaded = await stock.getStock();
          if (!_disposed) stockItems = loaded;
        }),
        _loadSection(() async {
          final loaded = await distributeurs.getFavoris();
          if (!_disposed) distributeursItems = loaded;
        }),
        _loadSection(() async {
          final loaded = await notifications.getNotifications();
          if (!_disposed) notificationsItems = loaded;
        }),
        _loadSection(() async {
          final loaded = await profil.getProfil();
          if (!_disposed) commercant = loaded;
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
    Future<void> Function() loadSection, {
    VoidCallback? onComplete,
  }) async {
    try {
      await loadSection();
    } catch (_) {
      if (!_disposed) error ??= 'Impossible de charger les données.';
    } finally {
      onComplete?.call();
      if (!_disposed) notifyListeners();
    }
  }

  /// Products published by the distributors. Kept apart from [load] so the
  /// catalogue screen can search without reloading everything.
  Future<void> chargerCatalogue({String recherche = ''}) async {
    catalogueLoading = true;
    catalogueError = null;
    notifyListeners();
    try {
      final items = await catalogue.getCatalogue(recherche: recherche);
      if (_disposed) return;
      catalogueItems = items;
    } catch (loadError) {
      if (_disposed) return;
      catalogueError = '$loadError';
    } finally {
      if (!_disposed) {
        catalogueLoading = false;
        notifyListeners();
      }
    }
  }

  /// Availability seen by the catalogue screen, after acceptance moves stock.
  ProduitCatalogue? produitCatalogue(String id) {
    for (final produit in catalogueItems) {
      if (produit.id == id) return produit;
    }
    return null;
  }

  Future<Demande> creerDemande(Demande demande) async {
    final created = await demandes.creer(
      demande.copyWith(commerce: commercant?.nom ?? demande.commerce),
    );
    derniereDemande = created;
    demandesItems = await demandes.getDemandes();
    notifyListeners();
    unawaited(chargerCatalogue());
    return created;
  }

  Future<void> modifierDemande(Demande demande) async {
    await demandes.modifier(demande);
    demandesItems = await demandes.getDemandes();
    notifyListeners();
  }

  Future<void> annulerDemande(String id, String motif) async {
    await demandes.annuler(id, motif);
    demandesItems = await demandes.getDemandes();
    notifyListeners();
  }

  Future<void> modifierProfil(Commercant updated) async {
    commercant = await profil.modifierProfil(updated);
    notifyListeners();
  }

  Future<void> marquerNotificationLue(String id) async {
    final notificationId = int.tryParse(id);
    if (notificationId == null) {
      throw FormatException('Identifiant de notification invalide: $id');
    }
    await Api.lireNotification(notificationId);
    notificationsItems = notificationsItems
        .map(
          (notification) => notification.id == id
              ? NotificationMerchant(
                  id: notification.id,
                  titre: notification.titre,
                  message: notification.message,
                  date: notification.date,
                  lue: true,
                )
              : notification,
        )
        .toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    Api.sessionChanges.removeListener(_clearOnLogout);
    _sharedDemandeNotifier?.removeListener(_refreshSharedDemandes);
    super.dispose();
  }
}
