import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:distritour_shared/core/services/api.dart';

import 'data.dart';
import 'dt_ui.dart';

/// ─── D3 : Ma tournée ────────────────────────────────────────
class TourneeScreen extends StatelessWidget {
  const TourneeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final stops = s.stops;
        final next = s.nextStop;
        return DtPage(
          header: const DtHeader(),
          children: [
            DtTitle(
              'Ma tournée',
              '${stops.length} commerce${stops.length > 1 ? 's' : ''} · un trajet optimisé.',
              trailing: IconButton(
                onPressed: () => context.push('/distributeur/tournee/contacts'),
                icon: const Icon(Icons.phone_outlined, color: DT.dark),
              ),
            ),
            const SizedBox(height: 14),
            if (stops.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'Aucun arrêt. Acceptez des demandes pour préparer votre tournée.',
                    textAlign: TextAlign.center,
                    style: DT.small,
                  ),
                ),
              )
            else ...[
              DarkCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'TOURNÉE ACTIVE',
                          style: TextStyle(
                            color: DT.orange,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${s.livres} / ${stops.length} livrés',
                          style: const TextStyle(
                            color: DT.lightOnDark,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 14,
                      children: [
                        Text(
                          '${fmtKm(s.tourKm)} km',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${s.tourMin} min',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                children: const [
                  Text('Vos arrêts', style: DT.h2),
                  Text(
                    'Trajet optimisé',
                    style: TextStyle(
                      color: DT.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < stops.length; i++)
                _StopCard(
                  index: i,
                  d: stops[i],
                  isNext: next?.id == stops[i].id,
                  isLast: i == stops.length - 1,
                ),
              const SizedBox(height: 4),
              DtButton(
                'Ouvrir la carte',
                kind: BtnKind.outline,
                onPressed: () => context.push('/distributeur/tournee/carte'),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({
    required this.index,
    required this.d,
    required this.isNext,
    required this.isLast,
  });
  final int index;
  final Demande d;
  final bool isNext;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final done = d.status == DemandeStatus.terminee;
    final String line1 = done
        ? 'Livrée'
        : isNext
        ? "Prochain arrêt · aujourd'hui"
        : 'À ${fmtKm(d.km)} km du départ';
    final String line3 = done
        ? '${produitsLabel(d.nbProduits)} · livraison terminée'
        : isNext
        ? '${produitsLabel(d.nbProduits)} · à livrer en priorité'
        : isLast
        ? '${produitsLabel(d.nbProduits)} · dernier arrêt'
        : '${produitsLabel(d.nbProduits)} · livraison suivante';
    return DtCard(
      onTap: () => context.push('/distributeur/demande/${d.id}'),
      borderColor: isNext ? DT.dark : DT.border,
      borderWidth: isNext ? 1.6 : 1,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? DT.green : (isNext ? DT.orange : DT.dark),
            ),
            child: done
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.commerce, style: DT.bold.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(line1, style: DT.small),
                const SizedBox(height: 6),
                Text(d.resume, style: DT.bold),
                const SizedBox(height: 2),
                Text(line3, style: DT.small),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ─── D1 : Carte de la tournée ───────────────────────────────
class CarteScreen extends StatelessWidget {
  const CarteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final stops = s.stops;
        final next = s.nextStop;
        final idx = next == null ? 0 : stops.indexWhere((d) => d.id == next.id);
        final rest = next == null
            ? <Demande>[]
            : stops
                  .where(
                    (d) =>
                        d.status != DemandeStatus.terminee && d.id != next.id,
                  )
                  .toList();

        return Scaffold(
          backgroundColor: DT.bg,
          body: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _MapPainter(stops.length)),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Tournée active',
                                style: DT.bold,
                              ),
                            ),
                            const Spacer(),
                            DtRoundButton(
                              icon: Icons.menu_rounded,
                              onTap: () => context.go('/distributeur/compte'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: DT.dark,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${fmtKm(s.tourKm)} km · ${s.tourMin} min',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.55,
                ),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: SingleChildScrollView(
                  child: next == null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Tournée terminée', style: DT.h1),
                            const SizedBox(height: 6),
                            const Text(
                              'Toutes les livraisons de cette tournée sont validées.',
                              style: DT.small,
                            ),
                            const SizedBox(height: 14),
                            DtButton(
                              'Consulter mes statistiques',
                              onPressed: () =>
                                  context.go('/distributeur/stats'),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Prochain arrêt · ${idx + 1} sur ${stops.length}',
                              style: DT.small,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              next.commerce,
                              style: DT.h1.copyWith(fontSize: 22),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${next.resume}${next.urgente ? ' · urgence' : ''} · aujourd'hui",
                              style: DT.small,
                            ),
                            const SizedBox(height: 14),
                            DtButton(
                              'Valider la livraison',
                              onPressed: () => context.push(
                                '/distributeur/arret/${next.id}/confirmer',
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.push(
                                '/distributeur/arret/${next.id}/contact',
                              ),
                              child: const Text(
                                'Contacter le commerçant',
                                style: TextStyle(
                                  color: DT.orange,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            for (final d in rest)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${stops.indexWhere((e) => e.id == d.id) + 1}. ${d.commerce}',
                                        style: DT.body,
                                      ),
                                    ),
                                    Text('${fmtKm(d.km)} km', style: DT.small),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 10),
                            DtButton(
                              'Ouvrir Google Maps ↗',
                              kind: BtnKind.dark,
                              onPressed: () => openMaps(next.lat, next.lng),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Fausse carte dessinée (à remplacer plus tard par google_maps_flutter)
class _MapPainter extends CustomPainter {
  _MapPainter(this.count);
  final int count;

  static const _stops = [Offset(.30, .62), Offset(.55, .42), Offset(.80, .24)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFEFE9E2),
    );

    final street = Paint()
      ..color = const Color(0xFFDDD5CC)
      ..strokeWidth = 9;
    for (var i = 1; i < 6; i++) {
      final x = size.width * i / 6;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), street);
    }
    for (var j = 1; j < 5; j++) {
      final y = size.height * j / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), street);
    }

    Offset p(Offset o) => Offset(o.dx * size.width, o.dy * size.height);
    final start = p(const Offset(.10, .88));
    final n = count > 3 ? 3 : count;

    final path = Path()..moveTo(start.dx, start.dy);
    var cur = start;
    for (var i = 0; i < n; i++) {
      final t = p(_stops[i]);
      path.lineTo(cur.dx, t.dy);
      path.lineTo(t.dx, t.dy);
      cur = t;
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = DT.orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawCircle(start, 7, Paint()..color = DT.dark);
    for (var i = 0; i < n; i++) {
      final c = p(_stops[i]);
      canvas.drawCircle(c, 12, Paint()..color = DT.dark);
      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => old.count != count;
}

/// ─── D12 : Confirmer la livraison ───────────────────────────
class ConfirmerScreen extends StatelessWidget {
  const ConfirmerScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    final d = s.byId(id);
    final stops = s.stops;
    final pos = stops.indexWhere((e) => e.id == id) + 1;
    Demande? following;
    for (final e in stops) {
      if (e.status != DemandeStatus.terminee && e.id != id) {
        following = e;
        break;
      }
    }
    return DtPage(
      header: const DtHeader(action: HeaderAction.back),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DtButton(
            'Confirmer les ${d.nbProduits} produits livrés',
            onPressed: () {
              s.confirmDelivery(id);
              context.pushReplacement('/distributeur/arret/$id/validee');
            },
          ),
          const SizedBox(height: 8),
          DtButton(
            'Revenir à la tournée',
            kind: BtnKind.soft,
            onPressed: () => context.pop(),
          ),
        ],
      ),
      children: [
        DtTitle(
          'Confirmer la livraison',
          '${d.commerce} · Arrêt $pos sur ${stops.length}',
        ),
        const SizedBox(height: 14),
        const DarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tout est bien arrivé ?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Vérifiez les produits avec le commerçant avant de valider.',
                style: TextStyle(color: DT.lightOnDark, fontSize: 12),
              ),
            ],
          ),
        ),
        DtCard(
          child: Column(
            children: [
              for (var i = 0; i < d.lignes.length; i++) ...[
                if (i > 0) const Divider(height: 18, color: DT.border),
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    '${d.lignes[i].produit} — ${d.lignes[i].qte} unités',
                    style: DT.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(
          following == null
              ? "Il s'agit du dernier arrêt de votre tournée."
              : 'La validation marquera cet arrêt comme livré. Votre tournée pourra continuer vers ${following.commerce}.',
          style: DT.small,
        ),
      ],
    );
  }
}

/// ─── D13 : Livraison validée ────────────────────────────────
class ValideeScreen extends StatelessWidget {
  const ValideeScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final d = DistribStore.I.byId(id);
    return PopScope(
      canPop: false,
      child: DtPage(
        header: const DtHeader(action: HeaderAction.none),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DtButton(
              'Consulter mes statistiques',
              onPressed: () => context.go('/distributeur/stats'),
            ),
            const SizedBox(height: 8),
            DtButton(
              'Terminer ce parcours',
              kind: BtnKind.soft,
              onPressed: () => context.go('/distributeur/tournee'),
            ),
          ],
        ),
        children: [
          DtTitle(
            'Livraison validée',
            '${d.commerce} · ${produitsLabel(d.nbProduits)} livrés',
          ),
          const SizedBox(height: 14),
          DtBanner(
            kind: BannerKind.mint,
            title: 'La livraison est confirmée',
            text:
                'La réception des ${d.nbProduits} produits est confirmée pour cet arrêt.',
          ),
          DtCard(
            child: Column(
              children: [
                for (var i = 0; i < d.lignes.length; i++) ...[
                  if (i > 0) const Divider(height: 18, color: DT.border),
                  SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.lignes[i].produit, style: DT.bold),
                        Text('${d.lignes[i].qte} unités', style: DT.small),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(d.commerce, style: DT.bold),
          Text('${d.resume} · Livraison terminée', style: DT.small),
        ],
      ),
    );
  }
}

/// ─── D14 : Contacter le commerçant ──────────────────────────
class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    final d = s.byId(id);
    final stops = s.stops;
    final pos = stops.indexWhere((e) => e.id == id) + 1;
    final visible = d.acceptee; // numéro visible uniquement pendant la tournée
    return DtPage(
      header: const DtHeader(action: HeaderAction.back),
      children: [
        DtTitle(
          'Contacter le commerçant',
          'Arrêt $pos sur ${stops.length} · ${d.commerce}',
        ),
        const SizedBox(height: 14),
        DtCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.commerce, style: DT.bold.copyWith(fontSize: 14)),
              const SizedBox(height: 2),
              Text(d.adresse, style: DT.small),
              const Divider(height: 22, color: DT.border),
              Row(
                children: [
                  const Icon(Icons.phone_outlined, size: 16, color: DT.orange),
                  const SizedBox(width: 8),
                  Text(visible ? d.tel : '•••• ••• •••', style: DT.bold),
                ],
              ),
            ],
          ),
        ),
        DtButton(
          'Appeler',
          icon: Icons.phone,
          onPressed: visible ? () => callPhone(d.tel) : null,
        ),
        const SizedBox(height: 8),
        DtButton(
          'Copier le numéro',
          kind: BtnKind.soft,
          icon: Icons.copy_rounded,
          onPressed: visible ? () => copyText(context, d.tel) : null,
        ),
        const SizedBox(height: 16),
        const Text('À livrer', style: DT.small),
        const SizedBox(height: 6),
        for (final l in d.lignes)
          Text('${l.produit} — ${l.qte} unités', style: DT.bold),
        const SizedBox(height: 14),
        const DtBanner(
          kind: BannerKind.yellow,
          icon: Icons.schedule_rounded,
          text:
              'Ce numéro est visible uniquement pendant votre tournée en cours.',
        ),
      ],
    );
  }
}

/// ─── D15 : Contacts de la tournée ───────────────────────────
class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = DistribStore.I;
    final stops = s.stops;
    return DtPage(
      header: const DtHeader(action: HeaderAction.bell),
      bottom: stops.isEmpty
          ? null
          : DtButton(
              'Ouvrir la navigation',
              kind: BtnKind.dark,
              icon: Icons.route,
              onPressed: () {
                final n = s.nextStop ?? stops.first;
                openMaps(n.lat, n.lng);
              },
            ),
      children: [
        DtTitle(
          'Ma tournée',
          '${stops.length} arrêts · ${fmtKm(s.tourKm)} km · ${s.tourMin} min',
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < stops.length; i++)
          DtCard(
            onTap: () =>
                context.push('/distributeur/arret/${stops[i].id}/contact'),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${stops[i].commerce}', style: DT.bold),
                      const SizedBox(height: 2),
                      Text(
                        '${stops[i].tel} · ${produitsLabel(stops[i].nbProduits)}',
                        style: DT.small,
                      ),
                    ],
                  ),
                ),
                Material(
                  color: DT.orange,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => callPhone(stops[i].tel),
                    child: const SizedBox(
                      width: 38,
                      height: 38,
                      child: Icon(Icons.phone, size: 17, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
