import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/services/api.dart';

/// Écran d'accueil de l'application COMMERÇANT - Développé pour le vendeur / boutique
class MerchantHomeScreen extends StatelessWidget {
  const MerchantHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête Commerçant
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.merchantPrimary,
                  AppColors.merchantPrimaryDark,
                ],
              ),
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Espace Commerçant 🏪',
                        style: AppTextStyles.titleLarge.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'Gestion du stock, expéditions et demandes de collecte',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                CircleAvatar(
                  radius: 22.r,
                  backgroundColor: Colors.white24,
                  child: Icon(
                    Icons.storefront,
                    color: Colors.white,
                    size: 24.sp,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),

          // Stat cartes Commerçant
          Row(
            children: [
              Expanded(
                child: _buildMerchantStatCard(
                  title: 'À Ramasser',
                  value: '8 Colis',
                  icon: Icons.outbox_rounded,
                  color: AppColors.warning,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildMerchantStatCard(
                  title: 'Expédiés Ce Mois',
                  value: '142 Colis',
                  icon: Icons.local_shipping_rounded,
                  color: AppColors.merchantPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),

          AppCard(
            backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Collecté COD', style: AppTextStyles.bodySmall),
                    SizedBox(height: 4.h),
                    Text(
                      '450 000 DZD',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.secondary,
                  size: 32.sp,
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),

          // Actions Commerçant
          Text('Actions Rapides', style: AppTextStyles.titleMedium),
          SizedBox(height: 12.h),

          AppButton(
            text: 'Demander un ramassage de tournée au dépôt',
            icon: Icons.add_business,
            onPressed: () {},
          ),
          SizedBox(height: 12.h),

          AppButton(
            text: 'Créer un nouveau colis à expédier',
            type: AppButtonType.secondary,
            icon: Icons.qr_code_scanner,
            onPressed: () {},
          ),
          SizedBox(height: 24.h),

          // Liste des expéditions en attente
          Text('Expéditions du jour', style: AppTextStyles.titleMedium),
          SizedBox(height: 12.h),

          AppCard(
            child: Row(
              children: [
                Icon(
                  Icons.inventory_2,
                  size: 32.sp,
                  color: AppColors.merchantPrimary,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lot Expédition #LOT-882',
                        style: AppTextStyles.titleSmall,
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        '5 colis - Dest: Oran & Constantine',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text(
                    'En attente livreur',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMerchantStatCard({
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
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4.h),
          Text(title, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}
