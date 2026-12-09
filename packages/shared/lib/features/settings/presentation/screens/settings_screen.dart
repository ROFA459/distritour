import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';

/// Écran des paramètres (Settings UI) - Développé par le Développeur 5
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Paramètres', style: AppTextStyles.displayMedium),
          SizedBox(height: 20.h),
          AppCard(
            child: Column(
              children: [
                SwitchListTile(
                  value: true,
                  onChanged: (val) {},
                  title: Text('Notifications', style: AppTextStyles.bodyLarge),
                  subtitle: Text('Recevoir les alertes de nouvelles tournées', style: AppTextStyles.bodySmall),
                  activeThumbColor: AppColors.primary,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.language, color: AppColors.primary),
                  title: Text('Langue', style: AppTextStyles.bodyLarge),
                  trailing: Text('Français', style: AppTextStyles.bodySmall),
                  onTap: () {},
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
                  title: Text('Thème Sombre', style: AppTextStyles.bodyLarge),
                  trailing: Switch(value: false, onChanged: (v) {}),
                ),
              ],
            ),
          ),
          SizedBox(height: 24.h),
          Center(
            child: Text(
              'DistriTour v1.0.0',
              style: AppTextStyles.caption,
            ),
          ),
        ],
      ),
    );
  }
}
