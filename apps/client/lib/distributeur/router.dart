import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'compte_screens.dart';
import 'demandes_screens.dart';
import 'dt_ui.dart';
import 'stats_screens.dart';
import 'stock_screens.dart';
import 'tournee_screens.dart';

/// Coque avec la barre de navigation à 4 onglets
class DistribShell extends StatelessWidget {
  const DistribShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: DtNavBar(
        index: shell.currentIndex,
        onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}

/// Toutes les routes du côté distributeur.
/// [rootKey] doit être le navigatorKey du GoRouter principal.
///
/// Dans votre router existant :
///   GoRouter(navigatorKey: rootKey, routes: [ ...vosRoutes, ...distribRoutes(rootKey) ])
List<RouteBase> distribRoutes(GlobalKey<NavigatorState> rootKey) => [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => DistribShell(shell: shell),
        branches: [
          // 0 · Demandes
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/distributeur/demandes',
              builder: (c, s) => const DemandesScreen(),
              routes: [
                GoRoute(path: 'ouvertes', builder: (c, s) => const OuvertesScreen()),
              ],
            ),
          ]),
          // 1 · Tournée
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/distributeur/tournee',
              builder: (c, s) => const TourneeScreen(),
              routes: [
                GoRoute(path: 'carte', builder: (c, s) => const CarteScreen()),
                GoRoute(path: 'contacts', builder: (c, s) => const ContactsScreen()),
              ],
            ),
          ]),
          // 2 · Stock
          StatefulShellBranch(routes: [
            GoRoute(path: '/distributeur/stock', builder: (c, s) => const StockScreen()),
          ]),
          // 3 · Stats (+ compte)
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/distributeur/stats',
              builder: (c, s) => const StatsScreen(),
              routes: [
                GoRoute(path: 'detail', builder: (c, s) => const StatsDetailScreen()),
              ],
            ),
            GoRoute(
              path: '/distributeur/compte',
              builder: (c, s) => const CompteScreen(),
              routes: [
                GoRoute(path: 'profil', builder: (c, s) => const ProfilScreen()),
              ],
            ),
          ]),
        ],
      ),

      // ─── Écrans plein écran (sans barre de navigation) ───
      GoRoute(
        path: '/distributeur/demande/:id',
        parentNavigatorKey: rootKey,
        builder: (c, s) => DemandeDetailScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/distributeur/demande/:id/accepter',
        parentNavigatorKey: rootKey,
        builder: (c, s) => AccepterCapaciteScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/distributeur/rayon',
        parentNavigatorKey: rootKey,
        builder: (c, s) => const RayonScreen(),
      ),
      GoRoute(
        path: '/distributeur/arret/:id/confirmer',
        parentNavigatorKey: rootKey,
        builder: (c, s) => ConfirmerScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/distributeur/arret/:id/validee',
        parentNavigatorKey: rootKey,
        builder: (c, s) => ValideeScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/distributeur/arret/:id/contact',
        parentNavigatorKey: rootKey,
        builder: (c, s) => ContactScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/distributeur/stock/ajouter',
        parentNavigatorKey: rootKey,
        builder: (c, s) => AjouterStockScreen(editId: s.uri.queryParameters['id']),
      ),
    ];
