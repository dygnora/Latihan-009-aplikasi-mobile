import 'package:latihan_009_aplikasi_mobile/features/profile/domain/entities/user_profile.dart';

/// Kontrak repository untuk autentikasi & manajemen profil pengguna ke backend.
abstract class ProfileRepository {
  Future<UserProfile> login();
  Future<UserProfile> getProfile();
  Future<UserProfile> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  });
}
