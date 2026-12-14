import 'package:flutter/foundation.dart';
import 'package:distritour_shared/core/services/api.dart';
import '../models/distributor_models.dart';
import '../models/merchant_models.dart';
import 'distributor_repositories.dart';

class ApiDistributorRepository extends ChangeNotifier implements DistributorRepository {
  @override
  Future<List<Demande>> getDemandes() async {
    final list = await Api.mesDemandes();
    return list.map((item) {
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
        'livree' => StatutDemande.terminee,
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
        lignes: listLignes,
      );
    }).toList();
  }

  @override
  Future<Demande> updateDemandeStatus(String id, StatutDemande status) async {
    final numId = int.tryParse(id) ?? 0;
    if (status == StatutDemande.enCours) {
      await Api.accepter(numId);
    } else if (status == StatutDemande.terminee) {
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
    await Api.livrer(numId);
    notifyListeners();
  }

  @override
  Future<List<Arret>> getArrets() async {
    final res = await Api.tournee(36.75, 3.05);
    final stops = (res['stops'] as List?) ?? [];
    return stops.map((item) {
      final map = item as Map<String, dynamic>;
      final isLivree = map['statut'] == 'livree';
      return Arret(
        id: map['id'].toString(),
        commerce: 'Commerce #${map['client_id'] ?? ''}',
        adresse: 'Position (${map['lat']}, ${map['lng']})',
        heure: 'Aujourd\'hui',
        statut: isLivree ? StatutArret.effectue : StatutArret.aEffectuer,
      );
    }).toList();
  }

  @override
  Future<List<ProduitStock>> getStock() async {
    final list = await Api.stock();
    return list.map((item) {
      final map = item as Map<String, dynamic>;
      final qte = (map['quantite'] as num?)?.toInt() ?? 0;
      final seuil = (map['seuil_min'] as num?)?.toInt() ?? 0;
      final StatutStock status = qte <= 0
          ? StatutStock.rupture
          : (qte <= seuil ? StatutStock.faible : StatutStock.disponible);
      return ProduitStock(
        id: map['id'].toString(),
        nom: map['produit'] ?? '',
        quantite: qte,
        seuilMin: seuil,
        statut: status,
      );
    }).toList();
  }

  @override
  Future<void> saveProduit(ProduitStock produit) async {
    final numId = int.tryParse(produit.id);
    if (numId != null && numId > 0) {
      await Api.ajusterStock(numId, produit.quantite);
    } else {
      await Api.ajouterProduit(produit.nom, produit.quantite, seuilMin: produit.seuilMin);
    }
    notifyListeners();
  }

  @override
  Future<Tournee> getTournee() async {
    final res = await Api.tournee(36.75, 3.05);
    final stops = (res['stops'] as List?) ?? [];
    final arrets = stops.map((item) {
      final map = item as Map<String, dynamic>;
      return Arret(
        id: map['id'].toString(),
        commerce: 'Commerce #${map['client_id'] ?? ''}',
        adresse: 'Position (${map['lat']}, ${map['lng']})',
        heure: 'Aujourd\'hui',
        statut: map['statut'] == 'livree' ? StatutArret.effectue : StatutArret.aEffectuer,
      );
    }).toList();

    final dist = (res['distance_km'] as num?)?.toDouble() ?? 0.0;
    return Tournee(
      id: 'tour_1',
      date: "Aujourd'hui",
      distanceTotaleKm: dist,
      dureeEstimeeMin: (dist * 3).round(),
      arrets: arrets,
    );
  }

  @override
  Future<ProfilDistributeur> getProfil() async {
    final p = await Api.profil();
    return ProfilDistributeur(
      nom: p['username'] ?? 'Distributeur',
      zone: 'Zone ${p['rayon_km'] ?? 10} km',
      vehicule: p['vehicule'] ?? 'Camionnette',
      capaciteKg: (p['capacite'] as num?)?.toInt() ?? 1500,
      limiteDemandes: 20,
    );
  }

  @override
  Future<ProfilDistributeur> updateProfil(ProfilDistributeur profil) async {
    final p = await Api.majProfil({
      'vehicule': profil.vehicule,
      'capacite': profil.capaciteKg,
    });
    return ProfilDistributeur(
      nom: p['username'] ?? profil.nom,
      zone: profil.zone,
      vehicule: p['vehicule'] ?? profil.vehicule,
      capaciteKg: (p['capacite'] as num?)?.toInt() ?? profil.capaciteKg,
      limiteDemandes: profil.limiteDemandes,
    );
  }

  @override
  Future<StatsPeriode> getStats(StatsPeriod period) async {
    final s = await Api.stats();
    final livrees = (s['livree'] as num?)?.toInt() ?? 0;
    final enAttente = (s['en_attente'] as num?)?.toInt() ?? 0;
    return StatsPeriode(
      demandesLivrees: livrees,
      demandesRefusees: 0,
      tauxSatisfaction: 98.0,
      kmParcourus: 120.0,
      donneesGraphique: [
        PointGraphique(label: 'Livrent', valeur: livrees.toDouble()),
        PointGraphique(label: 'En attente', valeur: enAttente.toDouble()),
      ],
    );
  }
}
