import 'package:flutter/foundation.dart';
import 'package:distritour_shared/core/services/api.dart';
import '../models/merchant_models.dart';
import 'location_service.dart';
import 'merchant_repositories.dart';

class ApiDemandeRepository extends ChangeNotifier implements DemandeRepository {
  @override
  Future<List<Demande>> getDemandes() async {
    if (!Api.connecte) return const [];
    final list = await Api.mesDemandes();
    return list.map((item) {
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
        distributeurId: (map['distributeur_id'] as num?)?.toInt(),
        commerce: map['commerce_nom']?.toString() ?? '',
        isUrgent: map['urgence'] == 'aujourdhui' || map['urgence'] == 'urgent',
        urgency: map['urgence']?.toString() ?? 'aucune',
        remark: map['remarque']?.toString() ?? '',
        evaluated: map['evaluee'] == true,
        commerceAdresse: map['commerce_adresse']?.toString() ?? '',
        commerceTelephone: map['commerce_tel']?.toString() ?? '',
        distributeurNom: map['livreur_nom']?.toString() ?? '',
        distributeurTelephone: map['livreur_tel']?.toString() ?? '',
        distributeurVehicule: map['livreur_vehicule']?.toString() ?? '',
        lignes: listLignes,
      );
    }).toList();
  }

  @override
  Future<Demande> creer(Demande demande) async {
    final lignesJson = demande.lignes.map(_ligneJson).toList();
    final location = await positionCourante();
    final response = await Api.creerDemande(
      lignes: lignesJson,
      lat: location.latitude,
      lng: location.longitude,
      urgence: demande.urgency,
      remarque: demande.remark,
      distributeurId: demande.distributeurId,
    );
    return Demande(
      id: response['id']?.toString() ?? demande.id,
      titre: demande.lignes.map((line) => line.produit.nom).join(', '),
      date: DateTime.now().toIso8601String().split('T').first,
      statut: StatutDemande.enAttente,
      lignes: demande.lignes,
      commerce: demande.commerce,
      isUrgent: demande.isUrgent,
      urgency: demande.urgency,
      remark: demande.remark,
      commerceAdresse: demande.commerceAdresse,
      commerceTelephone: demande.commerceTelephone,
    );
  }

  /// A catalogue line carries the distributor's stock id, a free line does not.
  Map<String, dynamic> _ligneJson(LigneDemande ligne) => {
    'produit': ligne.produit.nom,
    'quantite': ligne.quantite,
    'unite': ligne.produit.description,
    if (int.tryParse(ligne.produit.id) != null)
      'produit_id': int.parse(ligne.produit.id),
  };

  @override
  Future<Demande> modifier(Demande demande) async {
    final lignes = demande.lignes.map(_ligneJson).toList();
    await Api.modifierDemande(
      int.parse(demande.id),
      lignes: lignes,
      urgence: demande.urgency,
      remarque: demande.remark,
    );
    notifyListeners();
    return demande;
  }

  @override
  Future<void> annuler(String id, String motif) async {
    final numId = int.tryParse(id) ?? 0;
    if (motif.isNotEmpty) {
      await Api.annuler(numId, motif);
    } else {
      await Api.annulerOuverte(numId);
    }
    notifyListeners();
  }
}

class ApiStockRepository implements StockRepository {
  @override
  Future<List<Produit>> getStock() async {
    if (!Api.connecte) return const [];
    final list = await Api.stock();
    return list.map((item) {
      final map = item as Map<String, dynamic>;
      final unite = map['unite']?.toString() ?? '';
      final description = map['description']?.toString() ?? '';
      return Produit(
        id: map['id'].toString(),
        nom: map['produit'] ?? '',
        description: description.isNotEmpty
            ? description
            : (unite.isNotEmpty ? unite : 'Stock'),
        quantite: (map['quantite'] as num?)?.toInt() ?? 0,
        seuilMinimum: (map['seuil_min'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }
}

class ApiProfilRepository implements ProfilRepository {
  @override
  Future<Commercant> getProfil() async {
    final p = await profilCourant();
    return Commercant(
      nom: p['nom_commerce'] ?? p['username'] ?? '',
      telephone: p['telephone'] ?? '',
      adresse: p['adresse'] ?? '',
      horaires: p['horaires'] ?? '',
    );
  }

  @override
  Future<Commercant> modifierProfil(Commercant commercant) async {
    viderProfilCache(); // the position may have changed
    final p = await Api.majProfil({
      'nom_commerce': commercant.nom,
      'telephone': commercant.telephone,
      'adresse': commercant.adresse,
      'horaires': commercant.horaires,
    });
    return Commercant(
      nom: p['nom_commerce'] ?? commercant.nom,
      telephone: p['telephone'] ?? commercant.telephone,
      adresse: p['adresse'] ?? commercant.adresse,
      horaires: p['horaires'] ?? commercant.horaires,
    );
  }
}

class ApiCatalogueRepository implements CatalogueRepository {
  @override
  Future<List<ProduitCatalogue>> getCatalogue({String recherche = ''}) async {
    if (!Api.connecte) return const [];
    // the position is optional: without it the API simply omits the distance
    double? lat;
    double? lng;
    try {
      final profil = await profilCourant();
      lat = (profil['lat'] as num?)?.toDouble();
      lng = (profil['lng'] as num?)?.toDouble();
    } on ApiException {
      lat = lng = null;
    }
    final list = await Api.catalogue(
      recherche: recherche,
      lat: lat,
      lng: lng,
    );
    return list.map<ProduitCatalogue>((item) {
      final map = item as Map<String, dynamic>;
      return ProduitCatalogue(
        id: map['id'].toString(),
        nom: map['produit']?.toString() ?? '',
        description: map['description']?.toString() ?? '',
        unite: map['unite']?.toString() ?? '',
        disponible: (map['quantite'] as num?)?.toInt() ?? 0,
        distributeurId: (map['distributeur_id'] as num?)?.toInt() ?? 0,
        distributeurNom: map['distributeur_nom']?.toString() ?? '',
        distributeurTelephone: map['distributeur_tel']?.toString() ?? '',
        distributeurVehicule: map['distributeur_vehicule']?.toString() ?? '',
        distanceKm: (map['distance_km'] as num?)?.toDouble(),
      );
    }).toList();
  }
}

class ApiDistributeurRepository implements DistributeurRepository {
  @override
  Future<List<Distributeur>> getFavoris() async {
    return const [];
  }
}

class ApiNotificationRepository implements NotificationRepository {
  @override
  Future<List<NotificationMerchant>> getNotifications() async {
    if (!Api.connecte) return const [];
    final list = await Api.notifications();
    return list.map((item) {
      final map = item as Map<String, dynamic>;
      return NotificationMerchant(
        id: map['id'].toString(),
        titre: 'Mise à jour de votre demande',
        message: map['message'] ?? '',
        date: map['created_at']?.toString().split('T').first ?? '',
        lue: map['lue'] == true,
      );
    }).toList();
  }
}
