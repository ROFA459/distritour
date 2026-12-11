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
  }) {
    if (demandes is ChangeNotifier) {
      _sharedDemandeNotifier = demandes as ChangeNotifier;
      _sharedDemandeNotifier!.addListener(_refreshSharedDemandes);
    }
  }

  final DemandeRepository demandes;
  final StockRepository stock;
  final ProfilRepository profil;
  final DistributeurRepository distributeurs;
  final NotificationRepository notifications;

  List<Demande> demandesItems = [];
  List<Produit> stockItems = [];
  List<Distributeur> distributeursItems = [];
  List<NotificationMerchant> notificationsItems = [];
  Commercant? commercant;
  bool loading = false;
  String? error;
  ChangeNotifier? _sharedDemandeNotifier;
  bool _disposed = false;

  void _refreshSharedDemandes() {
    unawaited(_loadSharedDemandes());
  }

  Future<void> _loadSharedDemandes() async {
    final items = await demandes.getDemandes();
    if (_disposed) return;
    demandesItems = items;
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      demandesItems = await demandes.getDemandes();
      stockItems = await stock.getStock();
      distributeursItems = await distributeurs.getFavoris();
      notificationsItems = await notifications.getNotifications();
      commercant = await profil.getProfil();
    } catch (_) {
      error = 'Impossible de charger les données.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<Demande> creerDemande(Demande demande) async {
    final created = await demandes.creer(
      demande.copyWith(commerce: commercant?.nom ?? demande.commerce),
    );
    demandesItems = await demandes.getDemandes();
    notifyListeners();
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

  @override
  void dispose() {
    _disposed = true;
    _sharedDemandeNotifier?.removeListener(_refreshSharedDemandes);
    super.dispose();
  }
}
