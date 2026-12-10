import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latihan_009_aplikasi_mobile/core/theme/app_theme.dart';
import 'package:latihan_009_aplikasi_mobile/core/theme/theme_controller.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/app_header_bar.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/theme_toggle_button.dart';
import 'package:latihan_009_aplikasi_mobile/features/auth/presentation/pages/login_screen.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/repositories/notification_repository.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/presentation/pages/notification_detail_screen.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/repositories/profile_repository.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/usecases/profile_usecases.dart';
import 'package:latihan_009_aplikasi_mobile/models/app_notification.dart';
import 'package:latihan_009_aplikasi_mobile/models/user_profile.dart';

class _FakeProfileRepository implements ProfileRepository {
  UserProfile profile = const UserProfile(
    id: 1,
    email: 'test@example.com',
    role: 'mahasiswa',
  );

  @override
  Future<UserProfile> login() async => profile;

  @override
  Future<UserProfile> getProfile() async => profile;

  @override
  Future<UserProfile> updateProfile({
    required String name,
    required String nim,
    required String prodi,
    int? angkatan,
    String? phone,
  }) async {
    profile = UserProfile(
      id: profile.id,
      email: profile.email,
      name: name,
      nim: nim,
      prodi: prodi,
      angkatan: angkatan,
      phone: phone,
      role: profile.role,
    );
    return profile;
  }
}

class _FakeNotificationRepository implements NotificationRepository {
  int? lastReadId;
  bool markedAll = false;

  @override
  Future<NotificationPage> getNotifications({bool unreadOnly = false}) async {
    return NotificationPage(
      items: [
        AppNotification(
          id: 10,
          title: 'Pengumuman',
          body: 'Isi pengumuman',
          data: const {'kategori': 'info'},
          targetType: 'user',
          createdAt: DateTime(2026, 12, 10, 10, 0),
          isRead: false,
        ),
      ],
      unreadCount: 1,
    );
  }

  @override
  Future<void> markAllAsRead() async {
    markedAll = true;
  }

  @override
  Future<void> markAsRead(int notificationId) async {
    lastReadId = notificationId;
  }

  @override
  Future<void> registerDevice(String fcmToken) async {}

  @override
  Future<void> unregisterDevice(String fcmToken) async {}
}

void main() {
  group('UserProfile.fromJson', () {
    test('membaca semua field', () {
      final user = UserProfile.fromJson({
        'id': 6,
        'email': 'ani@gmail.com',
        'name': 'Ani',
        'nim': '2401001',
        'prodi': 'Teknik Informatika',
        'angkatan': 2024,
        'phone': '081234567890',
        'photo_url': null,
        'role': 'mahasiswa',
        'last_login_at': '2026-11-30T18:41:32',
      });
      expect(user.id, 6);
      expect(user.nim, '2401001');
      expect(user.angkatan, 2024);
      expect(user.lastLoginAt, DateTime(2026, 11, 30, 18, 41, 32));
      expect(user.isComplete, isTrue);
      expect(user.initial, 'A');
    });

    test('profil belum lengkap jika NIM kosong & initial aman jika name kosong', () {
      final user = UserProfile.fromJson({
        'id': 1,
        'email': 'baru@gmail.com',
        'name': '   ',
        'role': 'mahasiswa',
      });
      expect(user.isComplete, isFalse);
      expect(user.displayName, 'baru@gmail.com');
      expect(user.initial, 'B');
    });
  });

  test('AppNotification.fromJson & toDetailMap menyertakan image', () {
    final n = AppNotification.fromJson({
      'id': 3,
      'title': 'Hai',
      'body': 'Isi',
      'image_url': 'https://picsum.photos/600/300',
      'data': {'kategori': 'pengumuman'},
      'target_type': 'user',
      'created_at': '2026-11-30T18:41:33',
      'is_read': false,
      'read_at': null,
    });
    expect(n.isRead, isFalse);
    expect(n.data['kategori'], 'pengumuman');
    final map = n.toDetailMap();
    expect(map['notification_id'], '3');
    expect(map['image'], 'https://picsum.photos/600/300');
  });

  group('Domain UseCases', () {
    test('UpdateProfileUseCase memperbarui profil lewat repository', () async {
      final repo = _FakeProfileRepository();
      final updateProfile = UpdateProfileUseCase(repo);

      final updated = await updateProfile(
        name: 'Budi',
        nim: '2401002',
        prodi: 'Sistem Informasi',
        angkatan: 2024,
      );

      expect(updated.isComplete, isTrue);
      expect(updated.displayName, 'Budi');
      expect(updated.nim, '2401002');
    });

    test('MarkNotificationReadUseCase meneruskan id ke repository', () async {
      final repo = _FakeNotificationRepository();
      final markRead = MarkNotificationReadUseCase(repo);

      await markRead(42);
      expect(repo.lastReadId, 42);
    });
  });

  group('UI & Theme Widgets', () {
    testWidgets('ThemeToggleButton beralih antara mode siang dan malam',
        (tester) async {
      ThemeController.mode.value = ThemeMode.light;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: Scaffold(
            appBar: AppBar(actions: const [ThemeToggleButton()]),
          ),
        ),
      );

      expect(find.byIcon(Icons.dark_mode), findsOneWidget);
      await tester.tap(find.byType(ThemeToggleButton));
      await tester.pumpAndSettle();

      expect(ThemeController.isDark, isTrue);
      expect(find.byIcon(Icons.light_mode), findsOneWidget);
      ThemeController.mode.value = ThemeMode.light;
    });

    testWidgets('NotificationDetailScreen merender judul, body, dan payload',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const NotificationDetailScreen(
            data: {
              'title': 'Pengumuman UTS',
              'body': 'Jadwal sudah terbit',
              'kategori': 'akademik',
            },
          ),
        ),
      );

      expect(find.text('Pengumuman UTS'), findsOneWidget);
      expect(find.text('Jadwal sudah terbit'), findsOneWidget);
      expect(find.text('kategori'), findsOneWidget);
      expect(find.text('akademik'), findsOneWidget);
    });

    testWidgets('LoginScreen merender form, animasi, dan toggle password',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const LoginScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 950));

      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byIcon(Icons.visibility), findsOneWidget);
    });

    testWidgets('AppHeaderBar menampilkan judul, subtitle, dan aksi pill',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            appBar: AppHeaderBar(
              title: 'Dashboard',
              subtitle: 'Akun & Notifikasi',
              leadingIcon: Icons.notifications_active_rounded,
              centerTitle: false,
              actions: [
                AppBarActionButton(
                  tooltip: 'Notif',
                  icon: const Icon(Icons.notifications_rounded),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Akun & Notifikasi'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_rounded), findsOneWidget);
      expect(find.byIcon(Icons.dark_mode), findsOneWidget);
    });
  });
}
