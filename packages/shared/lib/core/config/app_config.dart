/// Type d'application DistriTour.
enum AppType { driver, merchant }

/// Configuration de l'environnement de l'application
class AppConfig {
  final AppType appType;
  final String appTitle;

  const AppConfig({
    required this.appType,
    required this.appTitle,
  });

  bool get isDriver => appType == AppType.driver;
  bool get isMerchant => appType == AppType.merchant;
}
