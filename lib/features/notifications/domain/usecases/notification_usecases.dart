import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/entities/app_notification.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/repositories/notification_repository.dart';

class RegisterDeviceUseCase {
  final NotificationRepository _repository;
  const RegisterDeviceUseCase(this._repository);

  Future<void> call(String fcmToken) => _repository.registerDevice(fcmToken);
}

class UnregisterDeviceUseCase {
  final NotificationRepository _repository;
  const UnregisterDeviceUseCase(this._repository);

  Future<void> call(String fcmToken) => _repository.unregisterDevice(fcmToken);
}

class GetNotificationsUseCase {
  final NotificationRepository _repository;
  const GetNotificationsUseCase(this._repository);

  Future<NotificationPage> call({bool unreadOnly = false}) =>
      _repository.getNotifications(unreadOnly: unreadOnly);
}

class MarkNotificationReadUseCase {
  final NotificationRepository _repository;
  const MarkNotificationReadUseCase(this._repository);

  Future<void> call(int notificationId) =>
      _repository.markAsRead(notificationId);
}

class MarkAllNotificationsReadUseCase {
  final NotificationRepository _repository;
  const MarkAllNotificationsReadUseCase(this._repository);

  Future<void> call() => _repository.markAllAsRead();
}
