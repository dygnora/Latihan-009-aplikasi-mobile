import 'package:latihan_009_aplikasi_mobile/features/profile/domain/entities/user_profile.dart';

/// DTO model data user dari API (`/api/me` & `/api/me/login`).
class UserProfileModel {
  final int id;
  final String email;
  final String? name;
  final String? nim;
  final String? prodi;
  final int? angkatan;
  final String? phone;
  final String? photoUrl;
  final String role;
  final DateTime? lastLoginAt;

  const UserProfileModel({
    required this.id,
    required this.email,
    this.name,
    this.nim,
    this.prodi,
    this.angkatan,
    this.phone,
    this.photoUrl,
    required this.role,
    this.lastLoginAt,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as int,
      email: json['email'] as String,
      name: json['name'] as String?,
      nim: json['nim'] as String?,
      prodi: json['prodi'] as String?,
      angkatan: json['angkatan'] as int?,
      phone: json['phone'] as String?,
      photoUrl: json['photo_url'] as String?,
      role: json['role'] as String? ?? 'mahasiswa',
      lastLoginAt: json['last_login_at'] == null
          ? null
          : DateTime.parse(json['last_login_at'] as String),
    );
  }

  UserProfile toEntity() => UserProfile(
        id: id,
        email: email,
        name: name,
        nim: nim,
        prodi: prodi,
        angkatan: angkatan,
        phone: phone,
        photoUrl: photoUrl,
        role: role,
        lastLoginAt: lastLoginAt,
      );
}
