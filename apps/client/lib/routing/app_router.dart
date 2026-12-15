import 'package:distritour_shared/core/config/app_config.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/services/api.dart';
import 'package:distritour_shared/features/auth/presentation/screens/login_screen.dart';
import 'package:distritour_shared/features/auth/presentation/screens/register_screen.dart';
import 'package:distritour_shared/features/auth/presentation/screens/welcome_screen.dart';
import 'package:distritour_shared/main_layout.dart';
import 'package:distritour_shared/models/app_user.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/distributor_models.dart';
import '../features/distributeur/presentation/screens/distributor_account_screens.dart';
import '../features/distributeur/presentation/screens/distributor_requests_screen.dart';
import '../features/distributeur/presentation/screens/distributor_shell.dart';
import '../features/distributeur/presentation/screens/distributor_stock_stats_screens.dart';
import '../features/distributeur/presentation/screens/distributor_tour_screens.dart';
import '../features/merchant/presentation/screens/merchant_full_screens.dart';
import '../features/merchant/presentation/screens/merchant_secondary_screens.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.welcome,
  refreshListenable: Api.sessionChanges,
  redirect: (_, state) {
    final path = state.matchedLocation;
    final isPublic =
        path == AppRoutes.welcome ||
        path == AppRoutes.login ||
        path == AppRoutes.register;
    if (!Api.connecte) {
      return isPublic ? null : AppRoutes.welcome;
    }

    final isDistributorPath = path.startsWith('/distributeur/');
    if (isPublic) {
      return Api.role == 'livreur'
          ? AppRoutes.distributorRequests
          : AppRoutes.home;
    }
    if (Api.role == 'livreur' && !isDistributorPath) {
      return AppRoutes.distributorRequests;
    }
    if (Api.role == 'client' && isDistributorPath) {
      return AppRoutes.home;
    }
    return null;
  },
  routes: [
    GoRoute(path: AppRoutes.welcome, builder: (_, _) => const WelcomeScreen()),
    GoRoute(
      path: AppRoutes.login,
      builder: (_, _) => const LoginScreen(
        expectedRole: UserRole.merchant,
        showRoleSelector: true,
      ),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (_, state) => RegisterScreen(
        appRole: state.extra is UserRole
            ? state.extra! as UserRole
            : UserRole.merchant,
      ),
    ),

    StatefulShellRoute.indexedStack(
      builder: (_, _, navigationShell) =>
          MainLayout(appType: AppType.merchant, child: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.accueil,
              builder: (_, _) => const MerchantOrangeHomeScreen(),
            ),
            GoRoute(
              path: AppRoutes.statistiques,
              builder: (_, _) => const MerchantStatisticsScreen(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.demandes,
              builder: (_, _) => const MerchantDemandesScreen(),
            ),
            GoRoute(
              path: AppRoutes.nouvelleDemande,
              builder: (_, _) => const MerchantNewDemandeScreen(),
            ),
            GoRoute(
              path: AppRoutes.ajouterProduit,
              builder: (_, _) => const MerchantAddProductScreen(),
            ),
            GoRoute(
              path: AppRoutes.demandeEnvoyee,
              builder: (_, _) => const MerchantDemandeSentScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.stock,
              builder: (_, _) => const MerchantStockScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.compte,
              builder: (_, _) => const MerchantAccountMenuScreen(),
            ),
            GoRoute(
              path: AppRoutes.compteParametres,
              builder: (_, _) => const MerchantSettingsScreen(),
            ),
            GoRoute(
              path: AppRoutes.compteProfil,
              builder: (_, _) => const MerchantProfileScreen(),
            ),
            GoRoute(
              path: AppRoutes.compteAide,
              builder: (_, _) => const MerchantHelpScreen(),
            ),
            GoRoute(
              path: AppRoutes.compteFavoris,
              builder: (_, _) => const MerchantFavoritesScreen(),
            ),
            GoRoute(
              path: AppRoutes.compteEvaluer,
              builder: (_, state) =>
                  MerchantEvaluationScreen(requestId: state.extra?.toString()),
            ),
            GoRoute(
              path: AppRoutes.compteHistorique,
              builder: (_, _) => const MerchantHistoryScreen(),
            ),
            GoRoute(
              path: AppRoutes.compteSupprimer,
              builder: (_, _) => const MerchantDeleteAccountScreen(),
            ),
          ],
        ),
      ],
    ),

    StatefulShellRoute.indexedStack(
      builder: (_, _, navigationShell) =>
          DistributorShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.distributorRequests,
              builder: (_, _) => const DistributorRequestsScreen(),
              routes: [
                GoRoute(
                  path: 'ouvertes',
                  builder: (_, _) => const DistributorOpenRequestsScreen(),
                ),
                GoRoute(
                  path: 'rayon',
                  builder: (_, _) => const DistributorRadiusScreen(),
                ),
                GoRoute(
                  path: ':id',
                  builder: (_, state) => DistributorRequestDetailScreen(
                    id: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.distributorTour,
              builder: (_, _) => const DistributorTourScreen(),
              routes: [
                GoRoute(
                  path: 'carte',
                  builder: (_, _) => const DistributorRouteMapScreen(),
                ),
                GoRoute(
                  path: 'contacts',
                  builder: (_, _) => const DistributorTourContactsScreen(),
                ),
                GoRoute(
                  path: 'arret/:id/confirmer',
                  builder: (_, state) => DistributorConfirmDeliveryScreen(
                    id: state.pathParameters['id']!,
                  ),
                ),
                GoRoute(
                  path: 'arret/:id/validee',
                  builder: (_, state) => DistributorDeliveryValidatedScreen(
                    id: state.pathParameters['id']!,
                  ),
                ),
                GoRoute(
                  path: 'arret/:id/contact',
                  builder: (_, state) => DistributorContactMerchantScreen(
                    id: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.distributorStock,
              builder: (_, _) => const DistributorStockScreen(),
              routes: [
                GoRoute(
                  path: 'ajouter',
                  builder: (_, state) => DistributorAddStockScreen(
                    product: state.extra is ProduitStock
                        ? state.extra! as ProduitStock
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.distributorStats,
              builder: (_, _) => const DistributorStatsScreen(),
              routes: [
                GoRoute(
                  path: 'detail',
                  builder: (_, _) => const DistributorStatsDetailScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    GoRoute(
      path: AppRoutes.distributorAccount,
      builder: (_, _) => const DistributorAccountScreen(),
      routes: [
        GoRoute(
          path: 'profil',
          builder: (_, _) => const DistributorProfileScreen(),
        ),
        GoRoute(
          path: 'aide',
          builder: (_, _) => const DistributorSupportScreen(),
        ),
        GoRoute(
          path: 'parametres',
          builder: (_, _) => const DistributorSettingsScreen(),
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.distributorNotifications,
      builder: (_, _) => const DistributorNotificationsScreen(),
    ),
    GoRoute(
      path: AppRoutes.notifications,
      builder: (_, _) => const MerchantNotificationsScreen(),
    ),
    GoRoute(
      path: '/demandes/:id/suivi',
      builder: (_, state) =>
          MerchantDeliveryDetailScreen(id: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/demandes/:id/distributeur',
      builder: (_, state) =>
          MerchantDistributorScreen(id: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/demandes/:id/modifier',
      builder: (_, state) =>
          MerchantModifyRequestScreen(id: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/demandes/:id/annuler',
      builder: (_, state) =>
          MerchantCancelRequestScreen(id: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/demandes/:id',
      builder: (_, state) =>
          MerchantDetailRequestScreen(id: state.pathParameters['id']!),
    ),
  ],
);
