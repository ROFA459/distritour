import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:distritour_shared/core/widgets/page_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/distributor_state.dart';
import '../../../../data/merchant_state.dart';
import '../../../../models/distributor_models.dart';
import '../../../../models/merchant_models.dart';
import '../widgets/distributor_components.dart';

class DistributorTourScreen extends StatelessWidget {
  const DistributorTourScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DistributorDataController>(
      builder: (context, state, _) {
        final tour = state.tournee;
        final stops = tour?.stops ?? const <Arret>[];
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppHeader(
                  isDistributor: true,
                  onMenu: () => context.go(AppRoutes.distributorAccount),
                  showPhoneAction: true,
                  onPhone: () =>
                      context.push(AppRoutes.distributorTourContacts),
                ),
                SizedBox(height: 18.h),
                PageTitle(
                  title: 'Ma tournée',
                  subtitle:
                      '${state.arrets.length} commerces · un trajet optimisé.',
                ),
                SizedBox(height: 16.h),
                DarkCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tour?.isActive == true
                                  ? 'TOURNÉE ACTIVE'
                                  : 'TOURNÉE TERMINÉE',
                            ),
                          ),
                          Text(
                            '${tour?.deliveredCount ?? 0} / ${tour?.totalStops ?? 0} livrés',
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        '${tour?.distanceKm.toStringAsFixed(1) ?? '0,0'} km',
                        style: AppTextStyles.displayMedium.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                      Text('${tour?.durationMinutes ?? 0} min'),
                    ],
                  ),
                ),
                SizedBox(height: 18.h),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Vos arrêts',
                        style: AppTextStyles.titleMedium,
                      ),
                    ),
                    Text(
                      'Trajet optimisé',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.orange,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                ...stops.asMap().entries.map(
                  (entry) => Padding(
                    padding: EdgeInsets.only(bottom: 10.h),
                    child: _TourStopCard(
                      stop: entry.value,
                      number: entry.key + 1,
                      onTap: () => context.push(
                        '${AppRoutes.distributorRequests}/${entry.value.id}',
                      ),
                    ),
                  ),
                ),
                if (stops.isEmpty)
                  const AppCard(
                    child: Text(
                      'Acceptez une demande pour préparer votre tournée.',
                    ),
                  ),
                SizedBox(height: 6.h),
                AppButton(
                  text: 'Ouvrir la carte',
                  type: AppButtonType.outlined,
                  onPressed: () => context.push(AppRoutes.distributorRouteMap),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TourStopCard extends StatelessWidget {
  const _TourStopCard({
    required this.stop,
    required this.number,
    required this.onTap,
  });

  final Arret stop;
  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16.r,
            backgroundColor: AppColors.softPeach,
            child: Text(
              '$number',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.orange,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stop.commerce, style: AppTextStyles.titleSmall),
                SizedBox(height: 4.h),
                Text(
                  number == 1
                      ? 'Prochain arrêt · aujourd’hui'
                      : 'À ${stop.distanceKm.toStringAsFixed(1)} km du départ',
                  style: AppTextStyles.caption,
                ),
                SizedBox(height: 4.h),
                Text(stop.products.join(', '), style: AppTextStyles.bodySmall),
                Text(
                  '${stop.productCount} produits · ${number == 1
                      ? 'à livrer en priorité'
                      : number == 2
                      ? 'livraison suivante'
                      : 'dernier arrêt'}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20.r),
        ],
      ),
    );
  }
}

class DistributorRouteMapScreen extends StatelessWidget {
  const DistributorRouteMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DistributorDataController>();
    final stops = state.arrets;
    final first = stops.firstOrNull;
    final tour = state.tournee;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: RouteMapMock()),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(16.r),
              child: Row(
                children: [
                  Chip(
                    avatar: const Icon(
                      Icons.route,
                      color: AppColors.orange,
                      size: 18,
                    ),
                    label: const Text('Tournée active'),
                    backgroundColor: AppColors.white,
                  ),
                  const Spacer(),
                  IconButton.filledTonal(
                    tooltip: 'Compte distributeur',
                    onPressed: () => context.go(AppRoutes.distributorAccount),
                    icon: const Icon(Icons.menu),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            end: 16.w,
            bottom: 345.h,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.nightBrown,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                child: Text(
                  '${tour?.distanceKm.toStringAsFixed(1) ?? '0,0'} km · ${tour?.durationMinutes ?? 0} min',
                  style: AppTextStyles.caption.copyWith(color: AppColors.white),
                ),
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: .43,
            minChildSize: .35,
            maxChildSize: .72,
            builder: (context, controller) => Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              ),
              child: ListView(
                controller: controller,
                padding: EdgeInsets.all(18.r),
                children: [
                  Text(
                    'Prochain arrêt · 1 sur ${stops.length}',
                    style: AppTextStyles.caption,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    first?.commerce ?? 'Aucun arrêt',
                    style: AppTextStyles.titleMedium,
                  ),
                  Text(
                    first == null
                        ? 'Acceptez une demande pour démarrer votre tournée.'
                        : '${first.products.join(', ')} · ${first.isUrgent ? 'urgence' : 'standard'} · aujourd’hui',
                    style: AppTextStyles.bodySmall,
                  ),
                  SizedBox(height: 12.h),
                  AppButton(
                    text: 'Valider la livraison',
                    onPressed: first == null
                        ? null
                        : () => context.push(
                            '${AppRoutes.distributorTour}/arret/${first.id}/confirmer',
                          ),
                  ),
                  for (final entry in stops.asMap().entries.skip(1))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${entry.key + 1}. ${entry.value.commerce}',
                        style: AppTextStyles.bodySmall,
                      ),
                      trailing: Text(
                        '${entry.value.distanceKm.toStringAsFixed(1)} km',
                        style: AppTextStyles.caption,
                      ),
                    ),
                  TextButton(
                    onPressed: () =>
                        context.push('${AppRoutes.distributorTour}/contacts'),
                    child: const Text('Contacter le commerçant'),
                  ),
                  AppButton(
                    text: 'Ouvrir Google Maps ↗',
                    type: AppButtonType.secondary,
                    onPressed: () => _openMaps(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openMaps(BuildContext context) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=36.3742,3.9022',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir Google Maps.')),
      );
    }
  }
}

