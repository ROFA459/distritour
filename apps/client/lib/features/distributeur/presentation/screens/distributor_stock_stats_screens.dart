import 'package:distritour_shared/core/routing/app_routes.dart';
import 'package:distritour_shared/core/theme/app_colors.dart';
import 'package:distritour_shared/core/theme/app_text_styles.dart';
import 'package:distritour_shared/core/widgets/app_button.dart';
import 'package:distritour_shared/core/widgets/app_card.dart';
import 'package:distritour_shared/core/widgets/app_header.dart';
import 'package:distritour_shared/core/widgets/app_search_bar.dart';
import 'package:distritour_shared/core/widgets/app_text_field.dart';
import 'package:distritour_shared/core/widgets/page_title.dart';
import 'package:distritour_shared/core/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../data/distributor_state.dart';
import '../../../../models/distributor_models.dart';
import '../widgets/distributor_components.dart';

class DistributorStockScreen extends StatefulWidget {
  const DistributorStockScreen({super.key});

  @override
  State<DistributorStockScreen> createState() => _DistributorStockScreenState();
}

class _DistributorStockScreenState extends State<DistributorStockScreen> {
  final _searchController = TextEditingController();
  bool _showAll = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DistributorDataController>(
      builder: (context, state, _) {
        final filtered = state.stock
            .where(
              (product) => product.name.toLowerCase().contains(
                _searchController.text.trim().toLowerCase(),
              ),
            )
            .toList();
        final visible = _showAll ? filtered : filtered.take(4).toList();
        final alerts = state.stock
            .where((product) => product.status != StockStatus.available)
            .length;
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
                ),
                SizedBox(height: 18.h),
                const PageTitle(
                  title: 'Mon stock',
                  subtitle: 'Vos produits prêts à prendre la route.',
                ),
                SizedBox(height: 16.h),
                DarkCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.stock.length.toString().padLeft(2, '0'),
                        style: AppTextStyles.displayMedium.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                      const Text('références en catalogue'),
                      SizedBox(height: 6.h),
                      Text('$alerts alertes de réapprovisionnement'),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                AppSearchBar(
                  hint: 'Rechercher un produit...',
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _showAll
                            ? 'Tous les produits'
                            : 'Produits prioritaires',
                        style: AppTextStyles.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _showAll = !_showAll),
                      child: Text(
                        _showAll
                            ? 'Voir les prioritaires'
                            : 'Voir les ${state.stock.length}',
                      ),
                    ),
                  ],
                ),
                ...visible.map(
                  (product) => Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: AppCard(
                      onTap: () => context.push(
                        AppRoutes.distributorAddStock,
                        extra: product,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: AppTextStyles.titleSmall,
                                ),
                                Text(
                                  product.packaging,
                                  style: AppTextStyles.caption,
                                ),
                                SizedBox(height: 4.h),
                                StatusBadge(
                                  label: switch (product.status) {
                                    StockStatus.available => 'Disponible',
                                    StockStatus.low => 'Stock faible',
                                    StockStatus.outOfStock => 'Rupture',
                                  },
                                  type: switch (product.status) {
                                    StockStatus.available =>
                                      StatusBadgeType.success,
                                    StockStatus.low =>
                                      StatusBadgeType.distributorPeach,
                                    StockStatus.outOfStock =>
                                      StatusBadgeType.danger,
                                  },
                                ),
                              ],
                            ),
                          ),
                          StockTile(product: product),
                        ],
                      ),
                    ),
                  ),
                ),
                if (visible.isEmpty)
                  const AppCard(child: Text('Aucun produit trouvé.')),
                SizedBox(height: 8.h),
                AppButton(
                  text: '+ Ajouter un produit',
                  type: AppButtonType.outlined,
                  onPressed: () => context.push(AppRoutes.distributorAddStock),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class DistributorAddStockScreen extends StatefulWidget {
  const DistributorAddStockScreen({super.key, this.product});

  final ProduitStock? product;

  @override
  State<DistributorAddStockScreen> createState() =>
      _DistributorAddStockScreenState();
}

class _DistributorAddStockScreenState extends State<DistributorAddStockScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _packaging;
  late final TextEditingController _quantity;
  late final TextEditingController _threshold;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _name = TextEditingController(text: product?.name ?? '');
    _packaging = TextEditingController(text: product?.packaging ?? '');
    _quantity = TextEditingController(text: '${product?.quantity ?? 0}');
    _threshold = TextEditingController(
      text: '${product?.alertThreshold ?? 10}',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _packaging.dispose();
    _quantity.dispose();
    _threshold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.product != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppHeader(
                isDistributor: true,
                variant: AppHeaderVariant.back,
              ),
              SizedBox(height: 18.h),
              PageTitle(
                title: editing ? 'Modifier le produit' : 'Ajouter au stock',
                subtitle: 'Gardez votre catalogue à jour.',
              ),
              SizedBox(height: 18.h),
              AppTextField(
                label: 'Nom du produit',
                hint: 'Ex. : Eau minérale',
                controller: _name,
              ),
              SizedBox(height: 12.h),
              AppTextField(
                label: 'Conditionnement',
                hint: 'Pack de 6 × 1,5 L',
                controller: _packaging,
              ),
              SizedBox(height: 12.h),
              AppTextField(
                label: 'Quantité disponible',
                hint: '0 colis',
                controller: _quantity,
                keyboardType: TextInputType.number,
                validator: _validateNumber,
              ),
              SizedBox(height: 12.h),
              AppTextField(
                label: 'Seuil d’alerte',
                hint: '10 colis',
                controller: _threshold,
                keyboardType: TextInputType.number,
                validator: _validateNumber,
              ),
              SizedBox(height: 8.h),
              Text(
                'Le seuil vous avertit lorsque le réapprovisionnement devient nécessaire.',
                style: AppTextStyles.caption,
              ),
              SizedBox(height: 18.h),
              AppButton(text: 'Enregistrer le produit', onPressed: _save),
              SizedBox(height: 8.h),
              AppButton(
                text: 'Annuler',
                type: AppButtonType.secondary,
                onPressed: () => context.pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _validateNumber(String? value) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0) {
      return 'Entrez un nombre supérieur ou égal à 0.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom du produit est obligatoire.')),
      );
      return;
    }

    final old = widget.product;
    final state = context.read<DistributorDataController>();
    await state.repository.saveProduit(
      ProduitStock(
        id: old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim(),
        packaging: _packaging.text.trim(),
        quantity: int.parse(_quantity.text),
        alertThreshold: int.parse(_threshold.text),
        unit: old?.unit ?? 'colis',
      ),
    );
    await state.refreshStock();
    if (!mounted) return;
    context.pop();
  }
}

