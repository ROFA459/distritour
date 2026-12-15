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

String _merchantStatusLabel(StatutDemande status) => switch (status) {
  StatutDemande.enAttente => 'En attente',
  StatutDemande.acceptee => 'Acceptée',
  StatutDemande.enCours => 'En cours',
  StatutDemande.livree => 'Livrée',
  StatutDemande.annulee => 'Annulée',
  StatutDemande.expiree => 'Expirée',
};

StatusBadgeType _merchantStatusType(StatutDemande status) => switch (status) {
  StatutDemande.enAttente => StatusBadgeType.warning,
  StatutDemande.acceptee || StatutDemande.enCours => StatusBadgeType.peach,
  StatutDemande.livree => StatusBadgeType.success,
  StatutDemande.annulee || StatutDemande.expiree => StatusBadgeType.warning,
};

void _openMerchantRequest(BuildContext context, Demande demande) {
  if (demande.statut == StatutDemande.enCours) {
    context.push('/demandes/${demande.id}/suivi');
  } else if (demande.statut == StatutDemande.livree && !demande.evaluated) {
    context.push(AppRoutes.compteEvaluer, extra: demande.id);
  } else {
    context.push('/demandes/${demande.id}');
  }
}

class MerchantOrangeHomeScreen extends StatelessWidget {
  const MerchantOrangeHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) {
        final activeRequests = state.demandesItems
            .where(
              (d) =>
                  d.statut == StatutDemande.acceptee ||
                  d.statut == StatutDemande.enCours,
            )
            .toList();
        final currentRequest = activeRequests.isEmpty
            ? null
            : activeRequests.first;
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
                    'Bonjour${state.commercant?.nom.isNotEmpty == true ? ', ${state.commercant!.nom}' : ''}',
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
                  if (currentRequest != null)
                    AppCard(
                      backgroundColor: AppColors.nightBrown,
                      onTap: () =>
                          _openMerchantRequest(context, currentRequest),
                      padding: EdgeInsets.all(16.r),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_merchantStatusLabel(currentRequest.statut)} · ${currentRequest.titre}',
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                          SizedBox(height: 6.h),
                          Text(
                            '${currentRequest.lignes.length} produit${currentRequest.lignes.length == 1 ? '' : 's'} · ${currentRequest.date}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            'Consulter le suivi de la demande',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (state.loading)
                    const Center(child: CircularProgressIndicator())
                  else if (state.error != null)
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
                  else
                    const AppCard(
                      child: Text('Aucune livraison acceptée ou en cours.'),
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
                            onTap: () => _openMerchantRequest(context, d),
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
                                        '${d.date} · ${d.lignes.length} produit${d.lignes.length == 1 ? '' : 's'}',
                                        style: AppTextStyles.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge(
                                  label: _merchantStatusLabel(d.statut),
                                  type: _merchantStatusType(d.statut),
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
        final activeCount = all
            .where(
              (d) =>
                  d.statut == StatutDemande.acceptee ||
                  d.statut == StatutDemande.enCours,
            )
            .length;
        final deliveredCount = all
            .where((d) => d.statut == StatutDemande.livree)
            .length;
        final items = filter == 'Toutes'
            ? all
            : filter == 'En cours'
            ? all
                  .where(
                    (d) =>
                        d.statut == StatutDemande.acceptee ||
                        d.statut == StatutDemande.enCours,
                  )
                  .toList()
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
                  children:
                      [
                        ('Toutes', all.length),
                        ('En cours', activeCount),
                        ('Livrées', deliveredCount),
                      ].map((item) {
                        final name = item.$1;
                        final selected = filter == name;
                        return ChoiceChip(
                          label: Text('$name · ${item.$2}'),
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
                  AppCard(
                    child: Text(
                      filter == 'Toutes'
                          ? 'Vous n’avez pas encore envoyé de demande.'
                          : 'Aucune demande dans cette catégorie.',
                    ),
                  ),
                ...items.map(
                  (d) => Padding(
                    padding: EdgeInsets.only(bottom: 12.h),
                    child: AppCard(
                      onTap: () => _openMerchantRequest(context, d),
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
                                label: _merchantStatusLabel(d.statut),
                                type: _merchantStatusType(d.statut),
                              ),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            '${d.date} · ${d.lignes.length} produit${d.lignes.length == 1 ? '' : 's'}',
                            style: AppTextStyles.bodySmall,
                          ),
                          SizedBox(height: 12.h),
                          AppButton(
                            text: d.statut == StatutDemande.enCours
                                ? 'Suivre la livraison →'
                                : d.statut == StatutDemande.enAttente ||
                                      d.statut == StatutDemande.acceptee
                                ? 'Voir ma demande →'
                                : d.statut == StatutDemande.livree &&
                                      !d.evaluated
                                ? 'Évaluer cette livraison →'
                                : 'Voir le détail →',
                            type: d.statut == StatutDemande.enAttente
                                ? AppButtonType.secondary
                                : d.statut == StatutDemande.livree
                                ? AppButtonType.outlined
                                : AppButtonType.primary,
                            height: 46.h,
                            onPressed: () => _openMerchantRequest(context, d),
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
  /// Quantity asked per catalogue product id.
  final Map<String, int> quantities = {};

  /// The chosen products, so the request can name their distributor.
  final Map<String, ProduitCatalogue> produits = {};
  String livraison = 'Aujourd’hui';
  bool envoi = false;

  /// A request goes to a single distributor: the first product fixes it.
  ProduitCatalogue? get distributeur =>
      produits.isEmpty ? null : produits.values.first;

  int disponible(ProduitCatalogue produit) =>
      context.read<MerchantDataController>().produitCatalogue(produit.id)?.disponible ??
      produit.disponible;

  Widget stepper(ProduitCatalogue produit) {
    final value = quantities[produit.id] ?? 0;
    final maximum = disponible(produit);
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(produit.nom, style: AppTextStyles.titleSmall),
                Text(produit.sousTitre, style: AppTextStyles.bodySmall),
                SizedBox(height: 2.h),
                Text(
                  '$maximum ${produit.unite.isEmpty ? 'unités' : produit.unite}(s) disponibles',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Retirer',
                onPressed: () => setState(() {
                  if (value <= 1) {
                    quantities.remove(produit.id);
                    produits.remove(produit.id);
                  } else {
                    quantities[produit.id] = value - 1;
                  }
                }),
                icon: const Icon(Icons.remove),
              ),
              Text('$value', style: AppTextStyles.titleSmall),
              IconButton(
                tooltip: 'Ajouter',
                onPressed: value >= maximum
                    ? null
                    : () => setState(() => quantities[produit.id] = value + 1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _ajouter(ProduitCatalogue produit) {
    final actuel = distributeur;
    if (actuel != null && actuel.distributeurId != produit.distributeurId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Une demande s’adresse à un seul distributeur. '
            'Envoyez celle de ${actuel.distributeurNom} avant de commander chez ${produit.distributeurNom}.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() {
      produits[produit.id] = produit;
      quantities.putIfAbsent(produit.id, () => 1);
    });
  }

  Future<void> _envoyer(MerchantDataController state) async {
    setState(() => envoi = true);
    try {
      await state.creerDemande(
        Demande(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          titre: produits.values.map((produit) => produit.nom).join(', '),
          date: livraison,
          statut: StatutDemande.enAttente,
          distributeurId: distributeur?.distributeurId,
          lignes: [
            for (final entry in quantities.entries)
              if (entry.value > 0)
                LigneDemande(
                  produit: Produit(
                    id: entry.key,
                    nom: produits[entry.key]!.nom,
                    description: produits[entry.key]!.unite,
                    quantite: entry.value,
                  ),
                  quantite: entry.value,
                ),
          ],
          isUrgent: livraison == 'Aujourd’hui',
          urgency: livraison == 'Aujourd’hui' ? 'aujourdhui' : '48h',
        ),
      );
      if (!mounted) return;
      context.push(AppRoutes.demandeEnvoyee);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$error'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = quantities.values.fold<int>(0, (a, b) => a + b);
    final state = context.watch<MerchantDataController>();
    final merchant = state.commercant;
    final vendeur = distributeur;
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
            if (produits.isEmpty)
              const AppCard(
                child: Text(
                  'Choisissez les produits dans le catalogue de vos distributeurs.',
                ),
              ),
            ...produits.values.map(
              (produit) => Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: stepper(produit),
              ),
            ),
            SizedBox(height: 10.h),
            TextButton(
              onPressed: () async {
                final produit = await context.push<ProduitCatalogue>(
                  AppRoutes.ajouterProduit,
                );
                if (!context.mounted || produit == null) return;
                _ajouter(produit);
              },
              child: const Text('+ Ajouter un produit'),
            ),
            SizedBox(height: 12.h),
            Text('Votre livraison', style: AppTextStyles.titleMedium),
            SizedBox(height: 10.h),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    merchant?.nom.isNotEmpty == true
                        ? merchant!.nom
                        : 'Commerce',
                    style: AppTextStyles.titleSmall,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    merchant?.adresse.isNotEmpty == true
                        ? merchant!.adresse
                        : 'Adresse non renseignée dans votre profil.',
                  ),
                  if (vendeur != null) ...[
                    SizedBox(height: 8.h),
                    Text(
                      'Distributeur : ${vendeur.distributeurNom}'
                      '${vendeur.distanceKm == null ? '' : ' · ${vendeur.distanceKm!.toStringAsFixed(1)} km'}',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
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
              text: envoi ? 'Envoi…' : 'Envoyer ma demande',
              isLoading: envoi,
              onPressed: count == 0 || envoi ? null : () => _envoyer(state),
            ),
            SizedBox(height: 8.h),
            Text(
              vendeur == null
                  ? 'Le distributeur confirmera les disponibilités.'
                  : '${vendeur.distributeurNom} réservera ces quantités en acceptant.',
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
  void initState() {
    super.initState();
    // the published products, and their availability, are read at each opening
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MerchantDataController>().chargerCatalogue();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MerchantDataController>();
    final terme = search.trim().toLowerCase();
    final filtered = state.catalogueItems
        .where(
          (produit) =>
              produit.nom.toLowerCase().contains(terme) ||
              produit.distributeurNom.toLowerCase().contains(terme),
        )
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
            Text(
              'Catalogue des distributeurs',
              style: AppTextStyles.titleMedium,
            ),
            SizedBox(height: 10.h),
            if (state.catalogueLoading && state.catalogueItems.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (state.catalogueError != null && state.catalogueItems.isEmpty)
              AppCard(
                child: Column(
                  children: [
                    Text(state.catalogueError!),
                    TextButton(
                      onPressed: state.chargerCatalogue,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              )
            else if (filtered.isEmpty)
              const AppCard(
                child: Text(
                  'Aucun produit publié pour le moment. Revenez après la mise à jour '
                  'du stock de vos distributeurs.',
                ),
              ),
            ...filtered.map(
              (produit) => Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(produit.nom, style: AppTextStyles.titleSmall),
                            Text(
                              produit.sousTitre,
                              style: AppTextStyles.bodySmall,
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              '${produit.distributeurNom}'
                              '${produit.distanceKm == null ? '' : ' · ${produit.distanceKm!.toStringAsFixed(1)} km'}',
                              style: AppTextStyles.caption,
                            ),
                            Text(
                              produit.enRupture
                                  ? 'En rupture chez ce distributeur'
                                  : '${produit.disponible} disponibles',
                              style: AppTextStyles.caption.copyWith(
                                color: produit.enRupture
                                    ? AppColors.error
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: produit.enRupture
                            ? 'Indisponible'
                            : 'Ajouter à ma demande',
                        onPressed: produit.enRupture
                            ? null
                            : () => context.pop(produit),
                        icon: Icon(
                          Icons.add_circle,
                          color: produit.enRupture
                              ? AppColors.textSecondary
                              : AppColors.orange,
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
  Widget build(BuildContext context) => Consumer<MerchantDataController>(
    builder: (context, state, _) {
      final demande = state.derniereDemande;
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
              if (demande != null) ...[
                SizedBox(height: 16.h),
                Text('Récapitulatif', style: AppTextStyles.titleMedium),
                SizedBox(height: 8.h),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in demande.lignes)
                        Padding(
                          padding: EdgeInsets.only(bottom: 6.h),
                          child: Text(
                            '${line.produit.nom} · ${line.quantite} '
                            '${line.produit.description.isEmpty ? 'unités' : line.produit.description}(s)',
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
                AppCard(
                  child: Text(
                    'Urgence : ${demande.urgency}\n'
                    'Commerce : ${demande.commerce}'
                    '${demande.distributeurId == null ? '' : '\nLe distributeur réservera ces quantités en acceptant.'}',
                  ),
                ),
              ],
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
    },
  );
}

class MerchantDeliveryDetailScreen extends StatelessWidget {
  const MerchantDeliveryDetailScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => Consumer<MerchantDataController>(
    builder: (context, state, _) {
      Demande? demande;
      for (final item in state.demandesItems) {
        if (item.id == id) {
          demande = item;
          break;
        }
      }
      if (demande == null) {
        return SafeArea(
          child: Center(
            child: state.loading
                ? const CircularProgressIndicator()
                : const Text('Demande introuvable.'),
          ),
        );
      }
      final current = demande;
      final inProgress = current.statut == StatutDemande.enCours;
      final delivered = current.statut == StatutDemande.livree;
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(variant: AppHeaderVariant.menu),
              SizedBox(height: 16.h),
              PageTitle(
                title: 'Votre livraison',
                subtitle:
                    '${current.titre} · ${_merchantStatusLabel(current.statut)}',
              ),
              SizedBox(height: 14.h),
              AppCard(
                backgroundColor: AppColors.nightBrown,
                onTap: current.distributeurNom.isEmpty
                    ? null
                    : () => context.push('/demandes/$id/distributeur'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      current.distributeurNom.isEmpty
                          ? _merchantStatusLabel(current.statut)
                          : 'Distributeur : ${current.distributeurNom}',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      inProgress
                          ? 'La livraison est en cours.'
                          : delivered
                          ? 'La demande a été livrée.'
                          : 'Votre demande a été acceptée.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.white,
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
                'La demande a été transmise au distributeur.',
                true,
              ),
              _trackingStep(
                '2',
                'Livraison en cours',
                inProgress || delivered
                    ? 'La livraison a commencé.'
                    : 'En attente du début de la tournée.',
                inProgress || delivered,
              ),
              _trackingStep(
                '3',
                'Réception au magasin',
                delivered ? 'Livraison terminée.' : 'En attente de livraison.',
                delivered,
              ),
              SizedBox(height: 14.h),
              Text('Produits', style: AppTextStyles.titleMedium),
              SizedBox(height: 8.h),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in current.lignes)
                      Padding(
                        padding: EdgeInsets.only(bottom: 6.h),
                        child: Text(
                          '${line.produit.nom} · ${line.quantite} '
                          '${line.produit.description.isEmpty ? 'unités' : line.produit.description}(s)',
                        ),
                      ),
                    if (current.commerceAdresse.isNotEmpty) ...[
                      SizedBox(height: 8.h),
                      Text('Livraison à ${current.commerceAdresse}'),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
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
  Widget build(BuildContext context) => Consumer<MerchantDataController>(
    builder: (context, state, _) {
      Demande? demande;
      for (final item in state.demandesItems) {
        if (item.id == id) {
          demande = item;
          break;
        }
      }
      if (demande == null) {
        return SafeArea(
          child: Center(
            child: state.loading
                ? const CircularProgressIndicator()
                : const Text('Demande introuvable.'),
          ),
        );
      }
      final phone = demande.distributeurTelephone;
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
                title: 'Votre distributeur',
                subtitle: 'Coordonnées communiquées par le distributeur',
              ),
              SizedBox(height: 14.h),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      demande.distributeurNom.isEmpty
                          ? 'Nom non renseigné'
                          : demande.distributeurNom,
                      style: AppTextStyles.titleLarge,
                    ),
                    if (demande.distributeurVehicule.isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Text(demande.distributeurVehicule),
                    ],
                    SizedBox(height: 6.h),
                    Text(phone.isEmpty ? 'Téléphone non disponible' : phone),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
              AppButton(
                text: 'Appeler',
                icon: Icons.phone,
                onPressed: phone.isEmpty
                    ? null
                    : () async {
                        final normalized = phone.replaceAll(RegExp(r'\s+'), '');
                        final uri = Uri(scheme: 'tel', path: normalized);
                        if (!await canLaunchUrl(uri)) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Impossible d’ouvrir l’application téléphone.',
                                ),
                              ),
                            );
                          }
                          return;
                        }
                        await launchUrl(uri);
                      },
              ),
              SizedBox(height: 10.h),
              AppButton(
                text: 'Copier le numéro',
                type: AppButtonType.secondary,
                icon: Icons.copy,
                onPressed: phone.isEmpty
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: phone));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Numéro copié')),
                          );
                        }
                      },
              ),
              SizedBox(height: 12.h),
              const AppCard(
                backgroundColor: AppColors.yellow,
                child: Text(
                  'Les coordonnées sont affichées uniquement lorsque le distributeur a accepté votre demande.',
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class MerchantDetailRequestScreen extends StatelessWidget {
  const MerchantDetailRequestScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => Consumer<MerchantDataController>(
    builder: (context, state, _) {
      Demande? demande;
      for (final item in state.demandesItems) {
        if (item.id == id) {
          demande = item;
          break;
        }
      }
      if (demande == null) {
        return SafeArea(
          child: Center(
            child: state.loading
                ? const CircularProgressIndicator()
                : const Text('Demande introuvable.'),
          ),
        );
      }
      final current = demande;
      final canCancel =
          current.statut == StatutDemande.enAttente ||
          current.statut == StatutDemande.acceptee ||
          current.statut == StatutDemande.enCours;
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(variant: AppHeaderVariant.back),
              SizedBox(height: 16.h),
              PageTitle(
                title: 'Détail de la demande',
                subtitle: '${current.titre} · ${current.date}',
              ),
              SizedBox(height: 14.h),
              AppCard(
                backgroundColor: AppColors.yellow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _merchantStatusLabel(current.statut),
                      style: AppTextStyles.titleSmall,
                    ),
                    if (current.remark.isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Text(current.remark),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Produits demandés', style: AppTextStyles.titleSmall),
                    SizedBox(height: 8.h),
                    for (final line in current.lignes)
                      Padding(
                        padding: EdgeInsets.only(bottom: 6.h),
                        child: Text(
                          '${line.produit.nom} · ${line.quantite} '
                          '${line.produit.description.isEmpty ? 'unités' : line.produit.description}(s)',
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Urgence : ${current.urgency}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (current.commerce.isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Text(current.commerce),
                    ],
                    if (current.commerceAdresse.isNotEmpty)
                      Text(current.commerceAdresse),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              if (current.statut == StatutDemande.enCours)
                AppButton(
                  text: 'Suivre la livraison',
                  onPressed: () => context.push('/demandes/$id/suivi'),
                ),
              if (current.distributeurNom.isNotEmpty)
                AppButton(
                  text: 'Coordonnées du distributeur',
                  type: AppButtonType.secondary,
                  onPressed: () => context.push('/demandes/$id/distributeur'),
                ),
              if (current.statut == StatutDemande.enAttente)
                AppButton(
                  text: 'Modifier la demande',
                  onPressed: () => context.push('/demandes/$id/modifier'),
                ),
              if (canCancel)
                AppButton(
                  text: 'Annuler la demande',
                  type: AppButtonType.secondary,
                  onPressed: () => context.push('/demandes/$id/annuler'),
                ),
              if (current.statut == StatutDemande.livree && !current.evaluated)
                AppButton(
                  text: 'Évaluer cette livraison',
                  onPressed: () =>
                      context.push(AppRoutes.compteEvaluer, extra: current.id),
                ),
              SizedBox(height: 10.h),
              AppButton(
                text: 'Contacter le support',
                type: AppButtonType.outlined,
                onPressed: () => context.push(AppRoutes.compteAide),
              ),
            ],
          ),
        ),
      );
    },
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
  final List<LigneDemande> lignes = [];
  String urgency = 'aucune';
  final remark = TextEditingController();
  bool initialized = false;
  bool saving = false;

  @override
  void dispose() {
    remark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Consumer<MerchantDataController>(
    builder: (context, state, _) {
      Demande? demande;
      for (final item in state.demandesItems) {
        if (item.id == widget.id) {
          demande = item;
          break;
        }
      }
      if (demande != null && !initialized) {
        initialized = true;
        urgency = demande.urgency;
        remark.text = demande.remark;
        lignes.addAll(
          demande.lignes.map(
            (line) =>
                LigneDemande(produit: line.produit, quantite: line.quantite),
          ),
        );
      }
      if (demande == null) {
        return SafeArea(
          child: Center(
            child: state.loading
                ? const CircularProgressIndicator()
                : const Text('Demande introuvable.'),
          ),
        );
      }
      if (demande.statut != StatutDemande.enAttente) {
        return SafeArea(
          child: Center(
            child: Text(
              'Cette demande ne peut plus être modifiée (${demande.statut.name}).',
            ),
          ),
        );
      }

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
                title: 'Modifier la demande',
                subtitle: "Possible tant qu'elle est en attente",
              ),
              SizedBox(height: 14.h),
              ...lignes.map(
                (line) => Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${line.produit.nom} · ${line.produit.description}',
                          ),
                        ),
                        IconButton(
                          onPressed: line.quantite <= 1
                              ? null
                              : () => setState(() => line.quantite--),
                          icon: const Icon(Icons.remove),
                        ),
                        Text('${line.quantite}'),
                        IconButton(
                          onPressed: () => setState(() => line.quantite++),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Text('Livraison', style: AppTextStyles.titleMedium),
              SizedBox(height: 8.h),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'aujourdhui',
                    label: Text('Aujourd’hui'),
                  ),
                  ButtonSegment(value: '48h', label: Text('Sous 48 h')),
                  ButtonSegment(value: 'aucune', label: Text('Sans urgence')),
                ],
                selected: {urgency},
                onSelectionChanged: (v) => setState(() => urgency = v.first),
              ),
              SizedBox(height: 14.h),
              TextField(
                controller: remark,
                maxLength: 300,
                decoration: const InputDecoration(labelText: 'Remarque'),
              ),
              SizedBox(height: 16.h),
              AppButton(
                text: saving
                    ? 'Enregistrement…'
                    : 'Enregistrer les modifications',
                onPressed: saving
                    ? null
                    : () async {
                        setState(() => saving = true);
                        try {
                          await state.modifierDemande(
                            demande!.copyWith(
                              lignes: lignes,
                              urgency: urgency,
                              remark: remark.text.trim(),
                            ),
                          );
                          if (context.mounted) context.pop();
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text('$error')));
                          }
                        } finally {
                          if (mounted) setState(() => saving = false);
                        }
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
    },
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
