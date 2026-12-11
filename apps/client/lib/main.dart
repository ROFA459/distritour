import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/core/services/api.dart';
import 'package:distritour_shared/distri_tour_app.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/distributor_state.dart';
import 'data/mock_distributor_repositories.dart';
import 'data/merchant_state.dart';
import 'data/mock_merchant_repositories.dart';
import 'routing/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final demandes = MockDemandeRepository();
  final distributeur = MockDistributorRepository(demandes: demandes);
  final stock = MockStockRepository();
  final profil = MockProfilRepository();
  final distributeurs = MockDistributeurRepository();
  final notifications = MockNotificationRepository();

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
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              DistributorDataController(repository: distributeur)..load(),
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
