import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.type = StatusBadgeType.neutral,
  });

  final String label;
  final StatusBadgeType type;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (type) {
      StatusBadgeType.success => (AppColors.mint, AppColors.deliveryGreen),
      StatusBadgeType.warning => (AppColors.yellow, AppColors.textPrimary),
      StatusBadgeType.danger => (AppColors.redLight, AppColors.red),
      StatusBadgeType.peach => (AppColors.softPeach, AppColors.textPrimary),
      StatusBadgeType.distributorPeach => (
        AppColors.softPeach,
        AppColors.orange,
      ),
      StatusBadgeType.distributorPending => (
        AppColors.divider,
        AppColors.textPrimary,
      ),
      StatusBadgeType.neutral => (AppColors.divider, AppColors.textSecondary),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

enum StatusBadgeType {
  neutral,
  peach,
  warning,
  success,
  danger,
  distributorPeach,
  distributorPending,
}
