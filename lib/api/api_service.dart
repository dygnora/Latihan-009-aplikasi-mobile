import 'package:latihan_009_aplikasi_mobile/core/di/service_locator.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/entities/app_notification.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/entities/user_profile.dart';

export 'package:latihan_009_aplikasi_mobile/core/errors/api_exception.dart';

/// Facade statis ke layer UseCase/Repository agar pemanggilan tetap ringkas & kompatibel.
class ApiService {
  ApiService._();

  static final ServiceLocator _di = ServiceLocator.instance;

  static Future<UserProfile> login() => _di.syncLogin();

  static Future<UserProfile> getProfile() => _di.getProfile();

  static Future<UserProfile> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  }) {
    return _di.updateProfile(
      name: name,
      nim: nim,
      prodi: prodi,
      angkatan: angkatan,
      phone: phone,
    );
  }

  static Future<void> registerDevice(String fcmToken) =>
      _di.registerDevice(fcmToken);

  static Future<void> unregisterDevice(String fcmToken) =>
      _di.unregisterDevice(fcmToken);

  static Future<NotificationPage> getNotifications({bool unreadOnly = false}) =>
      _di.getNotifications(unreadOnly: unreadOnly);

  static Future<void> markAsRead(int notificationId) =>
      _di.markNotificationRead(notificationId);

  static Future<void> markAllAsRead() => _di.markAllNotificationsRead();
}
