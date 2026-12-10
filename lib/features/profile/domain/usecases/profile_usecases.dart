import 'package:latihan_009_aplikasi_mobile/features/profile/domain/entities/user_profile.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/repositories/profile_repository.dart';

/// Mencatat login ke backend dan mengambil profil user.
class SyncLoginUseCase {
  final ProfileRepository _repository;
  const SyncLoginUseCase(this._repository);

  Future<UserProfile> call() => _repository.login();
}

/// Mengambil profil user yang sedang aktif.
class GetProfileUseCase {
  final ProfileRepository _repository;
  const GetProfileUseCase(this._repository);

  Future<UserProfile> call() => _repository.getProfile();
}

/// Memperbarui data profil mahasiswa ke backend.
class UpdateProfileUseCase {
  final ProfileRepository _repository;
  const UpdateProfileUseCase(this._repository);

  Future<UserProfile> call({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  }) {
    return _repository.updateProfile(
      name: name,
      nim: nim,
      prodi: prodi,
      angkatan: angkatan,
      phone: phone,
    );
  }
}
