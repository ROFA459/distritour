/// Type d'application (Client ou Commerçant)
enum AppType { client, merchant }

/// Configuration de l'environnement de l'application
class AppConfig {
  final AppType appType;
  final String appTitle;

  const AppConfig({
    required this.appType,
    required this.appTitle,
  });

  bool get isClient => appType == AppType.client;
  bool get isMerchant => appType == AppType.merchant;
}
