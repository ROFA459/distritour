import '../models/merchant_models.dart';
import 'package:flutter/foundation.dart';

import 'merchant_repositories.dart';

class MockDemandeRepository extends ChangeNotifier
    implements DemandeRepository {
  final List<Demande> _demandes = [
    Demande(
      id: '1',
      titre: 'Lait, huile, sucre',
      date: "Aujourd'hui",
      statut: StatutDemande.enAttente,
      commerce: 'Épicerie El Baraka',
      isUrgent: true,
      poidsKg: 720,
      lignes: [
        LigneDemande(
          produit: const Produit(
            id: '1',
            nom: 'Lait',
            description: 'Brique de 1 L',
          ),
          quantite: 12,
        ),
        LigneDemande(
          produit: const Produit(
            id: '2',
            nom: 'Huile',
            description: 'Bouteille de 1 L',
          ),
          quantite: 6,
        ),
        LigneDemande(
          produit: const Produit(
            id: '3',
            nom: 'Sucre',
            description: 'Sachet de 1 kg',
          ),
          quantite: 10,
        ),
      ],
    ),
    Demande(
      id: '2',
      titre: 'Eau minérale, jus',
      date: "Aujourd'hui",
      statut: StatutDemande.enAttente,
      commerce: 'Supérette Nour',
      distanceKm: 4.1,
      poidsKg: 520,
      lignes: [
        LigneDemande(
          produit: const Produit(
            id: '4',
            nom: 'Eau minérale',
            description: 'Bouteille de 1,5 L',
          ),
          quantite: 1,
        ),
        LigneDemande(
          produit: const Produit(id: '7', nom: 'Jus', description: '1 L'),
          quantite: 2,
        ),
      ],
    ),
    Demande(
      id: '3',
      titre: 'Biscuits, boissons',
      date: "Aujourd'hui",
      statut: StatutDemande.enAttente,
      commerce: 'Kiosque de la Place',
      distanceKm: 7.8,
      poidsKg: 260,
      lignes: [
        LigneDemande(
          produit: const Produit(
            id: '8',
            nom: 'Biscuits',
            description: 'Paquet',
          ),
          quantite: 1,
        ),
        LigneDemande(
          produit: const Produit(
            id: '9',
            nom: 'Boissons',
            description: 'Bouteille',
          ),
          quantite: 1,
        ),
      ],
    ),
    Demande(
      id: '4',
      titre: 'Farine, levure',
      date: "Aujourd'hui",
      statut: StatutDemande.enAttente,
      commerce: 'Boulangerie Amine',
      distanceKm: 4.1,
      poidsKg: 140,
      lignes: [
        LigneDemande(
          produit: const Produit(
            id: '5',
            nom: 'Farine',
            description: 'Paquet de 1 kg',
          ),
          quantite: 1,
        ),
        LigneDemande(
          produit: const Produit(id: '6', nom: 'Levure', description: 'Sachet'),
          quantite: 1,
        ),
      ],
    ),
    Demande(
      id: '5',
      titre: 'Lait, huile, sucre',
      date: "Aujourd'hui",
      statut: StatutDemande.enCours,
      commerce: 'Épicerie El Baraka',
      isUrgent: true,
      poidsKg: 720,
      lignes: [
        LigneDemande(
          produit: const Produit(
            id: '1',
            nom: 'Lait',
            description: 'Brique de 1 L',
          ),
          quantite: 12,
        ),
        LigneDemande(
          produit: const Produit(
            id: '2',
            nom: 'Huile',
            description: 'Bouteille de 1 L',
          ),
          quantite: 6,
        ),
        LigneDemande(
          produit: const Produit(
            id: '3',
            nom: 'Sucre',
            description: 'Sachet de 1 kg',
          ),
          quantite: 10,
        ),
      ],
    ),
    Demande(
      id: '6',
      titre: 'Eau minérale, jus',
      date: "Aujourd'hui",
      statut: StatutDemande.enCours,
      commerce: 'Supérette Nour',
      distanceKm: 4.1,
      poidsKg: 520,
      lignes: [
        LigneDemande(
          produit: const Produit(
            id: '4',
            nom: 'Eau minérale',
            description: 'Bouteille de 1,5 L',
          ),
          quantite: 1,
        ),
        LigneDemande(
          produit: const Produit(id: '7', nom: 'Jus', description: '1 L'),
          quantite: 2,
        ),
      ],
    ),
    Demande(
      id: '7',
      titre: 'Biscuits, boissons',
      date: "Aujourd'hui",
      statut: StatutDemande.enCours,
      commerce: 'Kiosque de la Place',
      distanceKm: 7.8,
      poidsKg: 260,
      lignes: [
        LigneDemande(
          produit: const Produit(
            id: '8',
            nom: 'Biscuits',
            description: 'Paquet',
          ),
          quantite: 1,
        ),
        LigneDemande(
          produit: const Produit(
            id: '9',
            nom: 'Boissons',
            description: 'Bouteille',
          ),
          quantite: 1,
        ),
      ],
    ),
  ];

  @override
  Future<List<Demande>> getDemandes() async =>
      List<Demande>.unmodifiable(_demandes);

  @override
  Future<Demande> creer(Demande demande) async {
    _demandes.add(demande);
    notifyListeners();
    return demande;
  }

  @override
  Future<Demande> modifier(Demande demande) async {
    final index = _demandes.indexWhere((item) => item.id == demande.id);
    if (index < 0) throw StateError('Demande introuvable : ${demande.id}');
    _demandes[index] = demande;
    notifyListeners();
    return demande;
  }

  @override
  Future<void> annuler(String id, String motif) async {
    final index = _demandes.indexWhere((item) => item.id == id);
    if (index >= 0) {
      _demandes[index] = _demandes[index].copyWith(
        statut: StatutDemande.annulee,
      );
      notifyListeners();
    }
  }
}

