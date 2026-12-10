import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/entities/app_notification.dart';

/// Kontrak repository untuk manajemen device FCM dan kotak masuk notifikasi.
abstract class NotificationRepository {
  Future<void> registerDevice(String fcmToken);
  Future<void> unregisterDevice(String fcmToken);
  Future<NotificationPage> getNotifications({bool unreadOnly = false});
  Future<void> markAsRead(int notificationId);
  Future<void> markAllAsRead();
}
