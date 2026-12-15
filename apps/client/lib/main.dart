import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/core/services/api.dart';
import 'package:distritour_shared/distri_tour_app.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/api_distributor_repositories.dart';
import 'data/api_merchant_repositories.dart';
import 'data/distributor_state.dart';
import 'data/merchant_state.dart';
import 'routing/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.chargerSession();

  final demandes = ApiDemandeRepository();
  final distributeur = ApiDistributorRepository();
  final stock = ApiStockRepository();
  final profil = ApiProfilRepository();
  final distributeurs = ApiDistributeurRepository();
  final notifications = ApiNotificationRepository();
  final catalogue = ApiCatalogueRepository();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => MerchantDataController(
            demandes: demandes,
            stock: stock,
            profil: profil,
            distributeurs: distributeurs,
            notifications: notifications,
            catalogue: catalogue,
          )..load(),
          lazy: true,
        ),
        ChangeNotifierProvider(
          create: (_) =>
              DistributorDataController(repository: distributeur)..load(),
          lazy: true,
        ),
      ],
      child: const DistriTourClientApp(),
    ),
  );
}

class DistriTourClientApp extends StatelessWidget {
  const DistriTourClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return DistriTourApp(
      title: 'DistriTour',
      appType: AppType.merchant,
      routerConfig: appRouter,
    );
  }
}
