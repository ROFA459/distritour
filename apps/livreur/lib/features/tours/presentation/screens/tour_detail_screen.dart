import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_app_bar.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';

/// Écran de détail d'une tournée (Tour Detail UI) - Développé par le Développeur 3
class TourDetailScreen extends StatelessWidget {
  final String tourId;

  const TourDetailScreen({super.key, required this.tourId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppAppBar(title: 'Détail Tournée #TR-$tourId'),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Informations de la tournée', style: AppTextStyles.titleMedium),
                    SizedBox(height: 12.h),
                    _buildInfoRow('ID Tournée', '#TR-$tourId'),
                    _buildInfoRow('Chauffeur', 'Lamine'),
                    _buildInfoRow('Statut', 'En cours de distribution'),
                    _buildInfoRow('Nombre de colis', '14 colis'),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              Text('Points de livraison', style: AppTextStyles.titleMedium),
              SizedBox(height: 12.h),
              Expanded(
                child: ListView.separated(
                  itemCount: 4,
                  separatorBuilder: (context, index) => SizedBox(height: 8.h),
                  itemBuilder: (context, index) {
                    return AppCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 16.r,
                          backgroundColor: AppColors.primary,
                          child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text('Point Client #${index + 1}', style: AppTextStyles.titleSmall),
                        subtitle: Text('123 Rue de la Distribution, Alger', style: AppTextStyles.bodySmall),
                        trailing: const Icon(Icons.location_on, color: AppColors.primary),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 12.h),
              AppButton(
                text: 'Démarrer la navigation',
                icon: Icons.navigation,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodySmall),
          Text(value, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
