import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latihan_009_aplikasi_mobile/models/app_notification.dart';
import 'package:latihan_009_aplikasi_mobile/models/user_profile.dart';
import 'package:latihan_009_aplikasi_mobile/notification_detail_screen.dart';
import 'package:latihan_009_aplikasi_mobile/screens/login_screen.dart';
import 'package:latihan_009_aplikasi_mobile/theme_controller.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/app_header_bar.dart';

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

    test('profil belum lengkap jika NIM kosong & initial aman jika name kosong',
        () {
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
