import 'package:latihan_009_aplikasi_mobile/core/network/api_client.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/data/datasources/notification_remote_datasource.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/repositories/notification_repository.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/repositories/profile_repository.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/usecases/profile_usecases.dart';

/// Service locator ringan untuk dependency injection antar layer.
class ServiceLocator {
  ServiceLocator._();

  static final ServiceLocator instance = ServiceLocator._();

  ApiClient? _apiClient;
  ProfileRepository? _profileRepository;
  NotificationRepository? _notificationRepository;

  ApiClient get apiClient => _apiClient ??= ApiClient();

  ProfileRepository get profileRepository => _profileRepository ??=
      ProfileRepositoryImpl(ProfileRemoteDataSourceImpl(apiClient));

  NotificationRepository get notificationRepository =>
      _notificationRepository ??= NotificationRepositoryImpl(
        NotificationRemoteDataSourceImpl(apiClient),
      );

  SyncLoginUseCase get syncLogin => SyncLoginUseCase(profileRepository);
  GetProfileUseCase get getProfile => GetProfileUseCase(profileRepository);
  UpdateProfileUseCase get updateProfile =>
      UpdateProfileUseCase(profileRepository);

  RegisterDeviceUseCase get registerDevice =>
      RegisterDeviceUseCase(notificationRepository);
  UnregisterDeviceUseCase get unregisterDevice =>
      UnregisterDeviceUseCase(notificationRepository);
  GetNotificationsUseCase get getNotifications =>
      GetNotificationsUseCase(notificationRepository);
  MarkNotificationReadUseCase get markNotificationRead =>
      MarkNotificationReadUseCase(notificationRepository);
  MarkAllNotificationsReadUseCase get markAllNotificationsRead =>
      MarkAllNotificationsReadUseCase(notificationRepository);
}
