import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:distritour_shared/core/widgets/page_title.dart';
import 'package:distritour_shared/core/widgets/status_badge.dart';
import 'package:distritour_shared/core/services/api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/merchant_state.dart';
import '../../../../models/merchant_models.dart';

Widget merchantPage({
  required String title,
  required String subtitle,
  required List<Widget> children,
}) {
  return SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHeader(variant: AppHeaderVariant.back),
          SizedBox(height: 16.h),
          PageTitle(title: title, subtitle: subtitle),
          SizedBox(height: 14.h),
          ...children,
        ],
      ),
    ),
  );
}

class MerchantStockScreen extends StatelessWidget {
  const MerchantStockScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) {
        final lowStockCount = state.stockItems
            .where(
              (product) =>
                  product.quantite <= product.seuilMinimum &&
                  product.seuilMinimum > 0,
            )
            .length;
        return merchantPage(
          title: 'Mon stock',
          subtitle: 'Anticipez vos prochains besoins.',
          children: [
            if (state.loading && state.stockItems.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (state.error != null && state.stockItems.isEmpty)
              AppCard(child: Text(state.error!))
            else ...[
              AppCard(
                backgroundColor: AppColors.nightBrown,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$lowStockCount produit${lowStockCount == 1 ? '' : 's'} à surveiller',
                      style: AppTextStyles.titleSmall.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      'Préparez votre réapprovisionnement.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              ...state.stockItems.map(
                (p) => Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${p.nom} · ${p.description}',
                                style: AppTextStyles.titleSmall,
                              ),
                              Text(
                                '${p.quantite} unités restantes',
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label:
                              p.quantite <= p.seuilMinimum && p.seuilMinimum > 0
                              ? 'À commander'
                              : 'Stock suffisant',
                          type:
                              p.quantite <= p.seuilMinimum && p.seuilMinimum > 0
                              ? StatusBadgeType.warning
                              : StatusBadgeType.success,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 10.h),
              AppButton(
                text: 'Préparer une demande',
                onPressed: () => context.push(AppRoutes.nouvelleDemande),
              ),
              if (state.stockItems.isEmpty)
                const AppCard(
                  child: Text('Aucun produit enregistré en stock.'),
                ),
            ],
          ],
        );
      },
    );
  }
}