class RouteMapMock extends StatelessWidget {
  const RouteMapMock({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RouteMapPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _RouteMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFF0E9DF), BlendMode.src);
    final streetPaint = Paint()
      ..color = const Color(0xFFD8D0C6)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < 9; index++) {
      final y = size.height * (index / 8);
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 34), streetPaint);
    }
    for (var index = 0; index < 7; index++) {
      final x = size.width * (index / 6);
      canvas.drawLine(Offset(x, 0), Offset(x + 24, size.height), streetPaint);
    }
    final route = Path()
      ..moveTo(size.width * .2, size.height * .72)
      ..lineTo(size.width * .35, size.height * .63)
      ..lineTo(size.width * .47, size.height * .46)
      ..lineTo(size.width * .67, size.height * .42)
      ..lineTo(size.width * .8, size.height * .22);
    canvas.drawPath(
      route,
      Paint()
        ..color = AppColors.orange
        ..strokeWidth = 5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    _drawPoint(canvas, Offset(size.width * .2, size.height * .72), 'D');
    _drawPoint(canvas, Offset(size.width * .47, size.height * .46), '1');
    _drawPoint(canvas, Offset(size.width * .67, size.height * .42), '2');
    _drawPoint(canvas, Offset(size.width * .8, size.height * .22), '3');
  }

  void _drawPoint(Canvas canvas, Offset point, String label) {
    canvas.drawCircle(point, 15, Paint()..color = AppColors.nightBrown);
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      point.translate(-textPainter.width / 2, -textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class DistributorConfirmDeliveryScreen extends StatelessWidget {
  const DistributorConfirmDeliveryScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DistributorDataController>();
    final request = state.demandes.where((item) => item.id == id).firstOrNull;
    if (request == null || request.statut != StatutDemande.enCours) {
      return const _TourPage(
        title: 'Confirmer la livraison',
        subtitle: 'Cet arrêt ne peut pas être validé.',
        children: [],
      );
    }
    final nextStop = state.arrets.skip(1).firstOrNull?.commerce;
    return _TourPage(
      title: 'Confirmer la livraison',
      subtitle: '${request.commerce} · Arrêt 1 sur ${state.arrets.length}',
      children: [
        DarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tout est bien arrivé?', style: AppTextStyles.titleMedium),
              SizedBox(height: 5.h),
              const Text(
                'Vérifiez les produits avec le commerçant avant de valider.',
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),
        _ProductLines(request: request),
        SizedBox(height: 14.h),
        Text(
          'La validation marquera cet arrêt comme livré. Votre tournée pourra continuer vers ${nextStop ?? 'le prochain commerce'}.',
          style: AppTextStyles.bodySmall,
        ),
        SizedBox(height: 18.h),
        AppButton(
          text: 'Confirmer les ${request.lignes.length} produits livrés',
          onPressed: () async {
            await state.confirmerLivraison(id);
            if (!context.mounted) return;
            context.go('${AppRoutes.distributorTour}/arret/$id/validee');
          },
        ),
        SizedBox(height: 8.h),
        AppButton(
          text: 'Revenir à la tournée',
          type: AppButtonType.secondary,
          onPressed: () => context.go(AppRoutes.distributorTour),
        ),
      ],
    );
  }
}

class DistributorDeliveryValidatedScreen extends StatelessWidget {
  const DistributorDeliveryValidatedScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DistributorDataController>();
    final request = state.demandes.where((item) => item.id == id).firstOrNull;
    if (request == null) {
      return const _TourPage(
        title: 'Livraison validée',
        subtitle: 'La demande est introuvable.',
        children: [],
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.distributorTour);
      },
      child: _TourPage(
        title: 'Livraison validée',
        subtitle:
            '${request.commerce} · ${request.lignes.length} produits livrés',
        headerVariant: AppHeaderVariant.title,
        showBackAction: false,
        children: [
          InfoBanner(
            title: 'La livraison est confirmée',
            message:
                'La réception des ${request.lignes.length} produits est confirmée pour cet arrêt.',
            color: AppColors.mint,
            icon: Icons.check_circle_outline,
          ),
          SizedBox(height: 12.h),
          _ProductLines(request: request),
          SizedBox(height: 12.h),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.commerce, style: AppTextStyles.titleSmall),
                Text(
                  '${request.titre} · Livraison terminée',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          SizedBox(height: 18.h),
          TextButton(
            onPressed: () => context.go(AppRoutes.distributorStats),
            child: const Text('Consulter mes statistiques'),
          ),
          AppButton(
            text: state.arrets.isEmpty
                ? 'Terminer ce parcours'
                : 'Terminer ce parcours',
            type: AppButtonType.secondary,
            onPressed: () => context.go(AppRoutes.distributorTour),
          ),
        ],
      ),
    );
  }
}

