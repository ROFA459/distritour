import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';

/// Gestion des expéditions pour le Commerçant
class MerchantShipmentsScreen extends StatelessWidget {
  const MerchantShipmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Mes Expéditions', style: AppTextStyles.displayMedium),
              IconButton(
                onPressed: () {},
                icon: const Icon(
                  Icons.filter_list,
                  color: AppColors.merchantPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          AppButton(
            text: 'Créer un nouveau colis',
            icon: Icons.add,
            onPressed: () {},
          ),
          SizedBox(height: 16.h),
          Expanded(
            child: ListView.separated(
              itemCount: 5,
              separatorBuilder: (context, index) => SizedBox(height: 12.h),
              itemBuilder: (context, index) {
                return AppCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.merchantPrimary.withValues(
                        alpha: 0.15,
                      ),
                      child: Icon(
                        Icons.local_shipping,
                        color: AppColors.merchantPrimary,
                        size: 20.sp,
                      ),
                    ),
                    title: Text(
                      'Colis Client #${800 + index}',
                      style: AppTextStyles.titleSmall,
                    ),
                    subtitle: Text(
                      'Destination: Oran - 1,200 DZD',
                      style: AppTextStyles.bodySmall,
                    ),
                    trailing: Text(
                      index.isEven ? 'Prêt' : 'Pris en charge',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: index.isEven
                            ? AppColors.info
                            : AppColors.success,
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
