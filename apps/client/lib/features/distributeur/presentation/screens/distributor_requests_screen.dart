import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:distritour_shared/core/widgets/page_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/distributor_state.dart';
import '../../../../models/merchant_models.dart';
import '../widgets/distributor_components.dart';

String _statusLabel(StatutDemande status) => switch (status) {
  StatutDemande.enAttente => 'En attente',
  StatutDemande.acceptee => 'Acceptée',
  StatutDemande.enCours => 'En cours',
  StatutDemande.livree => 'Livrée',
  StatutDemande.annulee => 'Annulée',
  StatutDemande.expiree => 'Expirée',
};

class DistributorRequestsScreen extends StatefulWidget {
  const DistributorRequestsScreen({super.key});

  @override
  State<DistributorRequestsScreen> createState() =>
      _DistributorRequestsScreenState();
}

class _DistributorRequestsScreenState extends State<DistributorRequestsScreen> {
  String _filter = 'À traiter';

  @override
  Widget build(BuildContext context) {
    return Consumer<DistributorDataController>(
      builder: (context, state, _) {
        final all = state.demandes;
        final pending = all
            .where((item) => item.statut == StatutDemande.enAttente)
            .toList();
        final items = switch (_filter) {
          'En cours' =>
            all
                .where(
                  (item) =>
                      item.statut == StatutDemande.acceptee ||
                      item.statut == StatutDemande.enCours,
                )
                .toList(),
          'Terminées' =>
            all.where((item) => item.statut == StatutDemande.livree).toList(),
          _ => pending,
        };
        final urgentCount = pending.where((item) => item.isUrgent).length;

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
                  title: 'Demandes',
                  subtitle: 'Les besoins de vos commerces, au même endroit.',
                ),
                if (state.error != null) ...[
                  SizedBox(height: 12.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      state.error!,
                      style: TextStyle(color: Colors.red.shade800),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: state.loading ? null : state.load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
                SizedBox(height: 18.h),
                DarkCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pending.length.toString().padLeft(2, '0'),
                        style: AppTextStyles.displayMedium.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                      Text('demandes à traiter'),
                      SizedBox(height: 6.h),
                      Text(
                        '$urgentCount urgente${urgentCount == 1 ? '' : 's'} · ${pending.map((item) => item.commerce).toSet().length} commerces à servir',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      context.go(AppRoutes.distributorOpenRequests),
                  child: const Text('Voir les demandes ouvertes →'),
                ),
                SegmentedChips<String>(
                  values: const ['À traiter', 'En cours', 'Terminées'],
                  labels: [
                    'À traiter · ${pending.length}',
                    'En cours · ${all.where((item) => item.statut == StatutDemande.acceptee || item.statut == StatutDemande.enCours).length}',
                    'Terminées · ${all.where((item) => item.statut == StatutDemande.livree).length}',
                  ],
                  selected: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                ),
                SizedBox(height: 14.h),
                if (state.demandesLoading && all.isEmpty)
                  const Center(child: CircularProgressIndicator())
                else if (state.error != null && all.isEmpty)
                  AppCard(
                    child: Column(
                      children: [
                        Text(state.error!),
                        TextButton(
                          onPressed: state.load,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  )
                else if (items.isEmpty)
                  const AppCard(
                    child: Text('Aucune demande dans cette catégorie.'),
                  )
                else
                  ...items.map(
                    (item) => Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: _RequestCard(
                        demande: item,
                        onTap: () => context.push(
                          '${AppRoutes.distributorRequests}/${item.id}',
                        ),
                      ),
                    ),
                  ),
                SizedBox(height: 6.h),
                AppButton(
                  text: 'Préparer la tournée · ${state.arrets.length} arrêts',
                  onPressed: () => context.go(AppRoutes.distributorTour),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.demande, required this.onTap});

  final Demande demande;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = switch (demande.statut) {
      StatutDemande.enAttente => demande.isUrgent ? 'Urgent' : 'À traiter',
      StatutDemande.acceptee => 'Acceptée',
      StatutDemande.enCours => 'En cours',
      StatutDemande.livree => 'Terminée',
      StatutDemande.annulee => 'Annulée',
      StatutDemande.expiree => 'Expirée',
    };

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(demande.commerce, style: AppTextStyles.titleSmall),
              ),
              DistributorStatusBadge(label: label, isUrgent: demande.isUrgent),
            ],
          ),
          SizedBox(height: 5.h),
          Text(demande.titre, style: AppTextStyles.bodySmall),
          SizedBox(height: 4.h),
          Text(
            '${demande.date} · ${demande.lignes.length} produits',
            style: AppTextStyles.caption,
          ),
          SizedBox(height: 8.h),
          if (demande.distributeurId != null)
            Text(
              'Commande sur votre catalogue',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.deliveryGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          Text(
            demande.isUrgent
                ? 'Prochain arrêt à proximité'
                : 'À ${demande.distanceKm.toStringAsFixed(1)} km sur votre trajet',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              'Voir →',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.orange,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DistributorRequestDetailScreen extends StatelessWidget {
  const DistributorRequestDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return Consumer<DistributorDataController>(
      builder: (context, state, _) {
        final matches = state.demandes.where((item) => item.id == id);
        if (matches.isEmpty) {
          return const _DistributorPage(
            title: 'Demande client',
            subtitle: 'Cette demande n’est plus disponible.',
            headerVariant: AppHeaderVariant.back,
            children: [],
          );
        }
        final demande = matches.first;
        final isOpen = demande.statut == StatutDemande.enAttente;
        final isAccepted = demande.statut == StatutDemande.acceptee;
        return _DistributorPage(
          title: 'Demande client',
          subtitle: '${demande.commerce} · ${demande.date}',
          headerVariant: AppHeaderVariant.back,
          children: [
            InfoBanner(
              title: isOpen ? 'À traiter' : _statusLabel(demande.statut),
              message:
                  '${demande.lignes.length} produits · ${demande.distanceKm.toStringAsFixed(1)} km',
            ),
            if (demande.distributeurId != null) ...[
              SizedBox(height: 10.h),
              InfoBanner(
                title: 'Commande sur votre catalogue',
                message: isOpen
                    ? 'En acceptant, ces quantités seront réservées sur votre stock.'
                    : 'Ces quantités sont réservées sur votre stock.',
                color: AppColors.mint,
                icon: Icons.inventory_2_outlined,
              ),
            ],
            SizedBox(height: 14.h),
            AppCard(
              child: Column(
                children: demande.lignes
                    .map(
                      (line) => Padding(
                        padding: EdgeInsets.symmetric(vertical: 7.h),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                line.produit.description.isEmpty
                                    ? line.produit.nom
                                    : '${line.produit.nom} · ${line.produit.description}',
                                style: AppTextStyles.bodySmall,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              '× ${line.quantite}',
                              style: AppTextStyles.titleSmall,
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            SizedBox(height: 14.h),
            Text(demande.commerce, style: AppTextStyles.titleSmall),
            SizedBox(height: 4.h),
            Text(
              demande.commerceAdresse.isEmpty
                  ? 'Adresse du commerce non renseignée.'
                  : 'Livraison à ${demande.commerceAdresse}. Vérifiez les quantités avant de partir.',
              style: AppTextStyles.bodySmall,
            ),
            SizedBox(height: 18.h),
            if (isOpen)
              AppButton(
                text: 'Accepter la demande',
                onPressed: () => _accept(context, state, demande),
              )
            else if (isAccepted)
              TextButton(
                onPressed: () => _confirmRelease(context, state, demande),
                child: const Text('Libérer cette demande'),
              ),
            AppButton(
              text: 'Voir dans ma tournée',
              type: AppButtonType.outlined,
              onPressed: () => context.go(AppRoutes.distributorTour),
            ),
            SizedBox(height: 8.h),
            AppButton(
              text: 'Retour aux demandes',
              type: AppButtonType.secondary,
              onPressed: () => context.go(AppRoutes.distributorRequests),
            ),
          ],
        );
      },
    );
  }

  Future<void> _accept(
    BuildContext context,
    DistributorDataController state,
    Demande demande,
  ) async {
    final profile = state.profil;
    if (profile != null &&
        state.arrets.length >= profile.maxSimultaneousRequests) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Votre limite de demandes simultanées est atteinte.'),
        ),
      );
      return;
    }

    try {
      await state.updateDemandeStatus(demande.id, StatutDemande.acceptee);
      if (!context.mounted) return;
      context.go(AppRoutes.distributorTour);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Demande ajoutée à votre tournée.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _confirmRelease(
    BuildContext context,
    DistributorDataController state,
    Demande demande,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Libérer cette demande ?'),
        content: const Text(
          'Elle redeviendra « En attente » et réapparaîtra pour les autres distributeurs. Votre tournée sera recalculée.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Garder'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Libérer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await state.updateDemandeStatus(demande.id, StatutDemande.enAttente);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
      return;
    }
    if (!context.mounted) return;
    context.go(AppRoutes.distributorRequests);
  }
}

class DistributorOpenRequestsScreen extends StatelessWidget {
  const DistributorOpenRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DistributorDataController>(
      builder: (context, state, _) {
        final open = state.demandes
            .where(
              (item) =>
                  item.statut == StatutDemande.enAttente &&
                  item.distanceKm <= state.searchRadiusKm,
            )
            .toList();
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppHeader(
                  isDistributor: true,
                  variant: AppHeaderVariant.notifications,
                  onNotifications: () =>
                      context.push(AppRoutes.distributorNotifications),
                ),
                SizedBox(height: 18.h),
                PageTitle(
                  title: 'Demandes ouvertes',
                  subtitle: '${open.length} demandes dans votre rayon',
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: IconButton(
                    tooltip: 'Rayon de recherche',
                    onPressed: () => context.push(AppRoutes.distributorRadius),
                    icon: const Icon(Icons.tune, color: AppColors.orange),
                  ),
                ),
                if (state.demandesLoading && state.demandes.isEmpty)
                  const Center(child: CircularProgressIndicator())
                else if (state.error != null && state.demandes.isEmpty)
                  AppCard(
                    child: Column(
                      children: [
                        Text(state.error!),
                        TextButton(
                          onPressed: state.load,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  )
                else if (open.isEmpty)
                  const AppCard(
                    child: Text(
                      'Aucune demande ouverte dans votre rayon pour le moment.',
                    ),
                  ),
                ...open.map(
                  (item) => Padding(
                    padding: EdgeInsets.only(bottom: 10.h),
                    child: AppCard(
                      onTap: () => context.push(
                        '${AppRoutes.distributorRequests}/${item.id}',
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.storefront_outlined,
                            color: AppColors.orange,
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.commerce,
                                  style: AppTextStyles.titleSmall,
                                ),
                                Text(
                                  '${item.distanceKm.toStringAsFixed(1)} km · ${item.lignes.length} produits',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                          const DistributorStatusBadge(
                            label: 'Nouvelle',
                            isNew: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class DistributorRadiusScreen extends StatefulWidget {
  const DistributorRadiusScreen({super.key});

  @override
  State<DistributorRadiusScreen> createState() =>
      _DistributorRadiusScreenState();
}

class _DistributorRadiusScreenState extends State<DistributorRadiusScreen> {
  late double _radius;
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DistributorDataController>();
    if (!_initialized) {
      _radius = state.searchRadiusKm;
      _initialized = true;
    }
    final count = state.demandes
        .where(
          (item) =>
              item.statut == StatutDemande.enAttente &&
              item.distanceKm <= _radius,
        )
        .length;
    return _DistributorPage(
      title: 'Rayon de recherche',
      subtitle: 'Demandes visibles autour de vous',
      headerVariant: AppHeaderVariant.back,
      children: [
        AppCard(
          child: Column(
            children: [
              Text('${_radius.round()} km', style: AppTextStyles.displayMedium),
              Slider(
                min: 1,
                max: 50,
                divisions: 49,
                value: _radius,
                activeColor: AppColors.orange,
                onChanged: (value) => setState(() => _radius = value),
              ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text('1 km'), Text('50 km')],
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        SegmentedChips<int>(
          values: const [5, 10, 25, 50],
          labels: const ['5 km', '10 km', '25 km', '50 km'],
          selected: _radius.round(),
          onSelected: (value) => setState(() => _radius = value.toDouble()),
        ),
        SizedBox(height: 14.h),
        InfoBanner(
          title: '$count demandes ouvertes dans ce rayon.',
          color: AppColors.mint,
          icon: Icons.check_circle_outline,
        ),
        SizedBox(height: 18.h),
        AppButton(
          text: 'Appliquer',
          onPressed: () {
            state.setSearchRadius(_radius);
            context.pop();
          },
        ),
      ],
    );
  }
}

class _DistributorPage extends StatelessWidget {
  const _DistributorPage({
    required this.title,
    required this.subtitle,
    required this.children,
    required this.headerVariant,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final AppHeaderVariant headerVariant;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(
              isDistributor: true,
              variant: headerVariant,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.distributorRequests);
                }
              },
            ),
            SizedBox(height: 18.h),
            PageTitle(title: title, subtitle: subtitle),
            SizedBox(height: 16.h),
            ...children,
          ],
        ),
      ),
    );
  }
}
