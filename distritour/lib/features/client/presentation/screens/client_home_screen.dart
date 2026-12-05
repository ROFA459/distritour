import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_search_bar.dart';

/// Écran d'accueil de l'application CLIENT - Développé spécifiquement pour l'acheteur/destinataire
class ClientHomeScreen extends StatelessWidget {
  const ClientHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête Client
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.clientPrimary, AppColors.clientPrimaryDark],
              ),
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bienvenue Client 🛒', style: AppTextStyles.titleLarge.copyWith(color: Colors.white)),
                      SizedBox(height: 4.h),
                      Text('Suivez vos livraisons et réceptions de colis en direct', style: AppTextStyles.bodySmall.copyWith(color: Colors.white70)),
                    ],
                  ),
                ),
                CircleAvatar(
                  radius: 22.r,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.person, color: Colors.white, size: 24.sp),
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),

          // Barre de recherche de colis
          Text('Suivre un colis', style: AppTextStyles.titleMedium),
          SizedBox(height: 8.h),
          const AppSearchBar(hint: 'Entrez votre code de suivi (ex: TR-9842)...'),
          SizedBox(height: 20.h),

          // Statut du dernier colis en cours
          Text('Livraison en cours', style: AppTextStyles.titleMedium),
          SizedBox(height: 12.h),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Colis #CL-9842', style: AppTextStyles.titleSmall),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        'En cours de livraison',
                        style: AppTextStyles.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                const Divider(),
                SizedBox(height: 12.h),

                // Ligne de temps du statut (Timeline Client)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStep(Icons.check_circle, 'Commande', true),
                    _buildStepLine(true),
                    _buildStep(Icons.local_shipping, 'Expédié', true),
                    _buildStepLine(true),
                    _buildStep(Icons.directions_bike, 'En livreur', true),
                    _buildStepLine(false),
                    _buildStep(Icons.home, 'Livré', false),
                  ],
                ),
                SizedBox(height: 16.h),

                Row(
                  children: [
                    Icon(Icons.person_pin, color: AppColors.clientPrimary, size: 20.sp),
                    SizedBox(width: 8.w),
                    Text('Livreur: Ahmed (0555-12-34-56)', style: AppTextStyles.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 24.h),

          // Raccourcis rapides Client
          Text('Services Client', style: AppTextStyles.titleMedium),
          SizedBox(height: 12.h),

          Row(
            children: [
              Expanded(
                child: _buildServiceCard(
                  icon: Icons.history,
                  title: 'Historique',
                  subtitle: 'Mes 12 livraisons',
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildServiceCard(
                  icon: Icons.location_on_outlined,
                  title: 'Mes Adresses',
                  subtitle: 'Domicile, Bureau',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep(IconData icon, String label, bool isDone) {
    return Column(
      children: [
        Icon(icon, size: 22.sp, color: isDone ? AppColors.clientPrimary : AppColors.textMuted),
        SizedBox(height: 4.h),
        Text(label, style: AppTextStyles.caption.copyWith(color: isDone ? AppColors.textPrimary : AppColors.textMuted)),
      ],
    );
  }

  Widget _buildStepLine(bool isDone) {
    return Expanded(
      child: Container(
        height: 2.h,
        color: isDone ? AppColors.clientPrimary : AppColors.border,
      ),
    );
  }

  Widget _buildServiceCard({required IconData icon, required String title, required String subtitle}) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.clientPrimary, size: 28.sp),
          SizedBox(height: 8.h),
          Text(title, style: AppTextStyles.titleSmall),
          SizedBox(height: 2.h),
          Text(subtitle, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}
