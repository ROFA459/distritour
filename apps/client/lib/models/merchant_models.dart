class Produit {
  final String id;
  final String nom;
  final String description;
  final int quantite;
  final int seuilMinimum;

  const Produit({
    required this.id,
    required this.nom,
    required this.description,
    this.quantite = 0,
    this.seuilMinimum = 0,
  });
}

class LigneDemande {
  final Produit produit;
  int quantite;

  LigneDemande({required this.produit, required this.quantite});
}

enum StatutDemande { enAttente, acceptee, enCours, livree, annulee, expiree }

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
    this.distributeurId,
    this.commerce = '',
    this.isUrgent = false,
    this.distanceKm = 0,
    this.poidsKg = 0,
    this.urgency = 'aucune',
    this.remark = '',
    this.evaluated = false,
    this.commerceAdresse = '',
    this.commerceTelephone = '',
    this.distributeurNom = '',
    this.distributeurTelephone = '',
    this.distributeurVehicule = '',
  });

  int get nombreProduits =>
      lignes.fold(0, (total, ligne) => total + ligne.quantite);

  /// Distributor this request is addressed to (catalogue order), null if open.
  final int? distributeurId;
  final String commerce;
  final bool isUrgent;
  final double distanceKm;
  final int poidsKg;
  final String urgency;
  final String remark;
  final bool evaluated;
  final String commerceAdresse;
  final String commerceTelephone;
  final String distributeurNom;
  final String distributeurTelephone;
  final String distributeurVehicule;

  Demande copyWith({
    String? titre,
    String? date,
    StatutDemande? statut,
    List<LigneDemande>? lignes,
    int? distributeurId,
    String? commerce,
    bool? isUrgent,
    double? distanceKm,
    int? poidsKg,
    String? urgency,
    String? remark,
    bool? evaluated,
    String? commerceAdresse,
    String? commerceTelephone,
    String? distributeurNom,
    String? distributeurTelephone,
    String? distributeurVehicule,
  }) {
    return Demande(
      id: id,
      titre: titre ?? this.titre,
      date: date ?? this.date,
      statut: statut ?? this.statut,
      lignes: lignes ?? this.lignes,
      distributeurId: distributeurId ?? this.distributeurId,
      commerce: commerce ?? this.commerce,
      isUrgent: isUrgent ?? this.isUrgent,
      distanceKm: distanceKm ?? this.distanceKm,
      poidsKg: poidsKg ?? this.poidsKg,
      urgency: urgency ?? this.urgency,
      remark: remark ?? this.remark,
      evaluated: evaluated ?? this.evaluated,
      commerceAdresse: commerceAdresse ?? this.commerceAdresse,
      commerceTelephone: commerceTelephone ?? this.commerceTelephone,
      distributeurNom: distributeurNom ?? this.distributeurNom,
      distributeurTelephone:
          distributeurTelephone ?? this.distributeurTelephone,
      distributeurVehicule: distributeurVehicule ?? this.distributeurVehicule,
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
  final bool lue;

  const NotificationMerchant({
    required this.id,
    required this.titre,
    required this.message,
    required this.date,
    this.lue = false,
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

/// A product published by a distributor, as the shop sees it in the catalogue.
class ProduitCatalogue {
  const ProduitCatalogue({
    required this.id,
    required this.nom,
    required this.description,
    required this.unite,
    required this.disponible,
    required this.distributeurId,
    required this.distributeurNom,
    this.distributeurTelephone = '',
    this.distributeurVehicule = '',
    this.distanceKm,
  });

  /// Stock id on the distributor side: travels with the request line.
  final String id;
  final String nom;
  final String description;
  final String unite;

  /// Quantity the distributor still has available.
  final int disponible;
  final int distributeurId;
  final String distributeurNom;
  final String distributeurTelephone;
  final String distributeurVehicule;
  final double? distanceKm;

  bool get enRupture => disponible <= 0;

  /// "Carton · 12 x 1 L" — what the card shows under the name.
  String get sousTitre =>
      [unite, description].where((part) => part.isNotEmpty).join(' · ');
}
