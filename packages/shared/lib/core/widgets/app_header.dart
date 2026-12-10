import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../routing/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    this.variant = AppHeaderVariant.menu,
    this.title,
    this.onBack,
    this.onMenu,
    this.onNotifications,
    this.onPhone,
    this.isDistributor = false,
    this.showPhoneAction = false,
    this.showBackAction = true,
  });

  final AppHeaderVariant variant;
  final String? title;
  final VoidCallback? onBack;
  final VoidCallback? onMenu;
  final VoidCallback? onNotifications;
  final VoidCallback? onPhone;
  final bool isDistributor;
  final bool showPhoneAction;
  final bool showBackAction;

  @override
  Widget build(BuildContext context) {
    final isA = variant == AppHeaderVariant.menu;
    final isB = variant == AppHeaderVariant.title;

    return Row(
      children: [
        SvgPicture.asset(
          'assets/images/logo-orange.svg',
          package: 'distritour_shared',
          width: 34.r,
          height: 34.r,
        ),
        if (isDistributor) ...[
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('DistriTour', style: AppTextStyles.titleSmall),
                Text(
                  'DISTRIBUTEUR',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 9.sp,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ] else if (isB && title != null) ...[
          SizedBox(width: 8.w),
          Expanded(child: Text(title!, style: AppTextStyles.titleMedium)),
        ] else
          const Spacer(),
        if (isDistributor) ...[
          if (isA)
            _roundButton(
              context,
              Icons.menu,
              onMenu ?? () => context.go(AppRoutes.distributorAccount),
            ),
          if (showPhoneAction)
            _roundButton(
              context,
              Icons.phone_outlined,
              onPhone ?? () => context.push(AppRoutes.distributorTourContacts),
            ),
          if (variant == AppHeaderVariant.notifications)
            _roundButton(
              context,
              Icons.notifications_none,
              onNotifications ??
                  () => context.push(AppRoutes.distributorNotifications),
            ),
          if (!isA &&
              variant != AppHeaderVariant.notifications &&
              showBackAction)
            _roundButton(
              context,
              Icons.arrow_back_ios_new,
              onBack ??
                  () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(AppRoutes.distributorRequests);
                    }
                  },
            ),
        ] else if (isA || variant == AppHeaderVariant.notifications) ...[
          if (isA)
            _roundButton(
              context,
              Icons.menu,
              onMenu ?? () => context.go(AppRoutes.compte),
            ),
          if (variant == AppHeaderVariant.notifications || isA)
            _roundButton(
              context,
              Icons.notifications_none,
              onNotifications ?? () => context.push(AppRoutes.notifications),
            ),
        ] else
          _roundButton(
            context,
            Icons.arrow_back_ios_new,
            onBack ??
                () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.accueil);
                  }
                },
          ),
      ],
    );
  }

  Widget _roundButton(BuildContext context, IconData icon, VoidCallback onTap) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: 8.w),
      child: Material(
        color: AppColors.white,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42.r,
            height: 42.r,
            child: Icon(icon, size: 21.r, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

enum AppHeaderVariant { menu, title, notifications, back }
