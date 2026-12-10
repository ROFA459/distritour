import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../models/app_user.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.expectedRole,
    this.showRoleSelector = false,
  });

  final UserRole expectedRole;
  final bool showRoleSelector;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late UserRole _selectedRole;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.expectedRole;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _loading = true);
    try {
      await ApiClient.login(
        _emailController.text.trim(),
        _passwordController.text,
        expectedRole: _selectedRole,
      );
      if (!mounted) return;
      context.go(
        _selectedRole == UserRole.driver
            ? AppRoutes.distributorRequests
            : AppRoutes.home,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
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
                  SizedBox(height: 24.h),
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
                        AppStrings.appName,
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 32.h),
                  Text('Bon retour !', style: AppTextStyles.displayMedium),
                  SizedBox(height: 6.h),
                  Text(
                    'Connectez-vous à votre espace DistriTour.',
                    style: AppTextStyles.bodySmall,
                  ),
                  if (widget.showRoleSelector) ...[
                    SizedBox(height: 18.h),
                    Text('Vous êtes', style: AppTextStyles.caption),
                    SizedBox(height: 8.h),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<UserRole>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: UserRole.merchant,
                            label: Text('Commerçant'),
                            icon: Icon(Icons.storefront_outlined),
                          ),
                          ButtonSegment(
                            value: UserRole.driver,
                            label: Text('Distributeur'),
                            icon: Icon(Icons.local_shipping_outlined),
                          ),
                        ],
                        selected: {_selectedRole},
                        onSelectionChanged: (selection) {
                          setState(() => _selectedRole = selection.first);
                        },
                      ),
                    ),
                  ],
                  SizedBox(height: 28.h),
                  AppTextField(
                    label: 'Nom d’utilisateur ou adresse e-mail',
                    hint: 'client1 ou vous@exemple.com',
                    controller: _emailController,
                  ),
                  SizedBox(height: 18.h),
                  AppTextField(
                    label: 'Mot de passe',
                    hint: '••••••••••',
                    controller: _passwordController,
                    obscureText: true,
                  ),
                  SizedBox(height: 10.h),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'Mot de passe oublié ?',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  AppButton(
                    text: _loading ? 'Connexion...' : AppStrings.loginButton,
                    onPressed: _loading ? null : _login,
                    isLoading: _loading,
                  ),
                  SizedBox(height: 18.h),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      Text('Nouveau ici ? ', style: AppTextStyles.bodySmall),
                      GestureDetector(
                        onTap: () => context.push(
                          AppRoutes.register,
                          extra: _selectedRole,
                        ),
                        child: Text(
                          'Créer un compte',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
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
