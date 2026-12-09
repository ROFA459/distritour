import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/distri_tour_app.dart';
import 'package:flutter/material.dart';

import 'routing/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DistriTourClientApp());
}

class DistriTourClientApp extends StatelessWidget {
  const DistriTourClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return DistriTourApp(
      title: 'DistriTour Commerçant',
      appType: AppType.merchant,
      routerConfig: appRouter,
    );
  }
}
