import 'package:flutter/foundation.dart';
import 'package:distritour_shared/core/services/api.dart';
import '../models/merchant_models.dart';
import 'merchant_repositories.dart';

class ApiDemandeRepository extends ChangeNotifier implements DemandeRepository {
  @override
  Future<List<Demande>> getDemandes() async {
    if (!Api.connecte) return const [];
    try {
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
          'livree' => StatutDemande.livree,
          'annulee' => StatutDemande.annulee,
          _ => StatutDemande.enAttente,
        };

        return Demande(
          id: map['id'].toString(),
          titre: listLignes.map((e) => e.produit.nom).join(', '),
          date: map['created_at']?.toString().split('T').first ?? "Aujourd'hui",
          statut: status,
          commerce: 'Mon Commerce',
          isUrgent:
              map['urgence'] == 'aujourdhui' || map['urgence'] == 'urgent',
          lignes: listLignes,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<Demande> creer(Demande demande) async {
    final lignesJson = demande.lignes
        .map(
          (l) => {
            'produit': l.produit.nom,
            'quantite': l.quantite,
            'unite': l.produit.description,
          },
        )
        .toList();

    await Api.creerDemande(
      lignes: lignesJson,
      lat: 36.75,
      lng: 3.05,
      urgence: demande.isUrgent ? 'aujourdhui' : 'aucune',
    );
    notifyListeners();
    return demande;
  }

  @override
  Future<Demande> modifier(Demande demande) async {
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
    try {
      final list = await Api.stock();
      return list.map((item) {
        final map = item as Map<String, dynamic>;
        return Produit(
          id: map['id'].toString(),
          nom: map['produit'] ?? '',
          description: map['owner_role'] == 'livreur'
              ? 'Disponible chez le distributeur'
              : 'Mon stock',
          quantite: (map['quantite'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }
}

class ApiProfilRepository implements ProfilRepository {
  @override
  Future<Commercant> getProfil() async {
    if (!Api.connecte) {
      return const Commercant(
        nom: 'Mon Commerce',
        telephone: '',
        adresse: '',
        horaires: '08:00 – 20:00',
      );
    }
    try {
      final p = await Api.profil();
      return Commercant(
        nom: p['nom_commerce'] ?? p['username'] ?? '',
        telephone: p['telephone'] ?? '',
        adresse: p['adresse'] ?? '',
        horaires: p['horaires'] ?? '08:00 – 20:00',
      );
    } catch (_) {
      return const Commercant(
        nom: 'Mon Commerce',
        telephone: '',
        adresse: '',
        horaires: '08:00 – 20:00',
      );
    }
  }

  @override
  Future<Commercant> modifierProfil(Commercant commercant) async {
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

class ApiDistributeurRepository implements DistributeurRepository {
  @override
  Future<List<Distributeur>> getFavoris() async {
    return const [
      Distributeur(
        id: '1',
        nom: 'Distri Tour Partner',
        specialite: 'Produits alimentaires',
        note: 4.9,
        avis: 42,
      ),
    ];
  }
}

class ApiNotificationRepository implements NotificationRepository {
  @override
  Future<List<NotificationMerchant>> getNotifications() async {
    if (!Api.connecte) return const [];
    try {
      final list = await Api.notifications();
      return list.map((item) {
        final map = item as Map<String, dynamic>;
        return NotificationMerchant(
          id: map['id'].toString(),
          titre: 'Notification',
          message: map['message'] ?? '',
          date: map['created_at']?.toString().split('T').first ?? '',
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }
}
