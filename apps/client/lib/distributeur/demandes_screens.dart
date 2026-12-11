import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/services/api.dart';

import 'data.dart';
import 'dt_ui.dart';

/// ─── Flux d'acceptation (utilisé par D10 et D18) ────────────
void acceptFlow(BuildContext context, Demande d) {
  final s = DistribStore.I;
  if (d.status != DemandeStatus.ouverte || d.refusee) {
    dtToast(context, 'Demande déjà prise par un autre distributeur');
    context.go('/distributeur/demandes/ouvertes');
    return;
  }
  if (s.nbAcceptees >= s.limite) {
    dtToast(context, 'Limite de ${s.limite} demandes simultanées atteinte');
    return;
  }
  if (s.chargementAvec(d) > s.capaciteKg) {
    context.push('/distributeur/demande/${d.id}/accepter');
    return;
  }
  s.accept(d.id);
  dtToast(context, 'Demande acceptée', icon: Icons.check_rounded);
  context.go('/distributeur/demandes');
}

/// ─── D17 : dialogue « Libérer cette demande ? » ─────────────
Future<void> releaseFlow(BuildContext context, Demande d) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Libérer cette demande ?', style: DT.h2),
            const SizedBox(height: 8),
            const Text(
              'Elle redeviendra « En attente » et réapparaîtra pour les autres distributeurs. '
              'Votre tournée sera recalculée.',
              style: DT.body,
            ),
            const SizedBox(height: 16),
            DtButton(
              'Libérer',
              kind: BtnKind.dark,
              onPressed: () => Navigator.pop(c, true),
            ),
            const SizedBox(height: 8),
            DtButton(
              'Garder',
              kind: BtnKind.outline,
              onPressed: () => Navigator.pop(c, false),
            ),
          ],
        ),
      ),
    ),
  );
  if (ok == true && context.mounted) {
    DistribStore.I.release(d.id);
    context.go('/distributeur/demandes');
  }
}

/// ─── D2 : Demandes ──────────────────────────────────────────
class DemandesScreen extends StatefulWidget {
  const DemandesScreen({super.key});

  @override
  State<DemandesScreen> createState() => _DemandesScreenState();
}

class _DemandesScreenState extends State<DemandesScreen> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final aTraiter = s.byStatus(DemandeStatus.aTraiter);
        final lists = [
          aTraiter,
          s.byStatus(DemandeStatus.enCours),
          s.byStatus(DemandeStatus.terminee),
        ];
        final shown = lists[tab];
        final urgentes = aTraiter.where((d) => d.urgente).length;

        return DtPage(
          header: const DtHeader(),
          bottom: aTraiter.isEmpty
              ? null
              : DtButton(
                  'Préparer la tournée · ${aTraiter.length} arrêts',
                  onPressed: () {
                    s.prepareTour();
                    context.go('/distributeur/tournee');
                  },
                ),
          children: [
            const DtTitle(
              'Demandes',
              'Les besoins de vos commerces, au même endroit.',
            ),
            const SizedBox(height: 16),
            DarkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 10,
                    children: [
                      Text(
                        aTraiter.length.toString().padLeft(2, '0'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'demandes à traiter',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$urgentes urgente${urgentes > 1 ? 's' : ''} · ${aTraiter.length} commerces à servir',
                    style: const TextStyle(color: DT.lightOnDark, fontSize: 11),
                  ),
                ],
              ),
            ),
            DtChips(
              labels: [
                'À traiter · ${aTraiter.length}',
                'En cours',
                'Terminées',
              ],
              index: tab,
              onChanged: (i) => setState(() => tab = i),
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: () => context.push('/distributeur/demandes/ouvertes'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Voir les demandes ouvertes (${s.ouvertes.length})',
                      style: const TextStyle(
                        color: DT.orange,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: DT.orange,
                    ),
                  ],
                ),
              ),
            ),
            if (shown.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text(
                    'Aucune demande ici pour le moment.',
                    style: DT.small,
                  ),
                ),
              ),
            for (final d in shown) _DemandeCard(d),
          ],
        );
      },
    );
  }
}

class _DemandeCard extends StatelessWidget {
  const _DemandeCard(this.d);
  final Demande d;

