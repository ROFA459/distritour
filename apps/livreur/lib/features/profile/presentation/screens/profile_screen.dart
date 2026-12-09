import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';

/// Écran de profil utilisateur (Profile UI) - Développé par le Développeur 4
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        children: [
          SizedBox(height: 20.h),
          CircleAvatar(
            radius: 44.r,
            backgroundColor: AppColors.primaryLight.withValues(alpha: 0.2),
            child: Icon(Icons.person, size: 48.sp, color: AppColors.primary),
          ),
          SizedBox(height: 12.h),
          Text('Lamine DistriTour', style: AppTextStyles.titleLarge),
          SizedBox(height: 4.h),
          Text('lamine@distritour.com', style: AppTextStyles.bodySmall),
          SizedBox(height: 24.h),

          AppCard(
            child: Column(
              children: [
                _buildProfileItem(Icons.badge_outlined, 'Matricule', 'EMP-2026-09'),
                const Divider(),
                _buildProfileItem(Icons.phone_outlined, 'Téléphone', '+213 555 12 34 56'),
                const Divider(),
                _buildProfileItem(Icons.work_outline, 'Rôle', 'Chauffeur / Livreure'),
              ],
            ),
          ),
          SizedBox(height: 24.h),

          AppButton(
            text: 'Déconnexion',
            type: AppButtonType.outlined,
            icon: Icons.logout,
            onPressed: () {
              context.go(AppRoutes.login);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProfileItem(IconData icon, String title, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20.sp),
          SizedBox(width: 12.w),
          Text(title, style: AppTextStyles.bodyMedium),
          const Spacer(),
          Text(value, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
