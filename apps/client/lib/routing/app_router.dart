import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/features/auth/presentation/screens/login_screen.dart';
import 'package:distritour_shared/features/auth/presentation/screens/register_screen.dart';
import 'package:distritour_shared/features/auth/presentation/screens/welcome_screen.dart';
import 'package:distritour_shared/features/settings/presentation/screens/settings_screen.dart';
import 'package:distritour_shared/main_layout.dart';
import 'package:distritour_shared/models/app_user.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/merchant/presentation/screens/merchant_home_screen.dart';
import '../features/merchant/presentation/screens/merchant_shipments_screen.dart';
import '../features/merchant/presentation/screens/merchant_store_profile_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.welcome,
  routes: [
    GoRoute(
      path: AppRoutes.welcome,
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(expectedRole: UserRole.merchant),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => const RegisterScreen(appRole: UserRole.merchant),
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        return MainLayout(appType: AppType.merchant, child: child);
      },
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const MerchantHomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.tours,
          builder: (context, state) => const MerchantShipmentsScreen(),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, state) => const MerchantStoreProfileScreen(),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),
  ],
);
