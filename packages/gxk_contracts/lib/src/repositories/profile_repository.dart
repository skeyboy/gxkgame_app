import '../models/membership_models.dart';

/// User profile editing and password change contract.
abstract interface class ProfileRepository {
  /// `GET /auth/userInfo`.
  Future<UserProfile> fetchProfile();

  /// `POST /auth/saveUser` — passwords, when present, must be encrypted.
  Future<void> saveProfile({required String name, String? email});

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  });
}
