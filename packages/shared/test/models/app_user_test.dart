import 'package:distritour_shared/models/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parse les rôles commerçant et livreur', () {
    expect(AppUser.fromJson({'role': 'merchant'}).role, UserRole.merchant);
    expect(AppUser.fromJson({'role': 'client'}).role, UserRole.merchant);
    expect(AppUser.fromJson({'role': 'driver'}).role, UserRole.driver);
    expect(AppUser.fromJson({'role': 'livreur'}).role, UserRole.driver);
  });

  test('rejette un rôle absent ou inconnu', () {
    expect(() => AppUser.fromJson({}), throwsFormatException);
    expect(() => AppUser.fromJson({'role': 'unknown'}), throwsFormatException);
  });
}
