import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';

class DistriTourApp extends StatelessWidget {
  const DistriTourApp({
    super.key,
    required this.title,
    required this.appType,
    required this.routerConfig,
  });

  final String title;
  final AppType appType;
  final GoRouter routerConfig;

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp.router(
        title: title,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.getThemeFor(appType),
        routerConfig: routerConfig,
        supportedLocales: const [Locale('fr'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
