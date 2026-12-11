import 'package:distritour_shared/core/services/api.dart';
import '../models/merchant_models.dart';

abstract class DemandeRepository {
  Future<List<Demande>> getDemandes();
  Future<Demande> creer(Demande demande);
  Future<Demande> modifier(Demande demande);
  Future<void> annuler(String id, String motif);
}

abstract class StockRepository {
  Future<List<Produit>> getStock();
}

abstract class ProfilRepository {
  Future<Commercant> getProfil();
  Future<Commercant> modifierProfil(Commercant commercant);
}

abstract class DistributeurRepository {
  Future<List<Distributeur>> getFavoris();
}

abstract class NotificationRepository {
  Future<List<NotificationMerchant>> getNotifications();
}
