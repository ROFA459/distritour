import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Écran d'inscription (Register UI) - Développé par le Développeur 1
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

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
        role: 'client',
      );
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
      appBar: const AppAppBar(title: 'Créer un compte'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Nom complet',
                hint: 'Entrez votre nom',
                controller: _nameController,
                prefixIcon: Icons.person_outline,
              ),
              SizedBox(height: 16.h),
              AppTextField(
                label: 'Adresse Email',
                hint: 'exemple@distritour.com',
                controller: _emailController,
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              SizedBox(height: 16.h),
              AppTextField(
                label: 'Mot de passe',
                hint: 'Créer un mot de passe',
                controller: _passwordController,
                prefixIcon: Icons.lock_outline,
                obscureText: true,
              ),
              SizedBox(height: 24.h),
              AppButton(
                text: _loading ? 'Création...' : 'S\'inscrire',
                onPressed: _loading ? null : _register,
                isLoading: _loading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
