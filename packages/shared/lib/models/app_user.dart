enum UserRole { client, merchant, driver, admin }

class AppUser {
  const AppUser({required this.role});

  final UserRole role;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final value = json['role'];
    if (value is String) {
      for (final role in UserRole.values) {
        if (role.name == value) return AppUser(role: role);
      }
    }
    throw const FormatException('Le rôle du compte est absent ou invalide.');
  }
}
