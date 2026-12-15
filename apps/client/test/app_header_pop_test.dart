import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('menu and notification headers provide working back buttons', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/merchant',
      routes: [
        GoRoute(
          path: '/merchant',
          builder: (_, _) =>
              const Scaffold(body: AppHeader(variant: AppHeaderVariant.menu)),
        ),
        GoRoute(
          path: '/distributor',
          builder: (_, _) =>
              const Scaffold(body: AppHeader(isDistributor: true)),
        ),
        GoRoute(
          path: '/notifications',
          builder: (_, _) => const Scaffold(
            body: AppHeader(
              isDistributor: true,
              variant: AppHeaderVariant.notifications,
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);

    router.push('/distributor');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/merchant');

    router.push('/notifications');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/merchant');
  });
}
