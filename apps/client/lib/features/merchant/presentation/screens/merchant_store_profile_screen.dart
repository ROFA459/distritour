import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/services/api_client.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';

/// Profil de la boutique du Commerçant
class MerchantStoreProfileScreen extends StatelessWidget {
  const MerchantStoreProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        children: [
          SizedBox(height: 20.h),
          CircleAvatar(
            radius: 44.r,
            backgroundColor: AppColors.merchantPrimary.withValues(alpha: 0.2),
            child: Icon(
              Icons.storefront,
              size: 48.sp,
              color: AppColors.merchantPrimary,
            ),
          ),
          SizedBox(height: 12.h),
          Text('Boutique Tech & Co', style: AppTextStyles.titleLarge),
          SizedBox(height: 4.h),
          Text('Commerçant Partenaire Agrée', style: AppTextStyles.bodySmall),
          SizedBox(height: 24.h),

          AppCard(
            child: Column(
              children: [
                _buildItem(
                  Icons.numbers,
                  'Registre de commerce',
                  'RC-2026-B881',
                ),
                const Divider(),
                _buildItem(
                  Icons.location_on_outlined,
                  'Adresse dépôt',
                  'Zone Industrielle, Alger',
                ),
                const Divider(),
                _buildItem(
                  Icons.phone_outlined,
                  'Contact Responsable',
                  '+213 550 99 88 77',
                ),
              ],
            ),
          ),
          SizedBox(height: 24.h),
          AppButton(
            text: 'Déconnexion',
            type: AppButtonType.outlined,
            icon: Icons.logout,
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Déconnexion'),
                  content: const Text(
                    'Voulez-vous vraiment vous déconnecter ?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Annuler'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Déconnexion'),
                    ),
                  ],
                ),
              );

              if (confirm != true) return;

              await ApiClient.logout();
              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Vous avez été déconnecté avec succès.'),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              context.go(AppRoutes.welcome);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildItem(IconData icon, String title, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          Icon(icon, color: AppColors.merchantPrimary, size: 20.sp),
          SizedBox(width: 12.w),
          Text(title, style: AppTextStyles.bodyMedium),
          const Spacer(),
          Text(
            value,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
