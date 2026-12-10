import 'package:latihan_009_aplikasi_mobile/core/network/api_client.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/data/models/user_profile_model.dart';

/// Sumber data remote untuk endpoint profil (`/api/me`).
abstract class ProfileRemoteDataSource {
  Future<UserProfileModel> login();
  Future<UserProfileModel> getProfile();
  Future<UserProfileModel> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  });
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final ApiClient _client;
  const ProfileRemoteDataSourceImpl(this._client);

  @override
  Future<UserProfileModel> login() async {
    final json = await _client.send('POST', '/me/login');
    return UserProfileModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  @override
  Future<UserProfileModel> getProfile() async {
    final json = await _client.send('GET', '/me');
    return UserProfileModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  @override
  Future<UserProfileModel> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  }) async {
    final json = await _client.send('PUT', '/me', body: {
      'name': name,
      'nim': nim,
      'prodi': prodi,
      'angkatan': angkatan,
      'phone': phone,
    });
    return UserProfileModel.fromJson(json['data'] as Map<String, dynamic>);
  }
}
