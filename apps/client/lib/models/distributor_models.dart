enum StockStatus { available, low, outOfStock }

enum StatsPeriod { week, month, year }

class Arret {
  const Arret({
    required this.id,
    required this.commerce,
    required this.products,
    required this.distanceKm,
    this.latitude,
    this.longitude,
    this.isUrgent = false,
    this.isDelivered = false,
  });

  final String id;
  final String commerce;
  final List<String> products;
  final double distanceKm;
  final double? latitude;
  final double? longitude;
  final bool isUrgent;
  final bool isDelivered;

  int get productCount => products.length;
}

class Tournee {
  const Tournee({
    required this.stops,
    required this.distanceKm,
    required this.durationMinutes,
    this.isActive = true,
    this.deliveredStops = 0,
    this.distanceBeforeOptimizationKm,
    this.optimizationGainKm,
    this.routeSource,
    this.routeWarning,
  });

  final List<Arret> stops;
  final double distanceKm;
  final int? durationMinutes;
  final bool isActive;
  final int deliveredStops;
  final double? distanceBeforeOptimizationKm;
  final double? optimizationGainKm;
  final String? routeSource;
  final String? routeWarning;

  int get deliveredCount =>
      deliveredStops + stops.where((stop) => stop.isDelivered).length;
  int get totalStops => deliveredCount + remainingCount;
  int get remainingCount => stops.where((stop) => !stop.isDelivered).length;
}

class ProduitStock {
  const ProduitStock({
    required this.id,
    required this.name,
    required this.packaging,
    required this.quantity,
    required this.alertThreshold,
    required this.unit,
  });

  final String id;
  final String name;
  final String packaging;
  final int quantity;
  final int alertThreshold;
  final String unit;

  StockStatus get status {
    if (quantity == 0) return StockStatus.outOfStock;
    if (quantity <= alertThreshold) return StockStatus.low;
    return StockStatus.available;
  }

  ProduitStock copyWith({
    String? id,
    String? name,
    String? packaging,
    int? quantity,
    int? alertThreshold,
    String? unit,
  }) {
    return ProduitStock(
      id: id ?? this.id,
      name: name ?? this.name,
      packaging: packaging ?? this.packaging,
      quantity: quantity ?? this.quantity,
      alertThreshold: alertThreshold ?? this.alertThreshold,
      unit: unit ?? this.unit,
    );
  }
}

class StatsPeriode {
  const StatsPeriode({
    required this.period,
    required this.title,
    required this.deliveries,
    required this.distanceKm,
    required this.onTimePercent,
    required this.chartLabels,
    required this.chartValues,
    required this.highlightedIndex,
    this.subtitle,
  });

  final StatsPeriod period;
  final String title;
  final int deliveries;
  final double? distanceKm;
  final int? onTimePercent;
  final List<String> chartLabels;
  final List<int> chartValues;
  final int highlightedIndex;
  final String? subtitle;
}

class ProfilDistributeur {
  const ProfilDistributeur({
    required this.telephone,
    required this.vehicle,
    required this.capacityKg,
    required this.serviceArea,
    required this.maxSimultaneousRequests,
    this.serviceRadiusKm = 10,
  });

  final String telephone;
  final String vehicle;
  final int capacityKg;
  final String serviceArea;
  final int maxSimultaneousRequests;
  final int serviceRadiusKm;

  ProfilDistributeur copyWith({
    String? telephone,
    String? vehicle,
    int? capacityKg,
    String? serviceArea,
    int? maxSimultaneousRequests,
    int? serviceRadiusKm,
  }) {
    return ProfilDistributeur(
      telephone: telephone ?? this.telephone,
      vehicle: vehicle ?? this.vehicle,
      capacityKg: capacityKg ?? this.capacityKg,
      serviceArea: serviceArea ?? this.serviceArea,
      maxSimultaneousRequests:
          maxSimultaneousRequests ?? this.maxSimultaneousRequests,
      serviceRadiusKm: serviceRadiusKm ?? this.serviceRadiusKm,
    );
  }
}
