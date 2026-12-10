import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/entities/app_notification.dart';

/// DTO model notifikasi dari backend (`/api/me/notifications`).
class AppNotificationModel {
  final int id;
  final String title;
  final String body;
  final String? imageUrl;
  final Map<String, dynamic> data;
  final String targetType;
  final DateTime createdAt;
  final bool isRead;

  const AppNotificationModel({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    required this.data,
    required this.targetType,
    required this.createdAt,
    required this.isRead,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    return AppNotificationModel(
      id: json['id'] as int,
      title: json['title'] as String,
      body: json['body'] as String,
      imageUrl: json['image_url'] as String?,
      data: Map<String, dynamic>.from(json['data'] as Map? ?? {}),
      targetType: json['target_type'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      isRead: json['is_read'] as bool,
    );
  }

  AppNotification toEntity() => AppNotification(
        id: id,
        title: title,
        body: body,
        imageUrl: imageUrl,
        data: data,
        targetType: targetType,
        createdAt: createdAt,
        isRead: isRead,
      );
}