  @override
  Widget build(BuildContext context) {
    final DtBadge badge;
    if (d.status == DemandeStatus.terminee) {
      badge = const DtBadge('Livrée', BadgeKind.done);
    } else if (d.urgente) {
      badge = const DtBadge('Urgent', BadgeKind.urgent);
    } else if (d.status == DemandeStatus.enCours) {
      badge = const DtBadge('En cours', BadgeKind.doing);
    } else {
      badge = const DtBadge('À traiter', BadgeKind.todo);
    }
    return DtCard(
      onTap: () => context.push('/distributeur/demande/${d.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(d.commerce, style: DT.bold)),
              badge,
            ],
          ),
          const SizedBox(height: 6),
          Text(d.resume, style: DT.bold.copyWith(fontSize: 14)),
          const SizedBox(height: 2),
          Text("Aujourd'hui · ${produitsLabel(d.nbProduits)}", style: DT.small),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  d.status == DemandeStatus.terminee
                      ? 'Livraison terminée'
                      : d.hint,
                  style: DT.small,
                ),
              ),
              const Text('Voir →', style: DT.bold),
            ],
          ),
        ],
      ),
    );
  }
}

/// ─── D10 : Demande client (détail) ──────────────────────────
class DemandeDetailScreen extends StatelessWidget {
  const DemandeDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final d = s.byId(id);
        final ouverte = d.status == DemandeStatus.ouverte;
        final terminee = d.status == DemandeStatus.terminee;

