import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:distritour_shared/core/widgets/page_title.dart';
import 'package:distritour_shared/core/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/merchant_state.dart';
import '../../../../models/merchant_models.dart';

class MerchantOrangeHomeScreen extends StatelessWidget {
  const MerchantOrangeHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) {
        return ColoredBox(
          color: AppColors.orange,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppHeader(variant: AppHeaderVariant.menu),
                  SizedBox(height: 18.h),
                  Text(
                    'Bonjour, Épicerie El Baraka',
                    style: AppTextStyles.titleLarge.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'De quoi avez-vous besoin aujourd’hui ?',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                  SizedBox(height: 18.h),
                  AppButton(
                    text: '+ Nouvelle demande',
                    type: AppButtonType.light,
                    onPressed: () => context.push(AppRoutes.nouvelleDemande),
                  ),
                  SizedBox(height: 16.h),
                  AppCard(
                    backgroundColor: AppColors.nightBrown,
                    onTap: () => context.push('/demandes/1/suivi'),
                    padding: EdgeInsets.all(16.r),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Livraison en cours',
                          style: AppTextStyles.titleSmall.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Distributeur à 2 arrêts',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20.r),
                          child: LinearProgressIndicator(
                            value: .72,
                            minHeight: 6.h,
                            backgroundColor: AppColors.textSecondary,
                            color: AppColors.orange,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Text(
                          'Arrivée estimée : 14 min',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 22.h),
                  Text(
                    'Mes demandes',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.white,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  ...state.demandesItems
                      .take(3)
                      .map(
                        (d) => Padding(
                          padding: EdgeInsets.only(bottom: 12.h),
                          child: AppCard(
                            onTap: () => d.statut == StatutDemande.enCours
                                ? context.push('/demandes/${d.id}/suivi')
                                : d.statut == StatutDemande.enAttente
                                ? context.push('/demandes/${d.id}')
                                : context.push(AppRoutes.compteEvaluer),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.titre,
                                        style: AppTextStyles.titleSmall,
                                      ),
                                      SizedBox(height: 5.h),
                                      Text(
                                        '${d.date} · ${d.lignes.length} produit${d.lignes.length > 1 ? 's' : ''}',
                                        style: AppTextStyles.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge(
                                  label: d.statut == StatutDemande.enCours
                                      ? 'En cours'
                                      : d.statut == StatutDemande.enAttente
                                      ? 'En attente'
                                      : 'Livrée',
                                  type: d.statut == StatutDemande.livree
                                      ? StatusBadgeType.success
                                      : d.statut == StatutDemande.enAttente
                                      ? StatusBadgeType.warning
                                      : StatusBadgeType.peach,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class MerchantDemandesScreen extends StatefulWidget {
  const MerchantDemandesScreen({super.key});
  @override
  State<MerchantDemandesScreen> createState() => _MerchantDemandesScreenState();
}

class _MerchantDemandesScreenState extends State<MerchantDemandesScreen> {
  String filter = 'Toutes';

  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) {
        final all = state.demandesItems;
        final items = filter == 'Toutes'
            ? all
            : filter == 'En cours'
            ? all.where((d) => d.statut == StatutDemande.enCours).toList()
            : all.where((d) => d.statut == StatutDemande.livree).toList();
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppHeader(variant: AppHeaderVariant.menu),
                SizedBox(height: 16.h),
                const PageTitle(
                  title: 'Mes demandes',
                  subtitle: 'Gardez un œil sur vos approvisionnements.',
                ),
                SizedBox(height: 16.h),
                Wrap(
                  spacing: 8.w,
                  children: ['Toutes · 3', 'En cours · 1', 'Livrées · 1'].map((
                    label,
                  ) {
                    final name = label.split(' ·').first;
                    final selected = filter == name;
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      selectedColor: AppColors.nightBrown,
                      labelStyle: AppTextStyles.caption.copyWith(
                        color: selected
                            ? AppColors.white
                            : AppColors.textPrimary,
                      ),
                      onSelected: (_) => setState(() => filter = name),
                    );
                  }).toList(),
                ),
                SizedBox(height: 14.h),
                AppButton(
                  text: '+ Nouvelle demande',
                  onPressed: () => context.push(AppRoutes.nouvelleDemande),
                ),
                SizedBox(height: 16.h),
                ...items.map(
                  (d) => Padding(
                    padding: EdgeInsets.only(bottom: 12.h),
                    child: AppCard(
                      onTap: () {},
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  d.titre,
                                  style: AppTextStyles.titleSmall,
                                ),
                              ),
                              StatusBadge(
                                label: d.statut == StatutDemande.enCours
                                    ? 'En cours'
                                    : d.statut == StatutDemande.enAttente
                                    ? 'En attente'
                                    : 'Livrée',
                                type: d.statut == StatutDemande.livree
                                    ? StatusBadgeType.success
                                    : d.statut == StatutDemande.enAttente
                                    ? StatusBadgeType.warning
                                    : StatusBadgeType.peach,
                              ),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            '${d.date} · ${d.lignes.length} produit${d.lignes.length > 1 ? 's' : ''}',
                            style: AppTextStyles.bodySmall,
                          ),
                          SizedBox(height: 12.h),
                          AppButton(
                            text: d.statut == StatutDemande.enCours
                                ? 'Suivre la livraison →'
                                : d.statut == StatutDemande.enAttente
                                ? 'Voir ma demande →'
                                : 'Renouveler la demande →',
                            type: d.statut == StatutDemande.enAttente
                                ? AppButtonType.secondary
                                : d.statut == StatutDemande.livree
                                ? AppButtonType.outlined
                                : AppButtonType.primary,
                            height: 46.h,
                            onPressed: () => d.statut == StatutDemande.enCours
                                ? context.push('/demandes/${d.id}/suivi')
                                : d.statut == StatutDemande.enAttente
                                ? context.push('/demandes/${d.id}')
                                : context.push(AppRoutes.nouvelleDemande),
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

class MerchantNewDemandeScreen extends StatefulWidget {
  const MerchantNewDemandeScreen({super.key});
  @override
  State<MerchantNewDemandeScreen> createState() =>
      _MerchantNewDemandeScreenState();
}

class _MerchantNewDemandeScreenState extends State<MerchantNewDemandeScreen> {
  final Map<String, int> quantities = {'Lait': 12, 'Huile': 6, 'Sucre': 10};
  String livraison = 'Aujourd’hui';

  Widget stepper(String name) {
    final value = quantities[name] ?? 0;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppTextStyles.titleSmall),
                Text(
                  name == 'Lait'
                      ? 'Brique de 1 L'
                      : name == 'Huile'
                      ? 'Bouteille de 1 L'
                      : 'Sachet de 1 kg',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: () => setState(
                  () => quantities[name] = value > 0 ? value - 1 : 0,
                ),
                icon: const Icon(Icons.remove),
              ),
              Text('$value', style: AppTextStyles.titleSmall),
              IconButton(
                onPressed: () => setState(() => quantities[name] = value + 1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = quantities.values.fold<int>(0, (a, b) => a + b);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeader(variant: AppHeaderVariant.menu),
            SizedBox(height: 16.h),
            const PageTitle(
              title: 'Nouvelle demande',
              subtitle: 'Réapprovisionnez votre épicerie.',
            ),
            SizedBox(height: 18.h),
            Text('Vos produits', style: AppTextStyles.titleMedium),
            SizedBox(height: 10.h),
            stepper('Lait'),
            SizedBox(height: 8.h),
            stepper('Huile'),
            SizedBox(height: 8.h),
            stepper('Sucre'),
            SizedBox(height: 10.h),
            TextButton(
              onPressed: () => context.push(AppRoutes.ajouterProduit),
              child: const Text('+ Ajouter un produit'),
            ),
            SizedBox(height: 12.h),
            Text('Votre livraison', style: AppTextStyles.titleMedium),
            SizedBox(height: 10.h),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Épicerie El Baraka', style: AppTextStyles.titleSmall),
                  SizedBox(height: 4.h),
                  const Text('Adresse habituelle du magasin'),
                  SizedBox(height: 12.h),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'Aujourd’hui',
                        label: Text('Aujourd’hui'),
                      ),
                      ButtonSegment(
                        value: 'Sous 48 h',
                        label: Text('Sous 48 h'),
                      ),
                    ],
                    selected: {livraison},
                    onSelectionChanged: (v) =>
                        setState(() => livraison = v.first),
                  ),
                ],
              ),
            ),
            SizedBox(height: 18.h),
            AppButton(
              text: 'Envoyer ma demande',
              onPressed: count == 0
                  ? null
                  : () async {
                      try {
                        await context.read<MerchantDataController>().creerDemande(
                          Demande(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            titre: 'Lait, huile, sucre',
                            date: livraison,
                            statut: StatutDemande.enAttente,
                            lignes: quantities.entries
                                .map(
                                  (e) => LigneDemande(
                                    produit: Produit(
                                      id: e.key,
                                      nom: e.key,
                                      description: '',
                                      quantite: e.value,
                                    ),
                                    quantite: e.value,
                                  ),
                                )
                                .toList(),
                          ),
                        );
                        if (context.mounted) {
                          context.push(AppRoutes.demandeEnvoyee);
                        }
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Veuillez vous connecter pour créer une demande.\n$e'),
                            backgroundColor: Colors.red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
            ),
            SizedBox(height: 8.h),
            Text(
              'Le distributeur confirmera les disponibilités.',
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class MerchantAddProductScreen extends StatefulWidget {
  const MerchantAddProductScreen({super.key});
  @override
  State<MerchantAddProductScreen> createState() =>
      _MerchantAddProductScreenState();
}

class _MerchantAddProductScreenState extends State<MerchantAddProductScreen> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    const products = [
      ('Lait', 'Brique de 1 L'),
      ('Huile', 'Bouteille de 1 L'),
      ('Sucre', 'Sachet de 1 kg'),
      ('Eau minérale', 'Bouteille de 1,5 L'),
    ];
    final filtered = products
        .where((p) => p.$1.toLowerCase().contains(search.toLowerCase()))
        .toList();
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(variant: AppHeaderVariant.back),
            SizedBox(height: 16.h),
            const PageTitle(
              title: 'Ajouter un produit',
              subtitle: 'Complétez votre demande.',
            ),
            SizedBox(height: 16.h),
            TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Rechercher un produit…',
              ),
            ),
            SizedBox(height: 18.h),
            Text('Produits du quotidien', style: AppTextStyles.titleMedium),
            SizedBox(height: 10.h),
            ...filtered.map(
              (p) => Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.$1, style: AppTextStyles.titleSmall),
                            Text(p.$2, style: AppTextStyles.bodySmall),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${p.$1} ajouté au brouillon'),
                              ),
                            ),
                        icon: const Icon(
                          Icons.add_circle,
                          color: AppColors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 10.h),
            AppButton(
              text: 'Revenir à ma demande',
              type: AppButtonType.secondary,
              onPressed: () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class MerchantDemandeSentScreen extends StatelessWidget {
  const MerchantDemandeSentScreen({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(variant: AppHeaderVariant.back),
          SizedBox(height: 16.h),
          const PageTitle(
            title: 'Demande envoyée',
            subtitle: 'Vos besoins sont entre de bonnes mains.',
          ),
          SizedBox(height: 18.h),
          AppCard(
            backgroundColor: AppColors.mint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Votre demande a bien été transmise',
                  style: AppTextStyles.titleSmall,
                ),
                SizedBox(height: 6.h),
                Text(
                  'Votre distributeur confirmera les produits disponibles et le créneau de livraison.',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          Text('Récapitulatif', style: AppTextStyles.titleMedium),
          SizedBox(height: 8.h),
          const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lait · 1 L  · 12 unités'),
                SizedBox(height: 6),
                Text('Huile · 1 L · 6 unités'),
                SizedBox(height: 6),
                Text('Sucre · 1 kg · 10 unités'),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          const AppCard(
            child: Text(
              'Livraison souhaitée : aujourd’hui\nÉpicerie El Baraka',
            ),
          ),
          SizedBox(height: 18.h),
          AppButton(
            text: 'Voir mes demandes',
            onPressed: () => context.go(AppRoutes.demandes),
          ),
          SizedBox(height: 10.h),
          AppButton(
            text: 'Retour à l’accueil',
            type: AppButtonType.secondary,
            onPressed: () => context.go(AppRoutes.accueil),
          ),
        ],
      ),
    ),
  );
}

class MerchantDeliveryDetailScreen extends StatelessWidget {
  const MerchantDeliveryDetailScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(variant: AppHeaderVariant.menu),
          SizedBox(height: 16.h),
          const PageTitle(
            title: 'Votre livraison',
            subtitle: 'Lait, huile, sucre · Aujourd’hui',
          ),
          SizedBox(height: 14.h),
          AppCard(
            backgroundColor: AppColors.nightBrown,
            onTap: () => context.push('/demandes/$id/distributeur'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Votre distributeur est en route',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Arrivée dans 14 min',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.white,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Encore 2 arrêts avant votre magasin',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
                SizedBox(height: 12.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20.r),
                  child: const LinearProgressIndicator(
                    value: .72,
                    color: AppColors.orange,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 18.h),
          Text('Suivi de la demande', style: AppTextStyles.titleMedium),
          SizedBox(height: 10.h),
          _trackingStep(
            '1',
            'Demande envoyée',
            'Vos 3 produits ont été transmis.',
            true,
          ),
          _trackingStep(
            '2',
            'Livraison en cours',
            'Le distributeur arrive bientôt.',
            true,
          ),
          _trackingStep(
            '3',
            'Réception au magasin',
            'À confirmer lors de la livraison.',
            false,
          ),
          SizedBox(height: 14.h),
          Text('À réceptionner', style: AppTextStyles.titleMedium),
          SizedBox(height: 8.h),
          const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lait · 1 L · 12 unités'),
                SizedBox(height: 6),
                Text('Huile · 1 L · 6 unités'),
                SizedBox(height: 6),
                Text('Sucre · 1 kg · 10 unités'),
                SizedBox(height: 10),
                Text(
                  'Livraison à Épicerie El Baraka',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _trackingStep(
    String number,
    String title,
    String description,
    bool active,
  ) => Padding(
    padding: EdgeInsets.only(bottom: 8.h),
    child: AppCard(
      backgroundColor: active ? AppColors.softPeach : null,
      child: Row(
        children: [
          CircleAvatar(
            radius: 14.r,
            backgroundColor: active ? AppColors.orange : AppColors.border,
            child: Text(
              number,
              style: AppTextStyles.caption.copyWith(
                color: active ? AppColors.white : AppColors.textPrimary,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleSmall),
                Text(description, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class MerchantDistributorScreen extends StatelessWidget {
  const MerchantDistributorScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(variant: AppHeaderVariant.back),
          SizedBox(height: 16.h),
          const PageTitle(
            title: 'Votre distributeur',
            subtitle: 'Livraison en cours · arrivée dans 14 min',
          ),
          SizedBox(height: 14.h),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Karim M.', style: AppTextStyles.titleLarge),
                SizedBox(height: 6.h),
                const Text('Camionnette · 1,5 t'),
                SizedBox(height: 6.h),
                const Text('★ 4,7 · 128 livraisons'),
                SizedBox(height: 6.h),
                const Text('0661 23 45 67'),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          AppButton(
            text: 'Appeler',
            icon: Icons.phone,
            onPressed: () async {
              final uri = Uri.parse('tel:+213661234567');
              if (await canLaunchUrl(uri)) await launchUrl(uri);
            },
          ),
          SizedBox(height: 10.h),
          AppButton(
            text: 'Copier le numéro',
            type: AppButtonType.secondary,
            icon: Icons.copy,
            onPressed: () async {
              await Clipboard.setData(
                const ClipboardData(text: '0661 23 45 67'),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Numéro copié')));
              }
            },
          ),
          SizedBox(height: 12.h),
          AppCard(
            backgroundColor: AppColors.yellow,
            child: const Text(
              'Le numéro du distributeur est visible uniquement pendant la livraison.',
            ),
          ),
        ],
      ),
    ),
  );
}

class MerchantDetailRequestScreen extends StatelessWidget {
  const MerchantDetailRequestScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(variant: AppHeaderVariant.back),
          SizedBox(height: 16.h),
          const PageTitle(
            title: 'Détail de la demande',
            subtitle: 'Eau minérale · Livraison sous 48 h',
          ),
          SizedBox(height: 14.h),
          AppCard(
            backgroundColor: AppColors.yellow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'En attente de confirmation',
                  style: AppTextStyles.titleSmall,
                ),
                SizedBox(height: 6.h),
                const Text(
                  "Votre distributeur n'a pas encore confirmé les disponibilités.",
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Produit demandé', style: AppTextStyles.titleSmall),
                SizedBox(height: 8.h),
                const Text('Eau minérale · 1,5 L'),
                const Text('1 produit · Quantité à confirmer'),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Livraison sous 48 h',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 6),
                Text('Épicerie El Baraka'),
                Text('Adresse habituelle du magasin'),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          AppButton(
            text: 'Modifier la demande',
            onPressed: () => context.push('/demandes/$id/modifier'),
          ),
          SizedBox(height: 10.h),
          AppButton(
            text: 'Contacter le support',
            type: AppButtonType.secondary,
            onPressed: () => context.push(AppRoutes.compteAide),
          ),
          SizedBox(height: 10.h),
          AppButton(
            text: 'Retour à mes demandes',
            type: AppButtonType.outlined,
            onPressed: () => context.go(AppRoutes.demandes),
          ),
        ],
      ),
    ),
  );
}

class MerchantModifyRequestScreen extends StatefulWidget {
  const MerchantModifyRequestScreen({super.key, required this.id});
  final String id;
  @override
  State<MerchantModifyRequestScreen> createState() =>
      _MerchantModifyRequestScreenState();
}

class _MerchantModifyRequestScreenState
    extends State<MerchantModifyRequestScreen> {
  int quantity = 1;
  String urgency = 'Sous 48 h';
  final remark = TextEditingController(text: 'Livrer avant midi si possible');
  @override
  void dispose() {
    remark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(variant: AppHeaderVariant.back),
          SizedBox(height: 16.h),
          const PageTitle(
            title: 'Modifier la demande',
            subtitle: "Possible tant qu'elle est en attente",
          ),
          SizedBox(height: 14.h),
          AppCard(
            child: Row(
              children: [
                const Expanded(child: Text('Eau minérale · 1,5 L')),
                IconButton(
                  onPressed: () => setState(
                    () => quantity = quantity > 0 ? quantity - 1 : 0,
                  ),
                  icon: const Icon(Icons.remove),
                ),
                Text('$quantity'),
                IconButton(
                  onPressed: () => setState(() => quantity++),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          Text('Livraison', style: AppTextStyles.titleMedium),
          SizedBox(height: 8.h),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Aujourd’hui', label: Text('Aujourd’hui')),
              ButtonSegment(value: 'Sous 48 h', label: Text('Sous 48 h')),
              ButtonSegment(value: 'Sans urgence', label: Text('Sans urgence')),
            ],
            selected: {urgency},
            onSelectionChanged: (v) => setState(() => urgency = v.first),
          ),
          SizedBox(height: 14.h),
          TextField(
            controller: remark,
            decoration: const InputDecoration(labelText: 'Remarque'),
          ),
          SizedBox(height: 16.h),
          AppButton(
            text: 'Enregistrer les modifications',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Modifications enregistrées')),
              );
              context.pop();
            },
          ),
          SizedBox(height: 10.h),
          AppButton(
            text: 'Annuler la demande',
            type: AppButtonType.secondary,
            onPressed: () => context.push('/demandes/${widget.id}/annuler'),
          ),
        ],
      ),
    ),
  );
}

class MerchantCancelRequestScreen extends StatefulWidget {
  const MerchantCancelRequestScreen({super.key, required this.id});
  final String id;
  @override
  State<MerchantCancelRequestScreen> createState() =>
      _MerchantCancelRequestScreenState();
}

class _MerchantCancelRequestScreenState
    extends State<MerchantCancelRequestScreen> {
  String? reason;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(variant: AppHeaderVariant.back),
          SizedBox(height: 16.h),
          const PageTitle(
            title: 'Annuler la demande',
            subtitle: 'produits demandés',
          ),
          SizedBox(height: 14.h),
          AppCard(
            backgroundColor: AppColors.yellow,
            child: const Text(
              'Le distributeur sera notifié et sa tournée sera recalculée.',
            ),
          ),
          SizedBox(height: 14.h),
          Text('Motif (obligatoire)', style: AppTextStyles.titleSmall),
          SizedBox(height: 8.h),
          RadioGroup<String>(
            groupValue: reason,
            onChanged: (value) => setState(() => reason = value),
            child: Column(
              children:
                  [
                        'J’ai trouvé un autre fournisseur',
                        'Je n’ai plus besoin de ces produits',
                        'Erreur dans ma demande',
                        'Autre',
                      ]
                      .map(
                        (value) => RadioListTile<String>(
                          value: value,
                          title: Text(value),
                        ),
                      )
                      .toList(),
            ),
          ),
          SizedBox(height: 12.h),
          AppButton(
            text: '✕ Annuler la demande',
            onPressed: reason == null
                ? null
                : () async {
                    await context.read<MerchantDataController>().annulerDemande(
                      widget.id,
                      reason!,
                    );
                    if (context.mounted) context.go(AppRoutes.demandes);
                  },
            height: 52.h,
          ),
          SizedBox(height: 10.h),
          AppButton(
            text: 'Garder la demande',
            type: AppButtonType.secondary,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    ),
  );
}
