import 'package:flutter/foundation.dart';
import 'package:distritour_shared/core/services/api.dart';
import '../models/distributor_models.dart';
import '../models/merchant_models.dart';
import 'distributor_repositories.dart';

class ApiDistributorRepository extends ChangeNotifier
    implements DistributorRepository {
  @override
  Future<List<Demande>> getDemandes() async {
    final list = await Api.demandesProches(36.75, 3.05, rayon: 50);
    return list.map<Demande>((item) {
      final map = item as Map<String, dynamic>;
      final rawLignes = (map['lignes'] as List?) ?? [];
      final listLignes = rawLignes.map((l) {
        final lm = l as Map<String, dynamic>;
        return LigneDemande(
          produit: Produit(
            id: '0',
            nom: lm['produit'] ?? '',
            description: lm['unite'] ?? '',
          ),
          quantite: (lm['quantite'] as num?)?.toInt() ?? 1,
        );
      }).toList();

      final statutStr = map['statut'] ?? 'en_attente';
      final StatutDemande status = switch (statutStr) {
        'acceptee' => StatutDemande.enCours,
        'en_cours' => StatutDemande.enCours,
        'livree' => StatutDemande.livree,
        'annulee' => StatutDemande.annulee,
        _ => StatutDemande.enAttente,
      };

      return Demande(
        id: map['id'].toString(),
        titre: listLignes.map((e) => e.produit.nom).join(', '),
        date: map['created_at']?.toString().split('T').first ?? "Aujourd'hui",
        statut: status,
        commerce: 'Commerçant #${map['client_id'] ?? ''}',
        isUrgent: map['urgence'] == 'aujourdhui' || map['urgence'] == 'urgent',
        distanceKm: (map['distance_km'] as num?)?.toDouble() ?? 0,
        lignes: listLignes,
      );
    }).toList();
  }

  @override
  Future<Demande> updateDemandeStatus(String id, StatutDemande status) async {
    final numId = int.tryParse(id) ?? 0;
    if (numId <= 0) {
      throw ApiException(400, 'Identifiant de demande invalide.');
    }
    if (status == StatutDemande.enCours) {
      await Api.accepter(numId);
    } else if (status == StatutDemande.livree) {
      await Api.livrer(numId);
    }
    notifyListeners();
    final demandes = await getDemandes();
    return demandes.firstWhere(
      (d) => d.id == id,
      orElse: () => Demande(
        id: id,
        titre: 'Demande #$id',
        date: "Aujourd'hui",
        statut: status,
        commerce: 'Commerce',
        lignes: const [],
      ),
    );
  }

  @override
  Future<void> confirmerLivraison(String id) async {
    final numId = int.tryParse(id) ?? 0;
    if (numId <= 0) {
      throw ApiException(400, 'Identifiant de demande invalide.');
    }
    await Api.livrer(numId);
    notifyListeners();
  }

  @override
  Future<List<Arret>> getArrets() async {
    final res = await Api.tournee(36.75, 3.05);
    final stops = (res['stops'] as List?) ?? [];
    return stops.map<Arret>((item) {
      final map = item as Map<String, dynamic>;
      final isLivree = map['statut'] == 'livree';
      final rawLignes = (map['lignes'] as List?) ?? [];
      final productsList = rawLignes
          .map((l) => (l as Map<String, dynamic>)['produit']?.toString() ?? '')
          .where((p) => p.isNotEmpty)
          .toList();
      return Arret(
        id: map['id'].toString(),
        commerce: 'Commerce #${map['client_id'] ?? ''}',
        products: productsList.isEmpty
            ? const ['Produits divers']
            : productsList,
        distanceKm: (map['distance_km'] as num?)?.toDouble() ?? 1.5,
        isUrgent: map['urgence'] == 'aujourdhui' || map['urgence'] == 'urgent',
        isDelivered: isLivree,
      );
    }).toList();
  }

  @override
  Future<List<ProduitStock>> getStock() async {
    final list = await Api.stock();
    return list.map<ProduitStock>((item) {
      final map = item as Map<String, dynamic>;
      final qte = (map['quantite'] as num?)?.toInt() ?? 0;
      final seuil = (map['seuil_min'] as num?)?.toInt() ?? 0;
      return ProduitStock(
        id: map['id'].toString(),
        name: map['produit'] ?? '',
        packaging: 'Carton',
        quantity: qte,
        alertThreshold: seuil,
        unit: 'colis',
      );
    }).toList();
  }

  @override
  Future<void> saveProduit(ProduitStock produit) async {
    final numId = int.tryParse(produit.id);
    if (numId != null && numId > 0) {
      await Api.ajusterStock(numId, produit.quantity);
    } else {
      await Api.ajouterProduit(
        produit.name,
        produit.quantity,
        seuilMin: produit.alertThreshold,
      );
    }
    notifyListeners();
  }

  @override
  Future<Tournee> getTournee() async {
    final res = await Api.tournee(36.75, 3.05);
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
        commerce: 'Commerce #${map['client_id'] ?? ''}',
        products: productsList.isEmpty
            ? const ['Produits divers']
            : productsList,
        distanceKm: (map['distance_km'] as num?)?.toDouble() ?? 1.5,
        isUrgent: map['urgence'] == 'aujourdhui' || map['urgence'] == 'urgent',
        isDelivered: map['statut'] == 'livree',
      );
    }).toList();

    final dist = (res['distance_km'] as num?)?.toDouble() ?? 0.0;
    return Tournee(
      stops: arrets,
      distanceKm: dist,
      durationMinutes: (dist * 3).round(),
      isActive: true,
      deliveredStops: arrets.where((a) => a.isDelivered).length,
    );
  }

  @override
  Future<ProfilDistributeur> getProfil() async {
    final p = await Api.profil();
    return ProfilDistributeur(
      telephone: p['telephone'] ?? '0555 12 34 56',
      vehicle: p['vehicule'] ?? 'Camionnette',
      capacityKg: (p['capacite'] as num?)?.toInt() ?? 1500,
      serviceArea: 'Zone ${p['rayon_km'] ?? 25} km',
      maxSimultaneousRequests: 20,
    );
  }

  @override
  Future<ProfilDistributeur> updateProfil(ProfilDistributeur profil) async {
    final p = await Api.majProfil({
      'vehicule': profil.vehicle,
      'capacite': profil.capacityKg,
    });
    return ProfilDistributeur(
      telephone: profil.telephone,
      vehicle: p['vehicule'] ?? profil.vehicle,
      capacityKg: (p['capacite'] as num?)?.toInt() ?? profil.capacityKg,
      serviceArea: profil.serviceArea,
      maxSimultaneousRequests: profil.maxSimultaneousRequests,
    );
  }

  @override
  Future<StatsPeriode> getStats(StatsPeriod period) async {
    final s = await Api.stats();
    final livrees = (s['livree'] as num?)?.toInt() ?? 0;
    final enAttente = (s['en_attente'] as num?)?.toInt() ?? 0;
    return StatsPeriode(
      period: period,
      title: 'Performance',
      deliveries: livrees,
      distanceKm: 120.0,
      onTimePercent: 98,
      chartLabels: const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'],
      chartValues: [livrees, enAttente, 5, 8, 7, 5, 3],
      highlightedIndex: 3,
    );
  }
}
