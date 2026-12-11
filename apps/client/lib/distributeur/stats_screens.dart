import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/services/api.dart';

import 'data.dart';
import 'dt_ui.dart';

int _maxIndex(List<int> v) {
  var best = 0;
  for (var i = 1; i < v.length; i++) {
    if (v[i] > v[best]) best = i;
  }
  return best;
}

class _Hero extends StatelessWidget {
  const _Hero({required this.label, required this.value, this.right});
  final String label;
  final String value;
  final String? right;

  @override
  Widget build(BuildContext context) {
    final rightLabel = right == null
        ? null
        : Text(
            right!,
            style: const TextStyle(
              color: DT.orange,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          );
    return DarkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(
                label,
                style: const TextStyle(color: DT.lightOnDark, fontSize: 11),
              ),
              ?rightLabel,
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 8,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Text(
                'livraisons effectuées',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ─── D5 / D6 / D7 : Statistiques (Semaine · Mois · Année) ───
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final m = s.statsMode;
        return DtPage(
          header: const DtHeader(),
          children: [
            const DtTitle('Statistiques', "Votre activité, en un coup d'œil."),
            const SizedBox(height: 14),
            DtChips(
              labels: const ['Semaine', 'Mois', 'Année'],
              index: m,
              onChanged: s.setStatsMode,
            ),
            const SizedBox(height: 14),
            if (m == 0) ..._semaine(),
            if (m == 1) ..._mois(context),
            if (m == 2) ..._annee(context),
          ],
        );
      },
    );
  }

  List<Widget> _semaine() {
    final total = StatsData.sum(StatsData.week);
    const onTime = 36;
    return [
      _Hero(
        label: 'Cette semaine',
        value: '$total',
        right: '+6 vs semaine passée',
      ),
      DtCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Votre rythme de livraison', style: DT.h2),
            const SizedBox(height: 14),
            BarChartMock(
              values: StatsData.week,
              labels: StatsData.weekLabels,
              highlight: _maxIndex(StatsData.week),
            ),
            const SizedBox(height: 10),
            const Text('Jeudi, votre journée la plus active.', style: DT.small),
          ],
        ),
      ),
      const Row(
        children: [
          Expanded(child: StatTile('124,6 km', 'Distance parcourue')),
          SizedBox(width: 12),
          Expanded(child: StatTile('95 %', "Livraisons à l'heure")),
        ],
      ),
      const SizedBox(height: 12),
      DtCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text("À l'heure, tout simplement.", style: DT.bold),
                ),
                Text(
                  '$onTime / $total',
                  style: const TextStyle(
                    color: DT.green,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: onTime / total,
                minHeight: 7,
                color: DT.green,
                backgroundColor: DT.beige,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "$onTime à l'heure · ${total - onTime} en retard cette semaine",
              style: DT.small,
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _mois(BuildContext context) {
    final total = StatsData.sum(StatsData.month);
    return [
      const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('Novembre 2026 · Au 24 novembre', style: DT.small),
      ),
      _Hero(label: 'Ce mois-ci', value: '$total'),
      DtCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Votre rythme sur le mois', style: DT.h2),
            const SizedBox(height: 14),
            BarChartMock(
              values: StatsData.month,
              labels: StatsData.monthLabels,
              highlight: StatsData.month.length - 1,
              height: 100,
            ),
            const SizedBox(height: 10),
            const Text('Livraisons par semaine · Novembre', style: DT.small),
          ],
        ),
      ),
      const Row(
        children: [
          Expanded(child: StatTile('498,4 km', 'Distance parcourue')),
          SizedBox(width: 12),
          Expanded(child: StatTile('95 %', "Livraisons à l'heure")),
        ],
      ),
      const SizedBox(height: 12),
      DtButton(
        'Voir le détail du mois →',
        kind: BtnKind.outline,
        onPressed: () => context.push('/distributeur/stats/detail'),
      ),
    ];
  }

  List<Widget> _annee(BuildContext context) {
    final total = StatsData.sum(StatsData.year);
    return [
      const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('2026 · Janvier à novembre', style: DT.small),
      ),
      _Hero(label: 'Cette année', value: fmtInt(total)),
      DtCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Votre rythme sur l'année", style: DT.h2),
            const SizedBox(height: 14),
            BarChartMock(
              values: StatsData.year,
              labels: StatsData.yearLabels,
              highlight: 10,
              showValues: false,
              height: 100,
            ),
            const SizedBox(height: 10),
            const Text(
              'Janvier → novembre · Décembre non commencé',
              style: DT.small,
            ),
          ],
        ),
      ),
      const Row(
        children: [
          Expanded(child: StatTile('5 390,2 km', 'Distance parcourue')),
          SizedBox(width: 12),
          Expanded(child: StatTile('95 %', "Livraisons à l'heure")),
        ],
      ),
      const SizedBox(height: 12),
      DtButton(
        'Voir novembre en détail →',
        kind: BtnKind.outline,
        onPressed: () => context.push('/distributeur/stats/detail'),
      ),
    ];
  }
}

/// ─── D8 : Détail des statistiques ───────────────────────────
class StatsDetailScreen extends StatelessWidget {
  const StatsDetailScreen({super.key});

  static const _semaines = [
    '1–7 novembre',
    '8–14 novembre',
    '15–21 novembre',
    '22–24 novembre',
  ];

  @override
  Widget build(BuildContext context) {
    final total = StatsData.sum(StatsData.month);
    const enRetard = 7;
    return DtPage(
      header: const DtHeader(),
      bottom: DtButton(
        'Retour à la vue Mois',
        kind: BtnKind.outline,
        onPressed: () {
          DistribStore.I.setStatsMode(1);
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/distributeur/stats');
          }
        },
      ),
      children: [
        const DtTitle(
          'Détail des statistiques',
          'Novembre 2026 · Au 24 novembre',
        ),
        const SizedBox(height: 14),
        DarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$total livraisons',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${(total / StatsData.month.length).round()} livraisons par semaine en moyenne',
                style: const TextStyle(color: DT.lightOnDark, fontSize: 11),
              ),
            ],
          ),
        ),
        const Text('Répartition par semaine', style: DT.h2),
        const SizedBox(height: 10),
        DtCard(
          child: Column(
            children: [
              for (var i = 0; i < _semaines.length; i++) ...[
                if (i > 0) const Divider(height: 18, color: DT.border),
                Row(
                  children: [
                    Expanded(child: Text(_semaines[i], style: DT.body)),
                    Text('${StatsData.month[i]} livraisons', style: DT.small),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Text('Qualité de service', style: DT.h2),
        const SizedBox(height: 10),
        DtCard(
          child: Column(
            children: [
              _qRow("À l'heure", '${total - enRetard} / $total'),
              const Divider(height: 18, color: DT.border),
              _qRow('Livraisons en retard', '$enRetard'),
              const Divider(height: 18, color: DT.border),
              _qRow('Distance parcourue', '498,4 km'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _qRow(String l, String v) => Row(
    children: [
      Expanded(child: Text(l, style: DT.body)),
      Text(v, style: DT.bold),
    ],
  );
}
