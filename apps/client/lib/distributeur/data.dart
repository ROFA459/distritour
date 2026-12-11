import 'package:flutter/foundation.dart';
import 'package:distritour_shared/core/services/api.dart';

/// ─────────────────────────────────────────────────────────────
/// DONNÉES MOCK (en mémoire). Aucun backend : tout est local.
/// Plus tard : remplacer DistribStore par des repositories API.
/// ─────────────────────────────────────────────────────────────

String fmtInt(num n) =>
    n.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ' ');

String fmtKm(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

String produitsLabel(int n) => '$n produit${n > 1 ? 's' : ''}';

enum DemandeStatus { ouverte, aTraiter, enCours, terminee }

enum StockStatus { disponible, faible, rupture }

class Ligne {
  const Ligne(this.produit, this.qte, this.poidsKg);
  final String produit;
  final int qte;
  final int poidsKg;
}

class Demande {
  Demande({
    required this.id,
    required this.commerce,
    required this.adresse,
    required this.tel,
    required this.resume,
    required this.hint,
    required this.lignes,
    required this.km,
    required this.lat,
    required this.lng,
    this.urgente = false,
    this.status = DemandeStatus.aTraiter,
  });

  final String id;
  final String commerce;
  final String adresse;
  final String tel;
  final String resume;
  final String hint;
  final List<Ligne> lignes;
  final double km;
  final double lat;
  final double lng;
  bool urgente;
  DemandeStatus status;
  bool refusee = false;

  int get nbProduits => lignes.length;
  int get poidsKg => lignes.fold(0, (s, l) => s + l.poidsKg);
  bool get acceptee => status == DemandeStatus.aTraiter || status == DemandeStatus.enCours;
}

class ProduitStock {
  ProduitStock({
    required this.id,
    required this.nom,
    required this.cond,
    required this.qte,
    required this.unite,
    required this.seuil,
  });

  final String id;
  String nom;
  String cond;
  int qte;
  String unite;
  int seuil;

  StockStatus get status {
    if (qte == 0) return StockStatus.rupture;
    if (qte <= seuil) return StockStatus.faible;
    return StockStatus.disponible;
  }
}

class StatsData {
  StatsData._();
  static const week = [4, 6, 5, 8, 7, 5, 3];
  static const weekLabels = ['Lun', 'Ma', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
  static const month = [36, 37, 41, 38];
  static const monthLabels = ['1-7', '8-14', '15-21', '22-24'];
  static const year = [140, 135, 150, 148, 152, 145, 160, 155, 150, 149, 152, 0];
  static const yearLabels = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

  static int sum(List<int> v) => v.fold(0, (a, b) => a + b);
}

class DistribStore extends ChangeNotifier {
  DistribStore._();
  static final DistribStore I = DistribStore._();

  // Profil
  String telephone = '0661 23 45 67';
  String vehicule = 'Camionnette';
  int capaciteKg = 1500;
  String zone = 'Rayon de 25 km autour de Bouira';
  int limite = 20;

  // Réglages
  int rayonKm = 25;
  int statsMode = 0; // 0 semaine, 1 mois, 2 année
  int chargementBase = 1500; // charge déjà prévue (mock)

  final List<Demande> demandes = [
    Demande(
      id: 'd1',
      commerce: 'Épicerie El Baraka',
      adresse: '12 rue des Frères Amrani, Bouira',
      tel: '0555 12 34 56',
      resume: 'Lait, huile, sucre',
      hint: 'Prochain arrêt à proximité',
      km: 1.2,
      lat: 36.3749,
      lng: 3.9020,
      urgente: true,
      lignes: const [Ligne('Lait · 1 L', 12, 12), Ligne('Huile · 1 L', 6, 6), Ligne('Sucre · 1 kg', 10, 10)],
    ),
    Demande(
      id: 'd2',
      commerce: 'Supérette Nour',
      adresse: '8 avenue de l’Indépendance, Bouira',
      tel: '0661 45 67 89',
      resume: 'Eau minérale, jus',
      hint: 'À 4,1 km sur votre trajet',
      km: 4.1,
      lat: 36.3801,
      lng: 3.9087,
      lignes: const [Ligne('Eau minérale · 1,5 L', 24, 36), Ligne('Jus · 1 L', 12, 12)],
    ),
    Demande(
      id: 'd3',
      commerce: 'Kiosque de la Place',
      adresse: 'Place du 1er Novembre, Bouira',
      tel: '0770 98 76 54',
      resume: 'Biscuits, boissons',
      hint: 'À 7,8 km sur votre trajet',
      km: 7.8,
      lat: 36.3902,
      lng: 3.9155,
      lignes: const [Ligne('Biscuits · paquet', 40, 8), Ligne('Boissons · 33 cl', 48, 16)],
    ),
    Demande(
      id: 'o1',
      commerce: 'Kiosque de la Place',
      adresse: 'Rue Larbi Ben M’hidi, Bouira',
      tel: '0770 11 22 33',
      resume: 'Eau, jus, snacks',
      hint: 'Dans votre rayon de recherche',
      km: 2.4,
      lat: 36.3772,
      lng: 3.8991,
      status: DemandeStatus.ouverte,
      lignes: const [Ligne('Eau minérale · 1,5 L', 12, 18), Ligne('Jus · 1 L', 6, 6), Ligne('Snacks · carton', 2, 6)],
    ),
    Demande(
      id: 'o2',
      commerce: 'Boulangerie Amine',
      adresse: 'Cité des 100 logements, Bouira',
      tel: '0550 44 55 66',
      resume: 'Farine, levure',
      hint: 'Dans votre rayon de recherche',
      km: 4.1,
      lat: 36.3835,
      lng: 3.9102,
      status: DemandeStatus.ouverte,
      lignes: const [Ligne('Farine · 25 kg', 4, 100), Ligne('Levure · 500 g', 20, 20)],
    ),
  ];

  final List<String> tourOrder = ['d1', 'd2', 'd3'];

  final List<ProduitStock> stock = [
    ProduitStock(id: 'p1', nom: 'Lait UHT', cond: 'Carton de 12 × 1 L', qte: 48, unite: 'colis', seuil: 10),
    ProduitStock(id: 'p2', nom: 'Huile de table', cond: 'Carton de 6 × 1 L', qte: 8, unite: 'colis', seuil: 10),
    ProduitStock(id: 'p3', nom: 'Sucre blanc', cond: 'Sac de 5 kg', qte: 6, unite: 'sacs', seuil: 10),
    ProduitStock(id: 'p4', nom: 'Eau minérale', cond: 'Pack de 6 × 1,5 L', qte: 0, unite: 'colis', seuil: 10),
  ];

  static const int _autresReferences = 20; // mock : 20 autres références hors liste

  // ─── Demandes ──────────────────────────────────────────────
  Demande byId(String id) => demandes.firstWhere((d) => d.id == id);

  List<Demande> byStatus(DemandeStatus s) => demandes.where((d) => d.status == s).toList();

  List<Demande> get ouvertes => demandes
      .where((d) => d.status == DemandeStatus.ouverte && !d.refusee && d.km <= rayonKm)
      .toList();

  int ouvertesDans(int km) => demandes
      .where((d) => d.status == DemandeStatus.ouverte && !d.refusee && d.km <= km)
      .length;

  int get nbAcceptees => demandes.where((d) => d.acceptee).length;

  int chargementAvec(Demande d) => chargementBase + d.poidsKg;

  void accept(String id) {
    final d = byId(id);
    d.status = DemandeStatus.aTraiter;
    tourOrder.add(id);
    tourOrder.sort((a, b) => byId(a).km.compareTo(byId(b).km));
    chargementBase += d.poidsKg;
    notifyListeners();
  }

  void release(String id) {
    final d = byId(id);
    d.status = DemandeStatus.ouverte;
    tourOrder.remove(id);
    chargementBase -= d.poidsKg;
    notifyListeners();
  }

  /// Refus, ou demande déjà prise par un autre distributeur
  void hide(String id) {
    byId(id).refusee = true;
    notifyListeners();
  }

  void prepareTour() {
    for (final d in demandes) {
      if (d.status == DemandeStatus.aTraiter) d.status = DemandeStatus.enCours;
    }
    notifyListeners();
  }

  void confirmDelivery(String id) {
    byId(id).status = DemandeStatus.terminee;
    notifyListeners();
  }

  // ─── Tournée ───────────────────────────────────────────────
  List<Demande> get stops => [for (final id in tourOrder) byId(id)];

  int get livres => stops.where((d) => d.status == DemandeStatus.terminee).length;

  Demande? get nextStop {
    for (final d in stops) {
      if (d.status != DemandeStatus.terminee) return d;
    }
    return null;
  }

  double get tourKm => stops.isEmpty ? 0 : stops.last.km * 1.59;
  int get tourMin => (tourKm * 3.06).round();

  // ─── Stock ─────────────────────────────────────────────────
  int get catalogue => _autresReferences + stock.length;
  int get alertes => stock.where((p) => p.status != StockStatus.disponible).length;

  ProduitStock? produit(String id) {
    for (final p in stock) {
      if (p.id == id) return p;
    }
    return null;
  }

  void saveProduit(ProduitStock p) {
    final i = stock.indexWhere((e) => e.id == p.id);
    if (i >= 0) {
      stock[i] = p;
    } else {
      stock.add(p);
    }
    notifyListeners();
  }

  // ─── Réglages ──────────────────────────────────────────────
  void setRayon(int km) {
    rayonKm = km;
    notifyListeners();
  }

  void setStatsMode(int m) {
    statsMode = m;
    notifyListeners();
  }

  void saveProfil({
    required String tel,
    required String veh,
    required int capacite,
    required String zoneTxt,
    required int limiteMax,
  }) {
    telephone = tel;
    vehicule = veh;
    capaciteKg = capacite;
    zone = zoneTxt;
    limite = limiteMax;
    notifyListeners();
  }
}
