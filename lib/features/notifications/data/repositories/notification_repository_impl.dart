import 'package:latihan_009_aplikasi_mobile/features/notifications/data/datasources/notification_remote_datasource.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/entities/app_notification.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/repositories/notification_repository.dart';

/// Implementasi [NotificationRepository] yang memetakan DTO ke domain entity.
class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource _remoteDataSource;
  const NotificationRepositoryImpl(this._remoteDataSource);

  @override
  Future<void> registerDevice(String fcmToken) =>
      _remoteDataSource.registerDevice(fcmToken);

  @override
  Future<void> unregisterDevice(String fcmToken) =>
      _remoteDataSource.unregisterDevice(fcmToken);

  @override
  Future<NotificationPage> getNotifications({bool unreadOnly = false}) async {
    final result =
        await _remoteDataSource.getNotifications(unreadOnly: unreadOnly);
    return NotificationPage(
      items: result.items.map((m) => m.toEntity()).toList(),
      unreadCount: result.unreadCount,
    );
  }

  @override
  Future<void> markAsRead(int notificationId) =>
      _remoteDataSource.markAsRead(notificationId);

  @override
  Future<void> markAllAsRead() => _remoteDataSource.markAllAsRead();
}
