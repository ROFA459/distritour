/// Liste des noms et chemins des routes de l'application
abstract class AppRoutes {
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String register = '/register';

  static const String accueil = '/accueil';
  static const String demandes = '/demandes';
  static const String nouvelleDemande = '/demandes/nouvelle';
  static const String ajouterProduit = '/demandes/nouvelle/produit';
  static const String demandeEnvoyee = '/demandes/envoyee';
  static const String suiviDemande = '/demandes/:id/suivi';
  static const String distributeur = '/demandes/:id/distributeur';
  static const String detailDemande = '/demandes/:id';
  static const String modifierDemande = '/demandes/:id/modifier';
  static const String annulerDemande = '/demandes/:id/annuler';

  static const String stock = '/stock';
  static const String compte = '/compte';
  static const String compteParametres = '/compte/parametres';
  static const String compteProfil = '/compte/profil';
  static const String compteAide = '/compte/aide';
  static const String compteFavoris = '/compte/favoris';
  static const String compteEvaluer = '/compte/evaluer';
  static const String compteHistorique = '/compte/historique';
  static const String compteSupprimer = '/compte/supprimer';
  static const String notifications = '/notifications';
  static const String statistiques = '/statistiques';

  static const String home = accueil;
  static const String tours = demandes;
  static const String tourDetail = suiviDemande;
  static const String profile = '/profile';
  static const String settings = '/settings';

  static const String distributorRequests = '/distributeur/demandes';
  static const String distributorTour = '/distributeur/tournee';
  static const String distributorStock = '/distributeur/stock';
  static const String distributorStats = '/distributeur/stats';
  static const String distributorAccount = '/distributeur/compte';
  static const String distributorProfile = '/distributeur/compte/profil';
  static const String distributorNotifications = '/distributeur/notifications';
  static const String distributorOpenRequests =
      '/distributeur/demandes/ouvertes';
  static const String distributorRadius = '/distributeur/demandes/rayon';
  static const String distributorRequestDetail = '/distributeur/demandes/:id';
  static const String distributorAcceptRequest =
      '/distributeur/demandes/:id/accepter';
  static const String distributorReleaseRequest =
      '/distributeur/demandes/:id/liberer';
  static const String distributorRouteMap = '/distributeur/tournee/carte';
  static const String distributorTourContacts =
      '/distributeur/tournee/contacts';
  static const String distributorConfirmDelivery =
      '/distributeur/tournee/arret/:id/confirmer';
  static const String distributorDeliveryValidated =
      '/distributeur/tournee/arret/:id/validee';
  static const String distributorContactMerchant =
      '/distributeur/tournee/arret/:id/contact';
  static const String distributorAddStock = '/distributeur/stock/ajouter';
  static const String distributorStatsDetail = '/distributeur/stats/detail';
}
