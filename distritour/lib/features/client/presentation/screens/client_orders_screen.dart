import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';

/// Liste des commandes et colis pour l'application Client
class ClientOrdersScreen extends StatelessWidget {
  const ClientOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mes Colis & Livraisons', style: AppTextStyles.displayMedium),
          SizedBox(height: 16.h),
          Expanded(
            child: ListView.separated(
              itemCount: 4,
              separatorBuilder: (context, index) => SizedBox(height: 12.h),
              itemBuilder: (context, index) {
                return AppCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.clientPrimary.withValues(alpha: 0.15),
                      child: Icon(Icons.inventory_2_outlined, color: AppColors.clientPrimary, size: 20.sp),
                    ),
                    title: Text('Commande #CMD-${200 + index}', style: AppTextStyles.titleSmall),
                    subtitle: Text('Boutique partenaire DistriTour', style: AppTextStyles.bodySmall),
                    trailing: Text(
                      index.isEven ? 'Livré' : 'En cours',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: index.isEven ? AppColors.success : AppColors.warning,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
