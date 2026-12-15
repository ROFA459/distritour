import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:distritour_shared/core/widgets/page_title.dart';
import 'package:distritour_shared/core/widgets/status_badge.dart';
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
        final produitsASurveiller = state.stockItems
            .where((product) => product.quantite < 5)
            .length;
        return merchantPage(
          title: 'Mon stock',
          subtitle: 'Anticipez vos prochains besoins.',
          children: [
            AppCard(
              backgroundColor: AppColors.nightBrown,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$produitsASurveiller produits à surveiller',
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
                        label: p.quantite < 5
                            ? 'À commander'
                            : 'Stock suffisant',
                        type: p.quantite < 5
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
  @override
  void initState() {
    super.initState();
    controllers[0].text = 'Épicerie El Baraka';
    controllers[1].text = '0555 12 34 56';
    controllers[2].text = '12 rue des Frères Amrani, Bouira';
    controllers[3].text = '08:00 – 20:00';
  }

  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                  StatusBadge(label: '± 12 m', type: StatusBadgeType.success),
                ],
              ),
              SizedBox(height: 8.h),
              const Text('Actualisée il y a 2 min · 36.3749, 3.9020'),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        AppButton(
          text: 'Enregistrer',
          onPressed: () => ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Profil enregistré'))),
        ),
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
  final ids = {'1', '2'};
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
                  '${ids.length} distributeurs enregistrés',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          ...state.distributeursItems
              .where((d) => ids.contains(d.id))
              .map(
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
                              Text(
                                d.specialite,
                                style: AppTextStyles.bodySmall,
                              ),
                              Text(
                                '★ ${d.note} / 5 · ${d.avis} avis',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => ids.remove(d.id)),
                          icon: const Icon(Icons.star, color: AppColors.orange),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          AppButton(
            text: 'Préparer une demande',
            type: AppButtonType.outlined,
            onPressed: () => context.push(AppRoutes.nouvelleDemande),
          ),
          SizedBox(height: 10.h),
          const Text(
            'Enregistrez un distributeur depuis sa fiche pour le retrouver ici.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class MerchantEvaluationScreen extends StatefulWidget {
  const MerchantEvaluationScreen({super.key});
  @override
  State<MerchantEvaluationScreen> createState() =>
      _MerchantEvaluationScreenState();
}

class _MerchantEvaluationScreenState extends State<MerchantEvaluationScreen> {
  int rating = 4;
  final comment = TextEditingController();
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return merchantPage(
      title: 'Votre avis compte',
      subtitle: 'Comment s’est passée votre livraison ?',
      children: [
        AppCard(
          backgroundColor: AppColors.nightBrown,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Farine, levure',
                style: AppTextStyles.titleSmall.copyWith(
                  color: AppColors.white,
                ),
              ),
              Text(
                'Livrée hier · 2 produits',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
              ),
              Text(
                'Épicerie El Baraka',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.white),
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        Text('Évaluez votre distributeur', style: AppTextStyles.titleMedium),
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
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Un commentaire ? (facultatif)',
            hintText: 'Qu’avez-vous apprécié ? Que peut-on améliorer ?',
          ),
        ),
        SizedBox(height: 16.h),
        AppButton(
          text: 'Envoyer mon avis',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Votre avis a été envoyé')),
          ),
        ),
        SizedBox(height: 8.h),
        const Text(
          'Votre retour aide les commerces à choisir leurs partenaires.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class MerchantHistoryScreen extends StatelessWidget {
  const MerchantHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return merchantPage(
      title: 'Historique des commandes',
      subtitle: 'Vos demandes, du premier au dernier colis.',
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'Toutes', label: Text('Toutes · 3')),
            ButtonSegment(value: 'Novembre', label: Text('Novembre 2026')),
          ],
          selected: const {'Toutes'},
          onSelectionChanged: (_) {},
        ),
        SizedBox(height: 12.h),
        _history(
          context,
          'Lait, huile, sucre',
          '3 produits · Livraison aujourd’hui',
          'Suivre la livraison →',
          '/demandes/1/suivi',
        ),
        _history(
          context,
          'Eau minérale',
          '1 produit · Livraison sous 48 h',
          'Voir ma demande →',
          '/demandes/2',
        ),
        _history(
          context,
          'Farine, levure',
          '2 produits · Livraison terminée',
          'Évaluer cette livraison →',
          AppRoutes.compteEvaluer,
        ),
      ],
    );
  }

  Widget _history(
    BuildContext context,
    String title,
    String subtitle,
    String action,
    String route,
  ) {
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
                onPressed: () => context.push(route),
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
          Text('Aujourd’hui', style: AppTextStyles.titleMedium),
          SizedBox(height: 8.h),
          ...state.notificationsItems.asMap().entries.map((entry) {
            final n = entry.value;
            final route = entry.key == 0
                ? '/demandes/1/suivi'
                : entry.key == 1
                ? '/demandes/2'
                : AppRoutes.compteEvaluer;
            return Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: AppCard(
                onTap: () => context.push(route),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.titre, style: AppTextStyles.titleSmall),
                    SizedBox(height: 5.h),
                    Text(n.message, style: AppTextStyles.bodySmall),
                    SizedBox(height: 6.h),
                    Text(
                      n.date,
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
    return merchantPage(
      title: 'Mes statistiques',
      subtitle: 'Ce mois-ci',
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10.h,
          crossAxisSpacing: 10.w,
          childAspectRatio: 1.45,
          children: [
            _stat('Demandes envoyées', '18'),
            _stat('Livrées', '16'),
            _stat('Délai moyen', '3 h 20'),
            _stat('Distributeurs', '4'),
          ],
        ),
        SizedBox(height: 14.h),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Produits les plus demandés',
                style: AppTextStyles.titleSmall,
              ),
              SizedBox(height: 12.h),
              _bar('Lait', .62),
              _bar('Huile', .41),
              _bar('Sucre', .28),
            ],
          ),
        ),
      ],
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
  Widget _bar(String label, double value) => Padding(
    padding: EdgeInsets.only(bottom: 10.h),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.bodySmall),
        SizedBox(height: 5.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(20.r),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8.h,
            backgroundColor: AppColors.divider,
            color: AppColors.orange,
          ),
        ),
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
