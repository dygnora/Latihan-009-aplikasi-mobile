import 'package:flutter/foundation.dart';
import 'package:latihan_009_aplikasi_mobile/core/network/api_client.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/data/models/app_notification_model.dart';

/// Sumber data remote untuk endpoint device & notifikasi (`/api/me/...`).
abstract class NotificationRemoteDataSource {
  Future<void> registerDevice(String fcmToken);
  Future<void> unregisterDevice(String fcmToken);
  Future<({List<AppNotificationModel> items, int unreadCount})>
      getNotifications({bool unreadOnly = false});
  Future<void> markAsRead(int notificationId);
  Future<void> markAllAsRead();
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final ApiClient _client;
  const NotificationRemoteDataSourceImpl(this._client);

  @override
  Future<void> registerDevice(String fcmToken) async {
    await _client.send('POST', '/me/devices', body: {
      'fcm_token': fcmToken,
      'platform': defaultTargetPlatform.name,
    });
  }

  @override
  Future<void> unregisterDevice(String fcmToken) async {
    await _client.send('DELETE', '/me/devices/${Uri.encodeComponent(fcmToken)}');
  }

  @override
  Future<({List<AppNotificationModel> items, int unreadCount})>
      getNotifications({bool unreadOnly = false}) async {
    final query = unreadOnly ? '?unread=1' : '';
    final json = await _client.send('GET', '/me/notifications$query');
    final items = (json['data'] as List)
        .map((item) =>
            AppNotificationModel.fromJson(item as Map<String, dynamic>))
        .toList();
    return (items: items, unreadCount: json['unread_count'] as int);
  }

  @override
  Future<void> markAsRead(int notificationId) async {
    await _client.send('PATCH', '/me/notifications/$notificationId/read');
  }

  @override
  Future<void> markAllAsRead() async {
    await _client.send('PATCH', '/me/notifications/read-all');
  }
}
