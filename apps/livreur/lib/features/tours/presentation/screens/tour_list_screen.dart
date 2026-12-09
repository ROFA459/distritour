import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/app_search_bar.dart';

/// Écran de liste des tournées (Tour List UI) - Développé par le Développeur 3
class TourListScreen extends StatelessWidget {
  const TourListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mes Tournées', style: AppTextStyles.displayMedium),
          SizedBox(height: 16.h),
          const AppSearchBar(hint: 'Rechercher une tournée...'),
          SizedBox(height: 16.h),
          Expanded(
            child: ListView.separated(
              itemCount: 5,
              separatorBuilder: (context, index) => SizedBox(height: 12.h),
              itemBuilder: (context, index) {
                final tourId = '10${index + 1}';
                return AppCard(
                  onTap: () => context.push('${AppRoutes.tours}/detail', extra: tourId),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primaryLight.withValues(alpha: 0.15),
                        child: Text('${index + 1}', style: AppTextStyles.titleSmall.copyWith(color: AppColors.primary)),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tournée #TR-$tourId', style: AppTextStyles.titleSmall),
                            SizedBox(height: 4.h),
                            Text('Zone Nord - 8 Arrêts', style: AppTextStyles.bodySmall),
                          ],
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: index.isEven ? AppColors.warning.withValues(alpha: 0.15) : AppColors.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          index.isEven ? 'En cours' : 'Terminée',
                          style: AppTextStyles.caption.copyWith(
                            color: index.isEven ? AppColors.warning : AppColors.success,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
