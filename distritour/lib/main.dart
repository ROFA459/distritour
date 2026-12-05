import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'core/config/app_config.dart';
import 'core/routing/client_router.dart';
import 'core/routing/merchant_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_text_styles.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DistriTourLauncherApp());
}

/// Application principale permettant de choisir entre l'application CLIENT et COMMERÇANT
class DistriTourLauncherApp extends StatefulWidget {
  const DistriTourLauncherApp({super.key});

  @override
  State<DistriTourLauncherApp> createState() => _DistriTourLauncherAppState();
}

class _DistriTourLauncherAppState extends State<DistriTourLauncherApp> {
  // Mode d'application sélectionné (null = Écran de choix au démarrage)
  AppType? _selectedAppType;

  void _selectApp(AppType appType) {
    setState(() {
      _selectedAppType = appType;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        if (_selectedAppType == null) {
          return MaterialApp(
            title: 'DistriTour - Choisir l\'application',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.getThemeFor(AppType.client),
            home: AppSelectionScreen(onSelectApp: _selectApp),
          );
        }

        final isClient = _selectedAppType == AppType.client;
        return MaterialApp.router(
          title: isClient ? 'DistriTour Client' : 'DistriTour Commerçant',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.getThemeFor(_selectedAppType!),
          routerConfig: isClient ? clientRouter : merchantRouter,
        );
      },
    );
  }
}

/// Écran de sélection de l'application (Client vs Commerçant)
class AppSelectionScreen extends StatelessWidget {
  final ValueChanged<AppType> onSelectApp;

  const AppSelectionScreen({super.key, required this.onSelectApp});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.local_shipping_rounded, size: 72.sp, color: AppColors.clientPrimary),
              SizedBox(height: 16.h),
              Text(
                'DistriTour',
                style: AppTextStyles.displayLarge,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8.h),
              Text(
                'Choisissez l\'application à lancer pour développer l\'interface',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 40.h),

              // Carte 1 : Application CLIENT
              InkWell(
                onTap: () => onSelectApp(AppType.client),
                borderRadius: BorderRadius.circular(16.r),
                child: Container(
                  padding: EdgeInsets.all(20.r),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: AppColors.clientPrimary, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.clientPrimary.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28.r,
                        backgroundColor: AppColors.clientPrimary.withValues(alpha: 0.15),
                        child: Icon(Icons.shopping_bag_outlined, color: AppColors.clientPrimary, size: 30.sp),
                      ),
                      SizedBox(width: 16.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Application CLIENT 🛒', style: AppTextStyles.titleLarge.copyWith(color: AppColors.clientPrimary)),
                            SizedBox(height: 4.h),
                            Text('Suivi de colis, commandes & livraison', style: AppTextStyles.bodySmall),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios, size: 20.sp, color: AppColors.clientPrimary),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20.h),

              // Carte 2 : Application COMMERÇANT
              InkWell(
                onTap: () => onSelectApp(AppType.merchant),
                borderRadius: BorderRadius.circular(16.r),
                child: Container(
                  padding: EdgeInsets.all(20.r),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: AppColors.merchantPrimary, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.merchantPrimary.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28.r,
                        backgroundColor: AppColors.merchantPrimary.withValues(alpha: 0.15),
                        child: Icon(Icons.storefront, color: AppColors.merchantPrimary, size: 30.sp),
                      ),
                      SizedBox(width: 16.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Application COMMERÇANT 🏪', style: AppTextStyles.titleLarge.copyWith(color: AppColors.merchantPrimary)),
                            SizedBox(height: 4.h),
                            Text('Gestion des expéditions & ramassages', style: AppTextStyles.bodySmall),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios, size: 20.sp, color: AppColors.merchantPrimary),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