class DistributorStatsScreen extends StatefulWidget {
  const DistributorStatsScreen({super.key});

  @override
  State<DistributorStatsScreen> createState() => _DistributorStatsScreenState();
}

class _DistributorStatsScreenState extends State<DistributorStatsScreen> {
  StatsPeriod _period = StatsPeriod.week;
  late Future<StatsPeriode> _stats;
  bool _initialized = false;
  String? _queryPeriod;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final params = GoRouterState.of(context).uri.queryParameters;
    final queryPeriod = params['period'];
    if (_initialized && queryPeriod == _queryPeriod) return;
    if (queryPeriod == 'month') {
      _period = StatsPeriod.month;
    } else if (queryPeriod == 'year') {
      _period = StatsPeriod.year;
    } else if (!_initialized || _queryPeriod != null) {
      _period = StatsPeriod.week;
    }
    _stats = context.read<DistributorDataController>().repository.getStats(
      _period,
    );
    _initialized = true;
    _queryPeriod = queryPeriod;
  }

  void _selectPeriod(StatsPeriod period) {
    setState(() {
      _period = period;
      _stats = context.read<DistributorDataController>().repository.getStats(
        period,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StatsPeriode>(
      future: _stats,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Impossible de charger les statistiques : ${snapshot.error}',
            ),
          );
        }
        final data = snapshot.data;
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
                ),
                SizedBox(height: 18.h),
                const PageTitle(
                  title: 'Statistiques',
                  subtitle: 'Votre activité, en un coup d’œil.',
                ),
                if (data?.subtitle != null) ...[
                  SizedBox(height: 6.h),
                  Text(data!.subtitle!, style: AppTextStyles.caption),
                ],
                SizedBox(height: 14.h),
                SegmentedChips<StatsPeriod>(
                  values: const [
                    StatsPeriod.week,
                    StatsPeriod.month,
                    StatsPeriod.year,
                  ],
                  labels: const ['Semaine', 'Mois', 'Année'],
                  selected: _period,
                  onSelected: _selectPeriod,
                ),
                SizedBox(height: 14.h),
                if (data == null)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  DarkCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data.title),
                        if (_period == StatsPeriod.week)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text('+6 vs semaine passée'),
                          ),
                        SizedBox(height: 6.h),
                        Text(
                          _formatNumber(data.deliveries),
                          style: AppTextStyles.displayMedium.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        const Text('livraisons effectuées'),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _period == StatsPeriod.week
                              ? 'Votre rythme de livraison'
                              : _period == StatsPeriod.month
                              ? 'Votre rythme sur le mois'
                              : 'Votre rythme sur l’année',
                          style: AppTextStyles.titleSmall,
                        ),
                        SizedBox(height: 18.h),
                        BarChart(data: data),
                        SizedBox(height: 10.h),
                        Text(
                          _period == StatsPeriod.week
                              ? 'Jeudi, votre journée la plus active.'
                              : _period == StatsPeriod.month
                              ? 'Livraisons par semaine · Novembre'
                              : 'Janvier → novembre · Décembre non commencé',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          value: '${data.distanceKm.toStringAsFixed(1)} km',
                          label: 'Distance parcourue',
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _MetricTile(
                          value: '${data.onTimePercent} %',
                          label: 'Livraisons à l’heure',
                        ),
                      ),
                    ],
                  ),
                  if (_period == StatsPeriod.week) ...[
                    SizedBox(height: 12.h),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('À l’heure, tout simplement.'),
                          SizedBox(height: 8.h),
                          Text(
                            '36 / 38',
                            style: AppTextStyles.titleLarge.copyWith(
                              color: AppColors.deliveryGreen,
                            ),
                          ),
                          const LinearProgressIndicator(
                            value: .95,
                            color: AppColors.deliveryGreen,
                            backgroundColor: AppColors.mint,
                          ),
                          SizedBox(height: 6.h),
                          const Text(
                            '36 à l’heure · 2 en retard cette semaine',
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    SizedBox(height: 12.h),
                    AppButton(
                      text: _period == StatsPeriod.month
                          ? 'Voir le détail du mois →'
                          : 'Voir novembre en détail →',
                      type: AppButtonType.outlined,
                      onPressed: () =>
                          context.push(AppRoutes.distributorStatsDetail),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatNumber(int value) {
    final digits = value.toString();
    final result = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index != 0 && (digits.length - index) % 3 == 0) {
        result.write(' ');
      }
      result.write(digits[index]);
    }
    return result.toString();
  }
}

