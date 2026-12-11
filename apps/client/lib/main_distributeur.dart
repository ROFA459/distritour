import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:distritour_shared/core/services/api.dart';

import 'distributeur/dt_ui.dart';
import 'distributeur/router.dart';

/// Lancer seul le côté distributeur pour le tester :
///   flutter run -t lib/main_distributeur.dart
final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final _router = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/distributeur/demandes',
  routes: distribRoutes(_rootKey),
);

void main() => runApp(const DistribDemoApp());

class DistribDemoApp extends StatelessWidget {
  const DistribDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'DistriTour · Distributeur',
        theme: dtTheme(),
        routerConfig: _router,
      ),
    );
  }
}
