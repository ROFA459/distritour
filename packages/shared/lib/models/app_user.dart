enum UserRole { client, merchant, driver, admin }

class AppUser {
  const AppUser({required this.role});

  final UserRole role;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final value = json['role'];
    if (value is String) {
      final role = switch (value) {
        'client' => UserRole.merchant,
        'livreur' => UserRole.driver,
        'merchant' => UserRole.merchant,
        'driver' => UserRole.driver,
        'admin' => UserRole.admin,
        _ => null,
      };
      if (role != null) return AppUser(role: role);
    }
    throw const FormatException('Le rôle du compte est absent ou invalide.');
  }
}
