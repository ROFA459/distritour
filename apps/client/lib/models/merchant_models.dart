class Produit {
  final String id;
  final String nom;
  final String description;
  final int quantite;

  const Produit({
    required this.id,
    required this.nom,
    required this.description,
    this.quantite = 0,
  });
}

class LigneDemande {
  final Produit produit;
  int quantite;

  LigneDemande({required this.produit, required this.quantite});
}

enum StatutDemande { enAttente, enCours, livree, annulee }

class Demande {
  final String id;
  final String titre;
  final String date;
  final StatutDemande statut;
  final List<LigneDemande> lignes;

  Demande({
    required this.id,
    required this.titre,
    required this.date,
    required this.statut,
    required this.lignes,
    this.commerce = 'Épicerie El Baraka',
    this.isUrgent = false,
    this.distanceKm = 0,
    this.poidsKg = 120,
  });

  int get nombreProduits =>
      lignes.fold(0, (total, ligne) => total + ligne.quantite);

  final String commerce;
  final bool isUrgent;
  final double distanceKm;
  final int poidsKg;

  Demande copyWith({
    String? titre,
    String? date,
    StatutDemande? statut,
    List<LigneDemande>? lignes,
    String? commerce,
    bool? isUrgent,
    double? distanceKm,
    int? poidsKg,
  }) {
    return Demande(
      id: id,
      titre: titre ?? this.titre,
      date: date ?? this.date,
      statut: statut ?? this.statut,
      lignes: lignes ?? this.lignes,
      commerce: commerce ?? this.commerce,
      isUrgent: isUrgent ?? this.isUrgent,
      distanceKm: distanceKm ?? this.distanceKm,
      poidsKg: poidsKg ?? this.poidsKg,
    );
  }
}

class Distributeur {
  final String id;
  final String nom;
  final String specialite;
  final double note;
  final int avis;

  const Distributeur({
    required this.id,
    required this.nom,
    required this.specialite,
    required this.note,
    required this.avis,
  });
}

class NotificationMerchant {
  final String id;
  final String titre;
  final String message;
  final String date;

  const NotificationMerchant({
    required this.id,
    required this.titre,
    required this.message,
    required this.date,
  });
}

class Commercant {
  final String nom;
  final String telephone;
  final String adresse;
  final String horaires;

  const Commercant({
    required this.nom,
    required this.telephone,
    required this.adresse,
    required this.horaires,
  });
}
