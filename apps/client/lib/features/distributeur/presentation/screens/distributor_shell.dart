import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import '../widgets/distributor_nav_bar.dart';

class DistributorShell extends StatelessWidget {
  const DistributorShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final showNavigation =
        ![
          AppRoutes.distributorRadius,
          AppRoutes.distributorAddStock,
        ].contains(path) &&
        !path.endsWith('/accepter') &&
        !path.endsWith('/liberer') &&
        !path.endsWith('/confirmer') &&
        !path.endsWith('/validee') &&
        !path.endsWith('/contact') &&
        !RegExp(r'^/distributeur/demandes/[^/]+$').hasMatch(path);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: showNavigation
          ? DistributorNavBar(
              currentIndex: navigationShell.currentIndex,
              onTap: _onTap,
            )
          : null,
    );
  }
}
