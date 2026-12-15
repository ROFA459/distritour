import 'package:flutter/foundation.dart';
import 'package:distritour_shared/core/services/api.dart';
import '../models/distributor_models.dart';
import '../models/merchant_models.dart';
import 'distributor_repositories.dart';
import 'location_service.dart';

class ApiDistributorRepository extends ChangeNotifier
    implements DistributorRepository {
  double? _searchRadiusOverride;

  @override
  void setSearchRadius(double value) => _searchRadiusOverride = value;

  @override
  Future<List<Demande>> getDemandes() async {
    if (!Api.connecte) return const [];
    final profile = await profilCourant();
    final location = await positionCourante();
    final radius =
        _searchRadiusOverride?.round() ??
        (profile['rayon_km'] as num?)?.toInt() ??
        10;
    final openRequests = await Api.demandesProches(
      location.latitude,
      location.longitude,
      rayon: radius,
    );
    final acceptedRequests = await Api.acceptees();
    return [...openRequests, ...acceptedRequests].map<Demande>((item) {
      final map = item as Map<String, dynamic>;
      final rawLignes = (map['lignes'] as List?) ?? [];
      final listLignes = rawLignes.map((l) {
        final lm = l as Map<String, dynamic>;
        return LigneDemande(
          produit: Produit(
            id: lm['produit_id']?.toString() ?? '',
            nom: lm['produit'] ?? '',
            description: lm['unite'] ?? '',
          ),
          quantite: (lm['quantite'] as num?)?.toInt() ?? 1,
        );
      }).toList();

      final statutStr = map['statut'] ?? 'en_attente';
      final StatutDemande status = switch (statutStr) {
        'acceptee' => StatutDemande.acceptee,
        'en_cours' => StatutDemande.enCours,
        'livree' => StatutDemande.livree,
        'annulee' => StatutDemande.annulee,
        'expiree' => StatutDemande.expiree,
        _ => StatutDemande.enAttente,
      };

      return Demande(
        id: map['id'].toString(),
        titre: listLignes.map((e) => e.produit.nom).join(', '),
        date: map['created_at']?.toString().split('T').first ?? '',
        statut: status,
        commerce:
            map['commerce_nom']?.toString() ??
            'Commerce #${map['client_id'] ?? ''}',
        commerceAdresse: map['commerce_adresse']?.toString() ?? '',
        commerceTelephone: map['commerce_tel']?.toString() ?? '',
        isUrgent: map['urgence'] == 'aujourdhui',
        distanceKm: (map['distance_km'] as num?)?.toDouble() ?? 0,
        distributeurId: (map['distributeur_id'] as num?)?.toInt(),
        remark: map['remarque']?.toString() ?? '',
        lignes: listLignes,
      );
    }).toList();
  }

  @override
  Future<void> updateDemandeStatus(String id, StatutDemande status) async {
    final numId = int.parse(id);
    if (status == StatutDemande.acceptee) {
      await Api.accepter(numId);
    } else if (status == StatutDemande.enCours) {
      await Api.demarrerTournee();
    } else if (status == StatutDemande.enAttente) {
      await Api.liberer(numId);
    } else if (status == StatutDemande.livree) {
      await Api.livrer(numId);
    }
    notifyListeners();
  }

  @override
  Future<void> confirmerLivraison(String id) async {
    final numId = int.parse(id);
    await Api.livrer(numId);
    notifyListeners();
  }

  @override
  Future<List<Arret>> getArrets() async {
    final res = await getTournee();
    return res.stops;
  }

  Future<Map> _loadTour() async {
    final location = await positionCourante();
    return Api.tournee(location.latitude, location.longitude);
  }

  @override
  Future<List<ProduitStock>> getStock() async {
    if (!Api.connecte) return const [];
    final list = await Api.stock();
    return list.map<ProduitStock>((item) {
      final map = item as Map<String, dynamic>;
      final qte = (map['quantite'] as num?)?.toInt() ?? 0;
      final seuil = (map['seuil_min'] as num?)?.toInt() ?? 0;
      final unite = map['unite']?.toString() ?? '';
      final description = map['description']?.toString() ?? '';
      return ProduitStock(
        id: map['id'].toString(),
        name: map['produit'] ?? '',
        packaging: description.isNotEmpty
            ? description
            : (unite.isNotEmpty ? unite : 'Conditionnement non précisé'),
        quantity: qte,
        alertThreshold: seuil,
        unit: unite.isNotEmpty ? unite : 'unités',
      );
    }).toList();
  }

  @override
  Future<void> saveProduit(ProduitStock produit) async {
    // Only an id the server gave us means "update"; anything else is a creation.
    final numId = int.tryParse(produit.id);
    if (numId != null && numId > 0) {
      await Api.modifierProduitStock(
        numId,
        quantite: produit.quantity,
        seuilMinimum: produit.alertThreshold,
        unite: produit.unit,
        description: produit.packaging,
      );
    } else {
      await Api.ajouterProduit(
        produit.name,
        produit.quantity,
        seuilMin: produit.alertThreshold,
        unite: produit.unit,
        description: produit.packaging,
      );
    }
    notifyListeners();
  }

  @override
  Future<Tournee> getTournee() async {
    final res = await _loadTour();
    final stops = (res['stops'] as List?) ?? [];
    final arrets = stops.map<Arret>((item) {
      final map = item as Map<String, dynamic>;
      final rawLignes = (map['lignes'] as List?) ?? [];
      final productsList = rawLignes
          .map((l) => (l as Map<String, dynamic>)['produit']?.toString() ?? '')
          .where((p) => p.isNotEmpty)
          .toList();
      return Arret(
        id: map['id'].toString(),
        commerce:
            map['commerce_nom']?.toString() ??
            'Commerce #${map['client_id'] ?? ''}',
        products: productsList.isEmpty ? const [] : productsList,
        distanceKm: (map['distance_km'] as num?)?.toDouble() ?? 0,
        latitude: (map['lat'] as num?)?.toDouble(),
        longitude: (map['lng'] as num?)?.toDouble(),
        isUrgent: map['urgence'] == 'aujourdhui',
        isDelivered: map['statut'] == 'livree',
      );
    }).toList();

    final dist = (res['distance_km'] as num?)?.toDouble() ?? 0.0;
    return Tournee(
      stops: arrets,
      distanceKm: dist,
      durationMinutes: null,
      isActive: arrets.isNotEmpty,
      deliveredStops: arrets.where((a) => a.isDelivered).length,
      distanceBeforeOptimizationKm: (res['distance_non_optimisee_km'] as num?)
          ?.toDouble(),
      optimizationGainKm: (res['gain_km'] as num?)?.toDouble(),
      routeSource: res['source']?.toString(),
      routeWarning: res['avertissement']?.toString(),
    );
  }

  @override
  Future<ProfilDistributeur> getProfil() async {
    final results = await Future.wait([profilCourant(), Api.capaciteLivreur()]);
    final p = results[0];
    final capacity = results[1];
    return ProfilDistributeur(
      telephone: p['telephone']?.toString() ?? '',
      vehicle: p['vehicule']?.toString() ?? '',
      capacityKg: (p['capacite'] as num?)?.toInt() ?? 0,
      serviceArea: 'Zone ${p['rayon_km'] ?? 0} km',
      maxSimultaneousRequests: (capacity['max_demandes'] as num?)?.toInt() ?? 0,
      serviceRadiusKm: (p['rayon_km'] as num?)?.toInt() ?? 10,
    );
  }

  @override
  Future<ProfilDistributeur> updateProfil(ProfilDistributeur profil) async {
    viderProfilCache(); // radius and position change the lists
    final p = await Api.majProfil({
      'telephone': profil.telephone,
      'vehicule': profil.vehicle,
      'capacite': profil.capacityKg,
      'rayon_km': profil.serviceRadiusKm,
    });
    return ProfilDistributeur(
      telephone: p['telephone'] ?? profil.telephone,
      vehicle: p['vehicule'] ?? profil.vehicle,
      capacityKg: (p['capacite'] as num?)?.toInt() ?? profil.capacityKg,
      serviceArea: profil.serviceArea,
      maxSimultaneousRequests: profil.maxSimultaneousRequests,
      serviceRadiusKm:
          (p['rayon_km'] as num?)?.toInt() ?? profil.serviceRadiusKm,
    );
  }

  @override
  Future<List<NotificationMerchant>> getNotifications() async {
    if (!Api.connecte) return const [];
    final list = await Api.notifications();
    return list.map<NotificationMerchant>((item) {
      final map = item as Map<String, dynamic>;
      return NotificationMerchant(
        id: map['id'].toString(),
        titre: 'Mise à jour de votre activité',
        message: map['message']?.toString() ?? '',
        date: map['created_at']?.toString().split('T').first ?? '',
        lue: map['lue'] == true,
      );
    }).toList();
  }

  @override
  Future<void> marquerNotificationLue(String id) async {
    final numId = int.tryParse(id);
    if (numId == null) {
      throw ApiException(400, 'Identifiant de notification invalide: $id');
    }
    await Api.lireNotification(numId);
    notifyListeners();
  }

  @override
  Future<StatsPeriode> getStats(StatsPeriod period) async {
    final periodName = switch (period) {
      StatsPeriod.week => 'week',
      StatsPeriod.month => 'month',
      StatsPeriod.year => 'year',
    };
    final s = await Api.stats(period: periodName);
    final livrees = (s['livree'] as num?)?.toInt() ?? 0;
    return StatsPeriode(
      period: period,
      title: 'Demandes livrées · $periodName',
      deliveries: livrees,
      distanceKm: null,
      onTimePercent: null,
      chartLabels: const [],
      chartValues: const [],
      highlightedIndex: -1,
      subtitle: s['since']?.toString(),
    );
  }
}
