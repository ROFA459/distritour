import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/services/api_client.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:distritour_shared/core/widgets/app_text_field.dart';
import 'package:distritour_shared/core/widgets/page_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/distributor_state.dart';
import '../widgets/distributor_components.dart';

class DistributorAccountScreen extends StatelessWidget {
  const DistributorAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(isDistributor: true),
            SizedBox(height: 18.h),
            const PageTitle(
              title: 'Mon espace distributeur',
              subtitle: 'Tout votre compte, au même endroit.',
            ),
            SizedBox(height: 16.h),
            const DarkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Votre activité DistriTour'),
                  SizedBox(height: 4),
                  Text('Espace distributeur'),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            MenuRow(
              title: 'Demandes clients',
              icon: Icons.receipt_long_outlined,
              onTap: () => context.go(AppRoutes.distributorRequests),
            ),
            MenuRow(
              title: 'Ma tournée',
              icon: Icons.route_outlined,
              onTap: () => context.go(AppRoutes.distributorTour),
            ),
            MenuRow(
              title: 'Mon stock',
              icon: Icons.inventory_2_outlined,
              onTap: () => context.go(AppRoutes.distributorStock),
            ),
            MenuRow(
              title: 'Mes statistiques',
              icon: Icons.bar_chart_outlined,
              onTap: () => context.go(AppRoutes.distributorStats),
            ),
            MenuRow(
              title: 'Mon profil',
              icon: Icons.person_outline,
              onTap: () => context.go(AppRoutes.distributorProfile),
            ),
            MenuRow(
              title: 'Aide et support',
              icon: Icons.help_outline,
              onTap: () => context.push('${AppRoutes.distributorAccount}/aide'),
            ),
            MenuRow(
              title: 'Paramètres',
              icon: Icons.settings_outlined,
              onTap: () =>
                  context.push('${AppRoutes.distributorAccount}/parametres'),
            ),
            SizedBox(height: 10.h),
            AppButton(
              text: 'Se déconnecter',
              type: AppButtonType.outlined,
              onPressed: () => _confirmLogout(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ApiClient.logout();
    if (!context.mounted) return;
    context.go(AppRoutes.login);
  }
}

class DistributorProfileScreen extends StatefulWidget {
  const DistributorProfileScreen({super.key});

  @override
  State<DistributorProfileScreen> createState() =>
      _DistributorProfileScreenState();
}

class _DistributorProfileScreenState extends State<DistributorProfileScreen> {
  final _phone = TextEditingController();
  final _vehicle = TextEditingController();
  final _capacity = TextEditingController();
  final _area = TextEditingController();
  final _limit = TextEditingController();
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final profile = context.watch<DistributorDataController>().profil;
    if (profile == null) return;
    _phone.text = profile.telephone;
    _vehicle.text = profile.vehicle;
    _capacity.text = '${profile.capacityKg}';
    _area.text = profile.serviceArea;
    _limit.text = '${profile.maxSimultaneousRequests}';
    _initialized = true;
  }

  @override
  void dispose() {
    _phone.dispose();
    _vehicle.dispose();
    _capacity.dispose();
    _area.dispose();
    _limit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(
              isDistributor: true,
              variant: AppHeaderVariant.notifications,
            ),
            SizedBox(height: 18.h),
            const PageTitle(
              title: 'Mon profil',
              subtitle: 'Informations de votre activité',
            ),
            SizedBox(height: 16.h),
            AppTextField(
              label: 'Téléphone',
              controller: _phone,
              keyboardType: TextInputType.phone,
            ),
            SizedBox(height: 12.h),
            AppTextField(label: 'Véhicule', controller: _vehicle),
            SizedBox(height: 12.h),
            AppTextField(
              label: 'Capacité (kg)',
              controller: _capacity,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 12.h),
            AppTextField(label: 'Zone d’activité', controller: _area),
            SizedBox(height: 12.h),
            AppTextField(
              label: 'Limite de demandes simultanées',
              controller: _limit,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 18.h),
            AppButton(text: 'Enregistrer', onPressed: _save),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final capacity = int.tryParse(_capacity.text);
    final limit = int.tryParse(_limit.text);
    if (_phone.text.trim().isEmpty ||
        _vehicle.text.trim().isEmpty ||
        _area.text.trim().isEmpty ||
        capacity == null ||
        capacity <= 0 ||
        limit == null ||
        limit <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vérifiez les informations saisies.')),
      );
      return;
    }

    final state = context.read<DistributorDataController>();
    final current = state.profil;
    if (current == null) return;
    await state.updateProfile(
      current.copyWith(
        telephone: _phone.text.trim(),
        vehicle: _vehicle.text.trim(),
        capacityKg: capacity,
        serviceArea: _area.text.trim(),
        maxSimultaneousRequests: limit,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Votre profil a été enregistré.')),
    );
  }
}

class DistributorSupportScreen extends StatelessWidget {
  const DistributorSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AccountSubPage(
      title: 'Aide et support',
      subtitle: 'Nous vous accompagnons dans vos livraisons.',
      content: const [
        _HelpRow(
          title: 'Comment accepter une demande ?',
          body:
              'Ouvrez une demande disponible et acceptez-la pour l’ajouter à votre tournée.',
        ),
        _HelpRow(
          title: 'Comment confirmer une livraison ?',
          body:
              'Depuis la carte ou votre tournée, vérifiez les produits puis confirmez la réception.',
        ),
        _HelpRow(
          title: 'Besoin d’aide ?',
          body:
              'Contactez notre équipe support depuis votre espace DistriTour.',
        ),
      ],
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: EdgeInsets.only(bottom: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.titleSmall),
          SizedBox(height: 5.h),
          Text(body, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}

class DistributorSettingsScreen extends StatelessWidget {
  const DistributorSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AccountSubPage(
      title: 'Paramètres',
      subtitle: 'Personnalisez votre espace distributeur.',
      content: [
        AppCard(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Notifications des demandes'),
            value: true,
            activeTrackColor: AppColors.orange,
            onChanged: (_) {},
          ),
        ),
        SizedBox(height: 8.h),
        const AppCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Langue'),
            subtitle: Text('Français'),
            trailing: Icon(Icons.chevron_right),
          ),
        ),
      ],
    );
  }
}

class DistributorNotificationsScreen extends StatelessWidget {
  const DistributorNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AccountSubPage(
      title: 'Notifications',
      subtitle: 'Les dernières nouvelles de votre activité.',
      headerVariant: AppHeaderVariant.notifications,
      content: const [
        _HelpRow(
          title: 'Nouvelle demande à proximité',
          body: 'Une demande de commerce est disponible dans votre rayon.',
        ),
        _HelpRow(
          title: 'Tournée mise à jour',
          body: 'Votre itinéraire sera recalculé après chaque arrêt.',
        ),
        _HelpRow(
          title: 'Stock à réapprovisionner',
          body: 'Vérifiez vos produits dont le stock est faible.',
        ),
      ],
    );
  }
}

class _AccountSubPage extends StatelessWidget {
  const _AccountSubPage({
    required this.title,
    required this.subtitle,
    required this.content,
    this.headerVariant = AppHeaderVariant.back,
  });

  final String title;
  final String subtitle;
  final List<Widget> content;
  final AppHeaderVariant headerVariant;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(isDistributor: true, variant: headerVariant),
            SizedBox(height: 18.h),
            PageTitle(title: title, subtitle: subtitle),
            SizedBox(height: 16.h),
            ...content,
          ],
        ),
      ),
    );
  }
}