class BarChart extends StatelessWidget {
  const BarChart({super.key, required this.data});

  final StatsPeriode data;

  @override
  Widget build(BuildContext context) {
    final maxValue = data.chartValues.fold<int>(
      0,
      (maximum, value) => value > maximum ? value : maximum,
    );
    return SizedBox(
      height: 150.h,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(data.chartValues.length, (index) {
          final value = data.chartValues[index];
          final isFuture = value == 0;
          final selected = index == data.highlightedIndex;
          final barHeight = maxValue == 0 ? 0.0 : (value / maxValue) * 92.h;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 2.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    isFuture ? '' : '$value',
                    style: AppTextStyles.caption.copyWith(fontSize: 9.sp),
                  ),
                  SizedBox(height: 4.h),
                  Container(
                    height: isFuture
                        ? 5.h
                        : barHeight.clamp(5.h, 92.h).toDouble(),
                    decoration: BoxDecoration(
                      color: isFuture
                          ? AppColors.divider
                          : selected
                          ? AppColors.orange
                          : AppColors.nightBrown,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(5.r),
                      ),
                    ),
                  ),
                  SizedBox(height: 5.h),
                  Text(
                    data.chartLabels[index],
                    maxLines: 1,
                    style: AppTextStyles.caption.copyWith(fontSize: 9.sp),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class DistributorStatsDetailScreen extends StatelessWidget {
  const DistributorStatsDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<DistributorDataController>().repository;
    return FutureBuilder<StatsPeriode>(
      future: repo.getStats(StatsPeriod.month),
      builder: (context, snapshot) {
        final data = snapshot.data;
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppHeader(isDistributor: true),
                SizedBox(height: 18.h),
                PageTitle(
                  title: 'Détail des statistiques',
                  subtitle: data?.subtitle ?? 'Novembre 2026 · Au 24 novembre',
                ),
                SizedBox(height: 14.h),
                DarkCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${data?.deliveries ?? 152} livraisons'),
                      const Text('38 livraisons par semaine en moyenne'),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  'Répartition par semaine',
                  style: AppTextStyles.titleMedium,
                ),
                for (final (label, amount) in const [
                  ('1–7 novembre', 36),
                  ('8–14 novembre', 37),
                  ('15–21 novembre', 41),
                  ('22–24 novembre', 38),
                ])
                  AppCard(
                    margin: EdgeInsets.only(top: 8.h),
                    child: Row(
                      children: [
                        Expanded(child: Text(label)),
                        Text('$amount livraisons'),
                      ],
                    ),
                  ),
                SizedBox(height: 14.h),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Qualité de service',
                        style: AppTextStyles.titleSmall,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('À l’heure'),
                        trailing: const Text('145 / 152'),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Livraisons en retard'),
                        trailing: const Text('7'),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Distance parcourue'),
                        trailing: Text(
                          '${data?.distanceKm.toStringAsFixed(1) ?? '498,4'} km',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
                AppButton(
                  text: 'Retour à la vue Mois',
                  type: AppButtonType.outlined,
                  onPressed: () =>
                      context.go('${AppRoutes.distributorStats}?period=month'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTextStyles.titleMedium),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}
