import '../models/distributor_models.dart';
import '../models/merchant_models.dart';
import 'package:flutter/foundation.dart';

import 'distributor_repositories.dart';
import 'merchant_repositories.dart';

class MockDistributorRepository extends ChangeNotifier
    implements DistributorRepository {
  MockDistributorRepository({required this.demandes}) {
    if (demandes is ChangeNotifier) {
      _demandesNotifier = demandes as ChangeNotifier;
      _demandesNotifier!.addListener(notifyListeners);
    }
  }

  final DemandeRepository demandes;
  ChangeNotifier? _demandesNotifier;

  @override
  void setSearchRadius(double value) {}

  final List<ProduitStock> _stock = [
    const ProduitStock(
      id: 'milk',
      name: 'Lait UHT',
      packaging: 'Carton de 12 × 1 L',
      quantity: 48,
      alertThreshold: 10,
      unit: 'colis',
    ),
    const ProduitStock(
      id: 'oil',
      name: 'Huile de table',
      packaging: 'Carton de 6 × 1 L',
      quantity: 8,
      alertThreshold: 10,
      unit: 'colis',
    ),
    const ProduitStock(
      id: 'sugar',
      name: 'Sucre blanc',
      packaging: 'Sac de 5 kg',
      quantity: 6,
      alertThreshold: 10,
      unit: 'sacs',
    ),
    const ProduitStock(
      id: 'water',
      name: 'Eau minérale',
      packaging: 'Pack de 6 × 1,5 L',
      quantity: 0,
      alertThreshold: 10,
      unit: 'colis',
    ),
    ...List<ProduitStock>.generate(
      20,
      (index) => ProduitStock(
        id: 'catalog-${index + 5}',
        name: 'Produit catalogue ${index + 5}',
        packaging: 'Colis standard',
        quantity: 20 + index,
        alertThreshold: 5,
        unit: 'colis',
      ),
    ),
  ];

  ProfilDistributeur _profil = const ProfilDistributeur(
    telephone: '0661 23 45 67',
    vehicle: 'Camionnette',
    capacityKg: 1500,
    serviceArea: 'Rayon de 25 km autour de Bouira',
    maxSimultaneousRequests: 20,
  );

  @override
  Future<List<Demande>> getDemandes() => demandes.getDemandes();

  @override
  Future<void> updateDemandeStatus(String id, StatutDemande status) async {
    final request = (await demandes.getDemandes()).where(
      (item) => item.id == id,
    );
    if (request.isEmpty) {
      throw StateError('Demande introuvable : $id');
    }

    final current = request.first;
    if (status == StatutDemande.acceptee &&
        current.statut != StatutDemande.enAttente) {
      throw StateError('Cette demande n’est plus disponible.');
    }
    if (status == StatutDemande.enCours &&
        current.statut != StatutDemande.enAttente &&
        current.statut != StatutDemande.acceptee) {
      throw StateError('Cette demande n’est plus disponible.');
    }
    await demandes.modifier(current.copyWith(statut: status));
  }

  @override
  Future<void> confirmerLivraison(String id) async {
    final request = (await demandes.getDemandes()).where(
      (item) => item.id == id,
    );
    if (request.isEmpty || request.first.statut != StatutDemande.enCours) {
      throw StateError('Cette demande n’est pas dans votre tournée.');
    }

    final current = request.first;
    await demandes.modifier(current.copyWith(statut: StatutDemande.livree));

    for (final line in current.lignes) {
      final index = _stock.indexWhere(
        (item) =>
            item.name.toLowerCase().contains(line.produit.nom.toLowerCase()),
      );
      if (index >= 0) {
        _stock[index] = _stock[index].copyWith(
          quantity: (_stock[index].quantity - line.quantite).clamp(0, 1 << 31),
        );
      }
    }
    _completedDeliveries++;
    _completedTourStops++;
    _completedDistanceKm += current.distanceKm;
  }

  int _completedDeliveries = 0;
  int _completedTourStops = 0;
  double _completedDistanceKm = 0;

  @override
  Future<List<Arret>> getArrets() async {
    final accepted = (await demandes.getDemandes())
        .where(
          (item) =>
              item.statut == StatutDemande.acceptee ||
              item.statut == StatutDemande.enCours,
        )
        .toList();
    return List<Arret>.unmodifiable(
      accepted.asMap().entries.map(
        (entry) => Arret(
          id: entry.value.id,
          commerce: entry.value.commerce,
          products: entry.value.titre.split(', '),
          distanceKm: entry.value.distanceKm,
          isUrgent: entry.value.isUrgent,
        ),
      ),
    );
  }

  @override
  Future<List<ProduitStock>> getStock() async =>
      List<ProduitStock>.unmodifiable(_stock);

  @override
  Future<void> saveProduit(ProduitStock produit) async {
    final index = _stock.indexWhere((item) => item.id == produit.id);
    if (index == -1) {
      _stock.add(produit);
    } else {
      _stock[index] = produit;
    }
  }

  @override
  Future<Tournee> getTournee() async {
    final stops = await getArrets();
    return Tournee(
      stops: stops,
      distanceKm: stops.length <= 1 ? 4.1 : 12.4,
      durationMinutes: stops.length * 13,
      isActive: stops.isNotEmpty,
      deliveredStops: _completedTourStops,
    );
  }

  @override
  Future<ProfilDistributeur> getProfil() async => _profil;

  @override
  Future<ProfilDistributeur> updateProfil(ProfilDistributeur profil) async {
    _profil = profil;
    return _profil;
  }

  final List<NotificationMerchant> _notifications = [
    const NotificationMerchant(
      id: '1',
      titre: 'Nouvelle demande dans votre rayon',
      message: 'Épicerie El Baraka · 12 cartons de lait.',
      date: "À l'instant",
    ),
    const NotificationMerchant(
      id: '2',
      titre: 'Tournée démarrée',
      message: 'Vos 3 arrêts sont confirmés.',
      date: 'Aujourd’hui',
      lue: true,
    ),
  ];

  @override
  Future<List<NotificationMerchant>> getNotifications() async => _notifications;

  @override
  Future<void> marquerNotificationLue(String id) async {
    final index = _notifications.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final lue = _notifications[index];
    _notifications[index] = NotificationMerchant(
      id: lue.id,
      titre: lue.titre,
      message: lue.message,
      date: lue.date,
      lue: true,
    );
    notifyListeners();
  }

  @override
  Future<StatsPeriode> getStats(StatsPeriod period) async {
    return switch (period) {
      StatsPeriod.week => StatsPeriode(
        period: StatsPeriod.week,
        title: 'Cette semaine',
        deliveries: 38 + _completedDeliveries,
        distanceKm: 124.6 + _completedDistanceKm,
        onTimePercent: 95,
        chartLabels: ['Lun', 'Ma', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'],
        chartValues: [4, 6, 5, 8, 7, 5, 3],
        highlightedIndex: 3,
      ),
      StatsPeriod.month => StatsPeriode(
        period: StatsPeriod.month,
        title: 'Ce mois-ci',
        deliveries: 152 + _completedDeliveries,
        distanceKm: 498.4 + _completedDistanceKm,
        onTimePercent: 95,
        chartLabels: ['1-7', '8-14', '15-21', '22-24'],
        chartValues: [36, 37, 41, 38],
        highlightedIndex: 3,
        subtitle: 'Novembre 2026 · Au 24 novembre',
      ),
      StatsPeriod.year => StatsPeriode(
        period: StatsPeriod.year,
        title: 'Cette année',
        deliveries: 1636 + _completedDeliveries,
        distanceKm: 5390.2 + _completedDistanceKm,
        onTimePercent: 95,
        chartLabels: [
          'J',
          'F',
          'M',
          'A',
          'M',
          'J',
          'J',
          'A',
          'S',
          'O',
          'N',
          'D',
        ],
        chartValues: [140, 135, 150, 148, 152, 145, 160, 155, 150, 149, 152, 0],
        highlightedIndex: 10,
        subtitle: '2026 · Janvier à novembre',
      ),
    };
  }

  @override
  void dispose() {
    _demandesNotifier?.removeListener(notifyListeners);
    super.dispose();
  }
}
