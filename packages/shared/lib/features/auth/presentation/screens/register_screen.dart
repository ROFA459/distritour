import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../models/app_user.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.appRole});

  final UserRole appRole;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late UserRole _selectedRole;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.appRole;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() => _loading = true);

    try {
      await ApiClient.register(
        name: _nameController.text,
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: _selectedRole,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Utilisateur enregistré avec succès.'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;

      if (_selectedRole == widget.appRole) {
        context.go(AppRoutes.home);
      } else {
        await ApiClient.logout();
        if (!mounted) return;

        final appName = _selectedRole == UserRole.merchant
            ? 'DistriTour Commerçant'
            : 'DistriTour Livreur';
        context.go(AppRoutes.welcome);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Utilisateur enregistré avec succès. Ouvrez $appName pour vous connecter.',
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le serveur ne répond pas. Vérifiez votre connexion.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une erreur est survenue lors de l’inscription.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      SvgPicture.asset(
                        AppAssets.logoOrange,
                        package: 'distritour_shared',
                        width: 32.r,
                        height: 32.r,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        'DistriTour',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  Text(
                    'Créer votre compte',
                    style: AppTextStyles.displayMedium,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'Rejoignez votre réseau de proximité.',
                    style: AppTextStyles.bodySmall,
                  ),
                  SizedBox(height: 18.h),
                  Text('Vous êtes', style: AppTextStyles.caption),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      Expanded(
                        child: _RoleChoice(
                          label: 'Commerçant',
                          selected: _selectedRole == UserRole.merchant,
                          onTap: () =>
                              setState(() => _selectedRole = UserRole.merchant),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: _RoleChoice(
                          label: 'Distributeur',
                          selected: _selectedRole == UserRole.driver,
                          onTap: () =>
                              setState(() => _selectedRole = UserRole.driver),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  AppTextField(
                    label: _selectedRole == UserRole.merchant
                        ? 'Nom du commerce'
                        : 'Nom complet',
                    hint: _selectedRole == UserRole.merchant
                        ? 'Nom de votre établissement'
                        : 'Votre nom',
                    controller: _nameController,
                  ),
                  SizedBox(height: 14.h),
                  AppTextField(
                    label: 'Adresse e-mail',
                    hint: 'vous@exemple.com',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  SizedBox(height: 14.h),
                  AppTextField(
                    label: 'Mot de passe',
                    hint: '8 caractères minimum',
                    controller: _passwordController,
                    obscureText: true,
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    'En continuant, vous acceptez les conditions '
                    'd’utilisation et la politique de confidentialité.',
                    style: AppTextStyles.caption.copyWith(height: 1.35),
                  ),
                  SizedBox(height: 16.h),
                  AppButton(
                    text: _loading ? 'Création...' : 'Créer mon compte',
                    onPressed: _loading ? null : _register,
                    isLoading: _loading,
                  ),
                  SizedBox(height: 16.h),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      Text('Déjà inscrit ? ', style: AppTextStyles.bodySmall),
                      GestureDetector(
                        onTap: () => context.go(AppRoutes.login),
                        child: Text(
                          'Se connecter',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleChoice extends StatelessWidget {
  const _RoleChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12.r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 42.h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.nightBrown : AppColors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: selected ? AppColors.nightBrown : AppColors.border,
              ),
            ),
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: selected ? AppColors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