class MockStockRepository implements StockRepository {
  @override
  Future<List<Produit>> getStock() async => const [
    Produit(id: '1', nom: 'Lait', description: '1 L', quantite: 4),
    Produit(id: '2', nom: 'Huile', description: '1 L', quantite: 2),
    Produit(id: '3', nom: 'Sucre', description: '1 kg', quantite: 3),
    Produit(id: '5', nom: 'Farine', description: '1 kg', quantite: 20),
  ];
}

class MockProfilRepository implements ProfilRepository {
  Commercant _profil = const Commercant(
    nom: 'Épicerie El Baraka',
    telephone: '0555 12 34 56',
    adresse: '12 rue des Frères Amrani, Bouira',
    horaires: '08:00 – 20:00',
  );
  @override
  Future<Commercant> getProfil() async => _profil;
  @override
  Future<Commercant> modifierProfil(Commercant commercant) async {
    _profil = commercant;
    return _profil;
  }
}

class MockDistributeurRepository implements DistributeurRepository {
  @override
  Future<List<Distributeur>> getFavoris() async => const [
    Distributeur(
      id: '1',
      nom: 'Distri Nord',
      specialite: 'Produits laitiers · Épicerie',
      note: 4.8,
      avis: 124,
    ),
    Distributeur(
      id: '2',
      nom: 'Proxi Distribution',
      specialite: 'Boissons · Produits du quotidien',
      note: 4.6,
      avis: 86,
    ),
  ];
}

class MockNotificationRepository implements NotificationRepository {
  @override
  Future<List<NotificationMerchant>> getNotifications() async => const [
    NotificationMerchant(
      id: '1',
      titre: 'Votre livraison est en route',
      message: 'Encore 2 arrêts avant Épicerie El Baraka.',
      date: "À l'instant",
    ),
    NotificationMerchant(
      id: '2',
      titre: 'Demande en attente',
      message: 'Eau minérale · Livraison souhaitée sous 48 h.',
      date: 'Aujourd’hui',
    ),
    NotificationMerchant(
      id: '3',
      titre: 'Merci pour votre confiance',
      message: 'Retrouvez vos commandes et donnez votre avis.',
      date: 'Hier',
    ),
  ];
}

class MockCatalogueRepository implements CatalogueRepository {
  /// Mirrors what two distributors publish, with one line out of stock.
  static const catalogue = <ProduitCatalogue>[
    ProduitCatalogue(
      id: '101',
      nom: 'Lait UHT',
      description: 'Carton de 12 × 1 L',
      unite: 'carton',
      disponible: 48,
      distributeurId: 7,
      distributeurNom: 'Distri Nord',
      distributeurTelephone: '0661 23 45 67',
      distributeurVehicule: 'Camionnette',
      distanceKm: 2.4,
    ),
    ProduitCatalogue(
      id: '102',
      nom: 'Huile de table',
      description: 'Carton de 6 × 1 L',
      unite: 'carton',
      disponible: 8,
      distributeurId: 7,
      distributeurNom: 'Distri Nord',
      distributeurTelephone: '0661 23 45 67',
      distributeurVehicule: 'Camionnette',
      distanceKm: 2.4,
    ),
    ProduitCatalogue(
      id: '103',
      nom: 'Eau minérale',
      description: 'Pack de 6 × 1,5 L',
      unite: 'pack',
      disponible: 0,
      distributeurId: 9,
      distributeurNom: 'Proxi Distribution',
      distanceKm: 5.1,
    ),
    ProduitCatalogue(
      id: '104',
      nom: 'Sucre blanc',
      description: 'Sac de 5 kg',
      unite: 'sac',
      disponible: 30,
      distributeurId: 9,
      distributeurNom: 'Proxi Distribution',
      distanceKm: 5.1,
    ),
  ];

  @override
  Future<List<ProduitCatalogue>> getCatalogue({String recherche = ''}) async {
    if (recherche.isEmpty) return catalogue;
    final terme = recherche.toLowerCase();
    return catalogue
        .where((produit) => produit.nom.toLowerCase().contains(terme))
        .toList();
  }
}
