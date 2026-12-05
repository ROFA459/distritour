import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'core/config/app_config.dart';
import 'core/routing/merchant_router.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DistriTourMerchantApp());
}

/// Point d'entrée principal de l'application COMMERÇANT
class DistriTourMerchantApp extends StatelessWidget {
  const DistriTourMerchantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'DistriTour Commerçant',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.getThemeFor(AppType.merchant),
          routerConfig: merchantRouter,
        );
      },
    );
  }
}