class MerchantAccountMenuScreen extends StatelessWidget {
  const MerchantAccountMenuScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final items = [
      ('Mon profil', AppRoutes.compteProfil),
      ('Historique des commandes', AppRoutes.compteHistorique),
      ('Distributeurs favoris', AppRoutes.compteFavoris),
      ('Évaluer une livraison', AppRoutes.compteEvaluer),
      ('Mes statistiques', AppRoutes.statistiques),
      ('Aide et support', AppRoutes.compteAide),
      ('Paramètres', AppRoutes.compteParametres),
    ];
    return merchantPage(
      title: 'Mon espace',
      subtitle: 'Tout votre compte, au même endroit.',
      children: [
        AppCard(
          backgroundColor: AppColors.nightBrown,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Épicerie El Baraka',
                style: AppTextStyles.titleLarge.copyWith(
                  color: AppColors.white,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Espace commerçant',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),
        ...items.map(
          (item) => Padding(
            padding: EdgeInsets.only(bottom: 6.h),
            child: AppCard(
              onTap: () => context.push(item.$2),
              padding: EdgeInsets.symmetric(horizontal: 14.r, vertical: 8.r),
              child: Row(
                children: [
                  Expanded(
                    child: Text(item.$1, style: AppTextStyles.bodyLarge),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: 12.h),
        AppButton(
          text: 'Se déconnecter',
          type: AppButtonType.outlined,
          icon: Icons.logout,
          onPressed: () =>
              showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Se déconnecter'),
                  content: const Text(
                    'Voulez-vous vraiment vous déconnecter ?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Annuler'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Déconnexion'),
                    ),
                  ],
                ),
              ).then((confirmed) {
                if (confirmed == true && context.mounted) {
                  context.go(AppRoutes.login);
                }
              }),
        ),
      ],
    );
  }
}

class MerchantSettingsScreen extends StatefulWidget {
  const MerchantSettingsScreen({super.key});
  @override
  State<MerchantSettingsScreen> createState() => _MerchantSettingsScreenState();
}

class _MerchantSettingsScreenState extends State<MerchantSettingsScreen> {
  bool suivi = true;
  bool reponses = true;
  bool offres = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('Paramètres'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageTitle(
              title: 'Paramètres',
              subtitle: 'Une expérience adaptée à vos besoins.',
            ),
            SizedBox(height: 14.h),
            Text('Notifications', style: AppTextStyles.titleMedium),
            SizedBox(height: 8.h),
            AppCard(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Suivi des livraisons'),
                    value: suivi,
                    onChanged: (v) => setState(() => suivi = v),
                  ),
                  SwitchListTile(
                    title: const Text('Réponses des distributeurs'),
                    value: reponses,
                    onChanged: (v) => setState(() => reponses = v),
                  ),
                  SwitchListTile(
                    title: const Text('Offres et nouveautés'),
                    value: offres,
                    onChanged: (v) => setState(() => offres = v),
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),
            Text('Préférences générales', style: AppTextStyles.titleMedium),
            SizedBox(height: 8.h),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Langue'),
                    trailing: const Text('Français'),
                  ),
                  ListTile(
                    title: const Text('Localisation'),
                    trailing: const Text('À autoriser'),
                  ),
                  ListTile(
                    title: const Text('Confidentialité'),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                  ListTile(
                    title: const Text('Sécurité du compte'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.compteSupprimer),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            AppButton(
              text: 'Enregistrer mes préférences',
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Préférences enregistrées')),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Vos choix peuvent être modifiés à tout moment.',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MerchantProfileScreen extends StatefulWidget {
  const MerchantProfileScreen({super.key});
  @override
  State<MerchantProfileScreen> createState() => _MerchantProfileScreenState();
}

class _MerchantProfileScreenState extends State<MerchantProfileScreen> {
  final controllers = List.generate(4, (_) => TextEditingController());
  bool initialized = false;
  bool saving = false;

  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MerchantDataController>();
    final profile = state.commercant;
    if (profile != null && !initialized) {
      initialized = true;
      controllers[0].text = profile.nom;
      controllers[1].text = profile.telephone;
      controllers[2].text = profile.adresse;
      controllers[3].text = profile.horaires;
    }
    final labels = [
      'Nom du commerce',
      'Téléphone',
      'Adresse',
      "Horaires d’ouverture",
    ];
    return merchantPage(
      title: 'Mon profil',
      subtitle: 'Informations de votre commerce',
      children: [
        if (state.loading && profile == null)
          const Center(child: CircularProgressIndicator())
        else if (state.error != null && profile == null)
          AppCard(child: Text(state.error!))
        else ...[
          ...labels.asMap().entries.map(
            (e) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: TextField(
                controller: controllers[e.key],
                decoration: InputDecoration(labelText: e.value),
              ),
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Position GPS')),
                    StatusBadge(
                      label: profile == null || profile.adresse.isEmpty
                          ? 'Non renseignée'
                          : 'Configurée',
                      type: profile == null || profile.adresse.isEmpty
                          ? StatusBadgeType.warning
                          : StatusBadgeType.success,
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                Text(
                  profile?.adresse.isNotEmpty == true
                      ? profile!.adresse
                      : 'Ajoutez une adresse dans votre profil.',
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          AppButton(
            text: saving ? 'Enregistrement…' : 'Enregistrer',
            onPressed: saving
                ? null
                : () async {
                    setState(() => saving = true);
                    try {
                      await context
                          .read<MerchantDataController>()
                          .modifierProfil(
                            Commercant(
                              nom: controllers[0].text.trim(),
                              telephone: controllers[1].text.trim(),
                              adresse: controllers[2].text.trim(),
                              horaires: controllers[3].text.trim(),
                            ),
                          );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Profil enregistré')),
                        );
                      }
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
        ],
      ],
    );
  }
}

class MerchantHelpScreen extends StatelessWidget {
  const MerchantHelpScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return merchantPage(
      title: 'Aide et support',
      subtitle: 'Une question ? Je vous guide.',
      children: [
        AppCard(
          backgroundColor: AppColors.nightBrown,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Besoin d'un coup de main ?",
                style: AppTextStyles.titleSmall.copyWith(
                  color: AppColors.white,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Retrouvez les réponses pour vos demandes, vos livraisons et votre compte.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
              ),
              SizedBox(height: 12.h),
              AppButton(
                text: 'Contacter le support',
                type: AppButtonType.light,
                onPressed: () {},
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        Text('Questions fréquentes', style: AppTextStyles.titleMedium),
        SizedBox(height: 8.h),
        _faq(
          'Comment suivre ma livraison ?',
          'Ouvrez Mes demandes, puis Suivre la livraison.',
        ),
        _faq(
          'Comment modifier une demande ?',
          'Consultez la demande et contactez votre distributeur avant son départ.',
        ),
        _faq(
          'Un produit manque à la livraison ?',
          'Signalez le problème depuis la commande concernée pour contacter le support.',
        ),
      ],
    );
  }

  Widget _faq(String question, String answer) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: ExpansionTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: const BorderSide(color: AppColors.border),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(question, style: AppTextStyles.titleSmall),
        children: [
          Padding(
            padding: EdgeInsets.all(14.r),
            child: Text(answer, style: AppTextStyles.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class MerchantFavoritesScreen extends StatefulWidget {
  const MerchantFavoritesScreen({super.key});
  @override
  State<MerchantFavoritesScreen> createState() =>
      _MerchantFavoritesScreenState();
}

class _MerchantFavoritesScreenState extends State<MerchantFavoritesScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) => merchantPage(
        title: 'Mes distributeurs favoris',
        subtitle: 'Retrouvez vos partenaires de confiance.',
        children: [
          AppCard(
            backgroundColor: AppColors.nightBrown,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Votre réseau, à portée de main',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  '${state.distributeursItems.length} distributeurs enregistrés',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          ...state.distributeursItems.map(
            (d) => Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.nom, style: AppTextStyles.titleSmall),
                          Text(d.specialite, style: AppTextStyles.bodySmall),
                          Text(
                            '★ ${d.note} / 5 · ${d.avis} avis',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (state.distributeursItems.isEmpty)
            const AppCard(child: Text('Aucun distributeur favori enregistré.')),
          AppButton(
            text: 'Préparer une demande',
            type: AppButtonType.outlined,
            onPressed: () => context.push(AppRoutes.nouvelleDemande),
          ),
          SizedBox(height: 10.h),
          if (state.error != null) Text(state.error!),
        ],
      ),
    );
  }
}

class MerchantEvaluationScreen extends StatefulWidget {
  const MerchantEvaluationScreen({super.key, this.requestId});
  final String? requestId;
  @override
  State<MerchantEvaluationScreen> createState() =>
      _MerchantEvaluationScreenState();
}

class _MerchantEvaluationScreenState extends State<MerchantEvaluationScreen> {
  int rating = 5;
  bool saving = false;
  final comment = TextEditingController();
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) {
        final eligible = state.demandesItems
            .where(
              (demande) =>
                  demande.statut == StatutDemande.livree &&
                  !demande.evaluated &&
                  (widget.requestId == null || demande.id == widget.requestId),
            )
            .toList();
        final demande = eligible.isEmpty ? null : eligible.first;
        return merchantPage(
          title: 'Votre avis compte',
          subtitle: 'Comment s’est passée votre livraison ?',
          children: [
            if (demande == null)
              const AppCard(
                child: Text('Aucune livraison terminée ne peut être évaluée.'),
              )
            else ...[
              AppCard(
                backgroundColor: AppColors.nightBrown,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      demande.titre,
                      style: AppTextStyles.titleSmall.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    Text(
                      '${demande.date} · ${demande.lignes.length} produit${demande.lignes.length == 1 ? '' : 's'}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'Évaluez votre distributeur',
                style: AppTextStyles.titleMedium,
              ),
              SizedBox(height: 10.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    onPressed: () => setState(() => rating = i + 1),
                    icon: Icon(
                      i < rating ? Icons.star : Icons.star_border,
                      color: AppColors.orange,
                      size: 38.r,
                    ),
                  ),
                ),
              ),
              Text(
                '$rating / 5 · ${rating >= 4
                    ? 'Très satisfait'
                    : rating >= 3
                    ? 'Satisfait'
                    : 'À améliorer'}',
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: comment,
                maxLength: 300,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Un commentaire ? (facultatif)',
                  hintText: 'Qu’avez-vous apprécié ? Que peut-on améliorer ?',
                ),
              ),
              SizedBox(height: 16.h),
              AppButton(
                text: saving ? 'Envoi…' : 'Envoyer mon avis',
                onPressed: saving
                    ? null
                    : () async {
                        setState(() => saving = true);
                        try {
                          await Api.evaluer(
                            int.parse(demande.id),
                            rating,
                            commentaire: comment.text.trim(),
                          );
                          await state.load();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Votre avis a été envoyé'),
                              ),
                            );
                            context.pop();
                          }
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
            ],
            SizedBox(height: 8.h),
            const Text(
              'Votre retour aide les commerces à choisir leurs partenaires.',
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }
}

class MerchantHistoryScreen extends StatelessWidget {
  const MerchantHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) => merchantPage(
        title: 'Historique des commandes',
        subtitle: 'Vos demandes du premier au dernier colis.',
        children: [
          if (state.loading && state.demandesItems.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (state.error != null && state.demandesItems.isEmpty)
            AppCard(child: Text(state.error!))
          else if (state.demandesItems.isEmpty)
            const AppCard(child: Text('Aucune demande dans votre historique.')),
          ...state.demandesItems.map((demande) {
            final route = demande.statut == StatutDemande.enCours
                ? '/demandes/${demande.id}/suivi'
                : demande.statut == StatutDemande.livree && !demande.evaluated
                ? AppRoutes.compteEvaluer
                : '/demandes/${demande.id}';
            final action = demande.statut == StatutDemande.enCours
                ? 'Suivre la livraison →'
                : demande.statut == StatutDemande.livree && !demande.evaluated
                ? 'Évaluer cette livraison →'
                : 'Voir ma demande →';
            return _history(
              context,
              demande.titre,
              '${demande.lignes.length} produit${demande.lignes.length == 1 ? '' : 's'} · ${demande.date}',
              action,
              route,
              extra:
                  demande.statut == StatutDemande.livree && !demande.evaluated
                  ? demande.id
                  : null,
            );
          }),
        ],
      ),
    );
  }

  Widget _history(
    BuildContext context,
    String title,
    String subtitle,
    String action,
    String route, {
    Object? extra,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.titleSmall),
            SizedBox(height: 5.h),
            Text(subtitle, style: AppTextStyles.bodySmall),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push(route, extra: extra),
                child: Text(action),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MerchantNotificationsScreen extends StatelessWidget {
  const MerchantNotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) => merchantPage(
        title: 'Notifications',
        subtitle: 'Les dernières nouvelles de votre activité.',
        children: [
          if (state.loading && state.notificationsItems.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (state.error != null && state.notificationsItems.isEmpty)
            AppCard(child: Text(state.error!))
          else if (state.notificationsItems.isEmpty)
            const AppCard(child: Text('Aucune notification pour le moment.')),
          ...state.notificationsItems.asMap().entries.map((entry) {
            final n = entry.value;
            return Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: AppCard(
                onTap: n.lue
                    ? null
                    : () async {
                        try {
                          await state.marquerNotificationLue(n.id);
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text('$error')));
                          }
                        }
                      },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.titre, style: AppTextStyles.titleSmall),
                    SizedBox(height: 5.h),
                    Text(n.message, style: AppTextStyles.bodySmall),
                    SizedBox(height: 6.h),
                    Text(
                      '${n.date}${n.lue ? ' · Lue' : ' · Non lue'}',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          SizedBox(height: 10.h),
          AppButton(
            text: 'Retour à l’accueil',
            type: AppButtonType.secondary,
            onPressed: () => context.go(AppRoutes.accueil),
          ),
        ],
      ),
    );
  }
}

class MerchantStatisticsScreen extends StatelessWidget {
  const MerchantStatisticsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Consumer<MerchantDataController>(
      builder: (context, state, _) {
        final total = state.demandesItems.length;
        final delivered = state.demandesItems
            .where((d) => d.statut == StatutDemande.livree)
            .length;
        final active = state.demandesItems
            .where(
              (d) =>
                  d.statut == StatutDemande.acceptee ||
                  d.statut == StatutDemande.enCours,
            )
            .length;
        final cancelled = state.demandesItems
            .where(
              (d) =>
                  d.statut == StatutDemande.annulee ||
                  d.statut == StatutDemande.expiree,
            )
            .length;
        return merchantPage(
          title: 'Mes statistiques',
          subtitle: 'Bilan de vos demandes',
          children: [
            if (state.loading && total == 0)
              const Center(child: CircularProgressIndicator())
            else if (state.error != null && total == 0)
              AppCard(child: Text(state.error!))
            else ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10.h,
                crossAxisSpacing: 10.w,
                childAspectRatio: 1.45,
                children: [
                  _stat('Demandes envoyées', '$total'),
                  _stat('Livrées', '$delivered'),
                  _stat('En cours', '$active'),
                  _stat('Annulées / expirées', '$cancelled'),
                ],
              ),
              if (total == 0)
                const AppCard(child: Text('Aucune donnée à afficher.')),
            ],
          ],
        );
      },
    );
  }

  Widget _stat(String label, String value) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(value, style: AppTextStyles.titleLarge),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    ),
  );
}

class MerchantDeleteAccountScreen extends StatefulWidget {
  const MerchantDeleteAccountScreen({super.key});
  @override
  State<MerchantDeleteAccountScreen> createState() =>
      _MerchantDeleteAccountScreenState();
}

class _MerchantDeleteAccountScreenState
    extends State<MerchantDeleteAccountScreen> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StatefulBuilder(
      builder: (context, setInner) => merchantPage(
        title: 'Supprimer mon compte',
        subtitle: 'Cette action est définitive.',
        children: [
          AppCard(
            backgroundColor: AppColors.redLight,
            child: const Text(
              'Vos données personnelles (identité, position) seront supprimées. Vos demandes en cours seront annulées.',
              style: TextStyle(color: AppColors.red),
            ),
          ),
          SizedBox(height: 14.h),
          const Text('✕ Historique et évaluations effacés'),
          SizedBox(height: 8.h),
          const Text('✕ Stock et produits supprimés'),
          SizedBox(height: 8.h),
          const Text('✕ Impossible de récupérer le compte'),
          SizedBox(height: 14.h),
          TextField(
            controller: controller,
            onChanged: (_) => setInner(() {}),
            decoration: const InputDecoration(
              hintText: 'Tapez SUPPRIMER pour confirmer',
            ),
          ),
          SizedBox(height: 16.h),
          AppButton(
            text: 'Supprimer définitivement',
            onPressed: controller.text == 'SUPPRIMER'
                ? () async {
                    await context
                        .read<MerchantDataController>()
                        .profil
                        .modifierProfil(
                          const Commercant(
                            nom: '',
                            telephone: '',
                            adresse: '',
                            horaires: '',
                          ),
                        );
                    if (context.mounted) context.go(AppRoutes.login);
                  }
                : null,
          ),
          SizedBox(height: 10.h),
          AppButton(
            text: 'Annuler',
            type: AppButtonType.secondary,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}
