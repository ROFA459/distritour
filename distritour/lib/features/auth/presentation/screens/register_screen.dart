import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Écran d'inscription (Register UI) - Développé par le Développeur 1
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppAppBar(title: 'Créer un compte'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppTextField(
                label: 'Nom complet',
                hint: 'Entrez votre nom',
                prefixIcon: Icons.person_outline,
              ),
              SizedBox(height: 16.h),
              const AppTextField(
                label: 'Adresse Email',
                hint: 'exemple@distritour.com',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              SizedBox(height: 16.h),
              const AppTextField(
                label: 'Mot de passe',
                hint: 'Créer un mot de passe',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
              ),
              SizedBox(height: 24.h),

              AppButton(
                text: 'S\'inscrire',
                onPressed: () {
                  context.go(AppRoutes.home);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