        return DtPage(
          header: const DtHeader(action: HeaderAction.back),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ouverte)
                DtButton(
                  'Accepter la demande',
                  onPressed: () => acceptFlow(context, d),
                )
              else if (!terminee)
                DtButton(
                  'Voir dans ma tournée',
                  onPressed: () => context.go('/distributeur/tournee'),
                ),
              if (!terminee) const SizedBox(height: 8),
              DtButton(
                'Retour aux demandes',
                kind: BtnKind.soft,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/distributeur/demandes');
                  }
                },
              ),
              if (d.acceptee)
                TextButton(
                  onPressed: () => releaseFlow(context, d),
                  child: const Text(
                    'Libérer cette demande',
                    style: TextStyle(
                      color: DT.red,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          children: [
            DtTitle(
              'Demande client',
              d.status == DemandeStatus.enCours
                  ? '${d.commerce} · acceptée'
                  : "${d.commerce} · Aujourd'hui",
            ),
            const SizedBox(height: 14),
            DtBanner(
              kind: BannerKind.peach,
              title: ouverte ? 'Nouvelle demande' : "À traiter aujourd'hui",
              text: '${produitsLabel(d.nbProduits)} · ${d.hint}',
            ),
            DtCard(
              child: Column(
                children: [
                  for (var i = 0; i < d.lignes.length; i++) ...[
                    if (i > 0) const Divider(height: 20, color: DT.border),
                    SizedBox(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.lignes[i].produit, style: DT.bold),
                          const SizedBox(height: 2),
                          Text(
                            '${d.lignes[i].qte} unités demandées',
                            style: DT.small,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(d.commerce, style: DT.h2),
            const SizedBox(height: 4),
            const Text(
              "Livraison à l'adresse habituelle du magasin. Vérifiez les quantités avant de partir.",
              style: DT.small,
            ),
          ],
        );
      },
    );
  }
}

/// ─── D18 : Accepter la demande (capacité dépassée) ──────────
class AccepterCapaciteScreen extends StatelessWidget {
  const AccepterCapaciteScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    final d = s.byId(id);
    final total = s.chargementAvec(d);
    return DtPage(
      header: const DtHeader(action: HeaderAction.back),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DtButton(
            'Accepter quand même',
            kind: BtnKind.dark,
            onPressed: () {
              s.accept(d.id);
              dtToast(context, 'Demande acceptée', icon: Icons.check_rounded);
              context.go('/distributeur/demandes');
            },
          ),
          const SizedBox(height: 8),
          DtButton(
            'Refuser cette demande',
            kind: BtnKind.outline,
            onPressed: () {
              s.hide(d.id);
              context.go('/distributeur/demandes/ouvertes');
            },
          ),
        ],
      ),
      children: [
        DtTitle(
          'Accepter la demande',
          '${d.commerce} · ${produitsLabel(d.nbProduits)}',
        ),
        const SizedBox(height: 14),
        const DtBanner(
          kind: BannerKind.red,
          icon: Icons.warning_amber_rounded,
          text:
              'Attention : votre capacité sera dépassée si vous acceptez cette demande.',
        ),
        DtCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Chargement prévu', style: DT.bold),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: DT.redLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '+ ${d.poidsKg} kg',
                      style: const TextStyle(
                        color: DT.red,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (total / s.capaciteKg).clamp(0.0, 1.0),
                  minHeight: 8,
                  color: DT.red,
                  backgroundColor: DT.beige,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                children: [
                  Text('${fmtInt(total)} kg', style: DT.bold),
                  Text(
                    'Capacité : ${fmtInt(s.capaciteKg)} kg',
                    style: DT.small,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// ─── D19 : Demandes ouvertes ────────────────────────────────
class OuvertesScreen extends StatelessWidget {
  const OuvertesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final list = s.ouvertes;
        return DtPage(
          header: const DtHeader(action: HeaderAction.bell),
          children: [
            DtTitle(
              'Demandes ouvertes',
              '${list.length} demande${list.length > 1 ? 's' : ''} dans votre rayon',
              trailing: IconButton(
                onPressed: () => context.push('/distributeur/rayon'),
                icon: const Icon(Icons.tune_rounded, color: DT.dark),
              ),
            ),
            const SizedBox(height: 14),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text(
                    'Aucune demande ouverte dans un rayon de ${s.rayonKm} km.',
                    style: DT.small,
                  ),
                ),
              ),
            for (final d in list)
              DtCard(
                onTap: () => context.push('/distributeur/demande/${d.id}'),
                // Démo : appui long = « demande déjà prise par un autre distributeur »
                onLongPress: () {
                  s.hide(d.id);
                  dtToast(
                    context,
                    'Demande déjà prise par un autre distributeur',
                  );
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.commerce, style: DT.bold),
                          const SizedBox(height: 2),
                          Text(
                            '${fmtKm(d.km)} km · ${produitsLabel(d.nbProduits)}',
                            style: DT.small,
                          ),
                        ],
                      ),
                    ),
                    const DtBadge('Nouvelle', BadgeKind.fresh),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// ─── D20 : Rayon de recherche ───────────────────────────────
class RayonScreen extends StatefulWidget {
  const RayonScreen({super.key});

  @override
  State<RayonScreen> createState() => _RayonScreenState();
}

class _RayonScreenState extends State<RayonScreen> {
  late double km = DistribStore.I.rayonKm.toDouble();

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    final n = s.ouvertesDans(km.round());
    return DtPage(
      header: const DtHeader(action: HeaderAction.back),
      bottom: DtButton(
        'Appliquer',
        onPressed: () {
          s.setRayon(km.round());
          context.pop();
        },
      ),
      children: [
        const DtTitle('Rayon de recherche', 'Demandes visibles autour de vous'),
        const SizedBox(height: 14),
        DtCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${km.round()} km',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: DT.dark,
                ),
              ),
              Slider(
                min: 1,
                max: 50,
                value: km,
                activeColor: DT.orange,
                inactiveColor: DT.beige,
                onChanged: (v) => setState(() => km = v),
              ),
              const Row(
                children: [
                  Text('1 km', style: DT.small),
                  Spacer(),
                  Text('50 km', style: DT.small),
                ],
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 4,
          children: [
            for (final v in const [5, 10, 25, 50])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('$v km'),
                  selected: km.round() == v,
                  showCheckmark: false,
                  selectedColor: DT.dark,
                  backgroundColor: Colors.white,
                  shape: const StadiumBorder(
                    side: BorderSide(color: DT.border),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: km.round() == v ? Colors.white : DT.dark,
                  ),
                  onSelected: (_) => setState(() => km = v.toDouble()),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        DtBanner(
          kind: BannerKind.mint,
          icon: Icons.place_outlined,
          text:
              '$n demande${n > 1 ? 's' : ''} ouverte${n > 1 ? 's' : ''} dans ce rayon.',
        ),
      ],
    );
  }
}