class DistributorContactMerchantScreen extends StatelessWidget {
  const DistributorContactMerchantScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DistributorDataController>();
    final merchant = context.watch<MerchantDataController>().commercant;
    final request = state.demandes.where((item) => item.id == id).firstOrNull;
    final phone = merchant?.telephone ?? '0555 12 34 56';
    final active = request != null && request.statut == StatutDemande.enCours;
    return _TourPage(
      title: 'Contacter le commerçant',
      subtitle:
          'Arrêt 1 sur ${state.arrets.length} · ${request?.commerce ?? ''}',
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                request?.commerce ?? 'Commerce',
                style: AppTextStyles.titleSmall,
              ),
              Text(merchant?.adresse ?? '12 rue des Frères Amrani, Bouira'),
              SizedBox(height: 10.h),
              Row(
                children: [
                  const Icon(Icons.phone, color: AppColors.orange),
                  SizedBox(width: 8.w),
                  Text(active ? phone : 'Numéro indisponible'),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        AppButton(
          text: 'Appeler',
          onPressed: active ? () => _call(context, phone) : null,
        ),
        SizedBox(height: 8.h),
        AppButton(
          text: 'Copier le numéro',
          type: AppButtonType.secondary,
          onPressed: active
              ? () async {
                  await Clipboard.setData(ClipboardData(text: phone));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Numéro copié.')),
                  );
                }
              : null,
        ),
        SizedBox(height: 14.h),
        Text('À livrer', style: AppTextStyles.titleSmall),
        if (request != null) _ProductLines(request: request),
        SizedBox(height: 12.h),
        const InfoBanner(
          title:
              'Ce numéro est visible uniquement pendant votre tournée en cours.',
          color: AppColors.yellow,
          icon: Icons.lock_outline,
        ),
      ],
    );
  }

  Future<void> _call(BuildContext context, String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
    if (!await launchUrl(uri)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de lancer l’appel.')),
      );
    }
  }
}

class DistributorTourContactsScreen extends StatelessWidget {
  const DistributorTourContactsScreen({super.key});

  static const _phones = ['0555 12 34 56', '0661 45 67 89', '0770 98 76 54'];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DistributorDataController>();
    return _TourPage(
      title: 'Ma tournée',
      subtitle:
          '${state.arrets.length} arrêts · ${state.tournee?.distanceKm.toStringAsFixed(1) ?? '0,0'} km · ${state.tournee?.durationMinutes ?? 0} min',
      headerVariant: AppHeaderVariant.notifications,
      children: [
        ...state.arrets.asMap().entries.map(
          (entry) => Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: AppCard(
              onTap: () => context.push(
                '${AppRoutes.distributorTour}/arret/${entry.value.id}/contact',
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key + 1}. ${entry.value.commerce}',
                          style: AppTextStyles.titleSmall,
                        ),
                        Text(
                          '${_phones[entry.key % _phones.length]} · ${entry.value.productCount} produits',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () =>
                        _call(context, _phones[entry.key % _phones.length]),
                    icon: const Icon(Icons.call),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.orange,
                      foregroundColor: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: 10.h),
        AppButton(
          text: 'Ouvrir la navigation',
          type: AppButtonType.secondary,
          onPressed: () async {
            final uri = Uri.parse(
              'https://www.google.com/maps/dir/?api=1&destination=36.3742,3.9022',
            );
            if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
              throw StateError('Impossible d’ouvrir Google Maps.');
            }
          },
        ),
      ],
    );
  }

  Future<void> _call(BuildContext context, String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
    if (!await launchUrl(uri) && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de lancer l’appel.')),
      );
    }
  }
}

class _ProductLines extends StatelessWidget {
  const _ProductLines({required this.request});

  final Demande request;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: request.lignes
            .map(
              (line) => Padding(
                padding: EdgeInsets.symmetric(vertical: 6.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${line.produit.nom} · ${line.produit.description}',
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                    Text('${line.quantite} unités'),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _TourPage extends StatelessWidget {
  const _TourPage({
    required this.title,
    required this.subtitle,
    required this.children,
    this.headerVariant = AppHeaderVariant.back,
    this.showBackAction = true,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final AppHeaderVariant headerVariant;
  final bool showBackAction;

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
              showBackAction: showBackAction,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.distributorTour);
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
