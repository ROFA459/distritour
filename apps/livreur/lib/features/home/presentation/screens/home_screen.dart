import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';

/// Écran d'accueil (Home / Dashboard UI) - Développé par le Développeur 2
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header utilisateur
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bonjour, Lamine 👋', style: AppTextStyles.titleLarge),
                  SizedBox(height: 4.h),
                  Text('Voici le résumé de vos tournées', style: AppTextStyles.bodySmall),
                ],
              ),
              CircleAvatar(
                radius: 20.r,
                backgroundColor: AppColors.primaryLight.withValues(alpha: 0.2),
                child: Icon(Icons.person, color: AppColors.primary, size: 24.sp),
              ),
            ],
          ),
          SizedBox(height: 20.h),

          // Stat cartes de résumé
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  title: 'Tournées',
                  value: '12',
                  icon: Icons.alt_route,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildStatCard(
                  title: 'Livrées',
                  value: '8',
                  icon: Icons.check_circle_outline,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          SizedBox(height: 24.h),

          // Section Prochaines Tournées
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tournées en cours', style: AppTextStyles.titleMedium),
              TextButton(
                onPressed: () => context.go(AppRoutes.tours),
                child: Text('Voir tout', style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary)),
              ),
            ],
          ),
          SizedBox(height: 8.h),

          AppCard(
            onTap: () => context.push('${AppRoutes.tours}/detail', extra: '101'),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(Icons.local_shipping, color: AppColors.primary, size: 24.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tournée #TR-101', style: AppTextStyles.titleSmall),
                      SizedBox(height: 4.h),
                      Text('Zone Centre - 5 points de livraison', style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios, size: 16.sp, color: AppColors.textMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28.sp),
          SizedBox(height: 12.h),
          Text(value, style: AppTextStyles.displayMedium.copyWith(color: color)),
          SizedBox(height: 4.h),
          Text(title, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}
