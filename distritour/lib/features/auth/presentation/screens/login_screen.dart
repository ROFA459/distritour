import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _loading = true);
    try {
      await ApiClient.login(_emailController.text.trim(), _passwordController.text);
      if (!mounted) return;
      context.go(AppRoutes.home);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 40.h),
              Icon(Icons.local_shipping, size: 64.sp, color: AppColors.primary),
              SizedBox(height: 16.h),
              Text(AppStrings.loginTitle, style: AppTextStyles.displayMedium, textAlign: TextAlign.center),
              SizedBox(height: 8.h),
              Text(AppStrings.loginSubtitle, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
              SizedBox(height: 40.h),
              AppTextField(label: 'Email', hint: AppStrings.emailHint, controller: _emailController, prefixIcon: Icons.email_outlined, keyboardType: TextInputType.emailAddress),
              SizedBox(height: 16.h),
              AppTextField(label: 'Mot de passe', hint: AppStrings.passwordHint, controller: _passwordController, prefixIcon: Icons.lock_outline, obscureText: true),
              SizedBox(height: 24.h),
              AppButton(text: _loading ? 'Connexion...' : AppStrings.loginButton, onPressed: _loading ? null : _login),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Vous n\'avez pas de compte ? ', style: AppTextStyles.bodySmall),
                  GestureDetector(onTap: () => context.push(AppRoutes.register), child: Text('S\'inscrire', style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
