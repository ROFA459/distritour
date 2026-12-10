import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../models/distributor_models.dart';

class DarkCard extends StatelessWidget {
  const DarkCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        color: AppColors.nightBrown,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: DefaultTextStyle(
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
        child: child,
      ),
    );
  }
}

class SegmentedChips<T> extends StatelessWidget {
  const SegmentedChips({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onSelected,
  }) : assert(values.length == labels.length);

  final List<T> values;
  final List<String> labels;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: List.generate(values.length, (index) {
        final value = values[index];
        final isSelected = value == selected;
        return ChoiceChip(
          label: Text(labels[index]),
          selected: isSelected,
          onSelected: (_) => onSelected(value),
          selectedColor: AppColors.nightBrown,
          backgroundColor: AppColors.white,
          side: BorderSide(
            color: isSelected ? AppColors.nightBrown : AppColors.border,
          ),
          labelStyle: AppTextStyles.caption.copyWith(
            color: isSelected ? AppColors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.r),
          ),
        );
      }),
    );
  }
}

class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.title,
    this.message,
    this.color = AppColors.softPeach,
    this.icon = Icons.info_outline,
  });

  final String title;
  final String? message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final foreground = color == AppColors.mint
        ? AppColors.deliveryGreen
        : color == AppColors.redLight
        ? AppColors.red
        : AppColors.textPrimary;
    return AppCard(
      backgroundColor: color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20.r, color: foreground),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (message != null) ...[
                  SizedBox(height: 3.h),
                  Text(
                    message!,
                    style: AppTextStyles.caption.copyWith(color: foreground),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.onTap,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      onTap: onTap,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.orange, size: 22.r),
            SizedBox(width: 12.w),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodySmall),
                if (subtitle != null) ...[
                  SizedBox(height: 3.h),
                  Text(subtitle!, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          trailing ??
              Icon(Icons.chevron_right, color: AppColors.textMuted, size: 22.r),
        ],
      ),
    );
  }
}

class StockTile extends StatelessWidget {
  const StockTile({super.key, required this.product});

  final ProduitStock product;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (product.status) {
      StockStatus.available => (AppColors.mint, AppColors.deliveryGreen),
      StockStatus.low => (AppColors.softPeach, AppColors.orange),
      StockStatus.outOfStock => (AppColors.redLight, AppColors.red),
    };

    return Container(
      constraints: BoxConstraints(minWidth: 62.w, minHeight: 58.h),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${product.quantity}',
            style: AppTextStyles.titleSmall.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            product.unit,
            style: AppTextStyles.caption.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

class DistributorStatusBadge extends StatelessWidget {
  const DistributorStatusBadge({
    super.key,
    required this.label,
    this.isNew = false,
    this.isUrgent = false,
  });

  final String label;
  final bool isNew;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    return StatusBadge(
      label: label,
      type: isUrgent || isNew
          ? StatusBadgeType.distributorPeach
          : StatusBadgeType.distributorPending,
    );
  }
}
