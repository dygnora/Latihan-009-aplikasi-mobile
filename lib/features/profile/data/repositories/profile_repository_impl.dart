import 'package:latihan_009_aplikasi_mobile/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/entities/user_profile.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/repositories/profile_repository.dart';

/// Implementasi [ProfileRepository] yang memetakan DTO menjadi entitas domain.
class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource _remoteDataSource;
  const ProfileRepositoryImpl(this._remoteDataSource);

  @override
  Future<UserProfile> login() async {
    final model = await _remoteDataSource.login();
    return model.toEntity();
  }

  @override
  Future<UserProfile> getProfile() async {
    final model = await _remoteDataSource.getProfile();
    return model.toEntity();
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  }) async {
    final model = await _remoteDataSource.updateProfile(
      name: name,
      nim: nim,
      prodi: prodi,
      angkatan: angkatan,
      phone: phone,
    );
    return model.toEntity();
  }
}
