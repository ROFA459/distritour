import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'core/config/app_config.dart';
import 'core/routing/app_routes.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_text_styles.dart';

/// Disposition principale partagée entre les applications livreur et commerçant.
class MainLayout extends StatelessWidget {
  final Widget child;
  final AppType appType;

  const MainLayout({
    super.key,
    required this.child,
    this.appType = AppType.driver,
  });

  int _getSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith(AppRoutes.home)) return 0;
    if (location.startsWith(AppRoutes.tours)) return 1;
    if (appType == AppType.merchant && location.startsWith(AppRoutes.stock)) {
      return 2;
    }
    if (appType == AppType.driver && location.startsWith(AppRoutes.settings)) {
      return 2;
    }
    if (appType == AppType.merchant && location.startsWith(AppRoutes.compte)) {
      return 3;
    }
    if (appType == AppType.driver && location.startsWith(AppRoutes.profile)) {
      return 3;
    }
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go(AppRoutes.home);
        break;
      case 1:
        context.go(AppRoutes.tours);
        break;
      case 2:
        context.go(
          appType == AppType.merchant ? AppRoutes.stock : AppRoutes.settings,
        );
        break;
      case 3:
        context.go(
          appType == AppType.merchant ? AppRoutes.compte : AppRoutes.profile,
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _getSelectedIndex(context);
    final isDriver = appType == AppType.driver;

    final labels = isDriver
        ? const <String>['Accueil', 'Tournées', 'Stats', 'Profil']
        : const <String>['Accueil', 'Demandes', 'Stock', 'Profil'];

    final svgIcons = isDriver
        ? const <String>[
            'assets/images/icon (4).svg',
            'assets/images/icon (2).svg',
            'assets/images/icon (3).svg',
            'assets/images/icon (7).svg',
          ]
        : const <String>[
            'assets/images/icon (4).svg',
            'assets/images/icon (5).svg',
            'assets/images/icon (6).svg',
            'assets/images/icon (7).svg',
          ];

    const indicatorColor = AppColors.orange;
    const selectedColor = AppColors.nightBrown;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(40.h),
        child: Container(
          color: isDriver
              ? AppColors.clientPrimaryDark
              : AppColors.merchantPrimaryDark,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 400;
                return Row(
                  children: [
                    Expanded(
                      child: Text(
                        compact
                            ? (isDriver ? 'LIVREUR' : 'COMMERÇANT')
                            : (isDriver
                                  ? '🚚 APPLICATION LIVREUR'
                                  : '🏪 APPLICATION COMMERÇANT'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                      child: Text(
                        isDriver ? 'Mode Bleu' : 'Mode Indigo',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontSize: 10.sp,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      body: SafeArea(top: false, child: child),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / labels.length;

              return SizedBox(
                height: 68.h,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      left: selectedIndex * itemWidth,
                      top: 0,
                      width: itemWidth,
                      height: 2.h,
                      child: Container(
                        decoration: BoxDecoration(
                          color: indicatorColor,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(2.r),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: indicatorColor.withValues(alpha: 0.28),
                              blurRadius: 5.r,
                              spreadRadius: 0,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(labels.length, (index) {
                        final selected = selectedIndex == index;

                        return Expanded(
                          child: Semantics(
                            button: true,
                            selected: selected,
                            child: InkWell(
                              onTap: () => _onItemTapped(index, context),
                              splashColor: AppColors.orange.withValues(
                                alpha: 0.10,
                              ),
                              highlightColor: Colors.transparent,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                                padding: EdgeInsets.only(top: 8.h),
                                alignment: Alignment.center,
                                // icon and label scale with `.r`, the bar height
                                // with `.h`: shrink to fit instead of overflowing
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      AnimatedScale(
                                        scale: selected ? 1.12 : 1,
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        curve: Curves.easeOutBack,
                                        child: SvgPicture.asset(
                                          svgIcons[index],
                                          package: 'distritour_shared',
                                          width: 22.r,
                                          height: 22.r,
                                          colorFilter: ColorFilter.mode(
                                            selected
                                                ? selectedColor
                                                : AppColors.textSecondary,
                                            BlendMode.srcIn,
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: 4.h),
                                      AnimatedDefaultTextStyle(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 10.sp,
                                          color: selected
                                              ? selectedColor
                                              : AppColors.textSecondary,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                        child: Text(labels[index]),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
