import '../models/distributor_models.dart';
import '../models/merchant_models.dart';

abstract class DistributorRepository {
  Future<List<Demande>> getDemandes();
  void setSearchRadius(double value) {}
  Future<void> updateDemandeStatus(String id, StatutDemande status);
  Future<void> confirmerLivraison(String id);
  Future<List<Arret>> getArrets();
  Future<List<ProduitStock>> getStock();
  Future<void> saveProduit(ProduitStock produit);
  Future<Tournee> getTournee();
  Future<ProfilDistributeur> getProfil();
  Future<ProfilDistributeur> updateProfil(ProfilDistributeur profil);
  Future<StatsPeriode> getStats(StatsPeriod period);
  Future<List<NotificationMerchant>> getNotifications();
  Future<void> marquerNotificationLue(String id);
}
