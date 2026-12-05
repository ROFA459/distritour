import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'core/config/app_config.dart';
import 'core/routing/client_router.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DistriTourClientApp());
}

/// Point d'entrée principal de l'application CLIENT
class DistriTourClientApp extends StatelessWidget {
  const DistriTourClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'DistriTour Client',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.getThemeFor(AppType.client),
          routerConfig: clientRouter,
        );
      },
    );
  }
}
