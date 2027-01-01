import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latihan_009_aplikasi_mobile/models/app_notification.dart';
import 'package:latihan_009_aplikasi_mobile/models/user_profile.dart';
import 'package:latihan_009_aplikasi_mobile/notification_detail_screen.dart';
import 'package:latihan_009_aplikasi_mobile/screens/login_screen.dart';
import 'package:latihan_009_aplikasi_mobile/screens/register_screen.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/chat_widgets.dart';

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

  group('UI Widgets', () {
    testWidgets('NotificationDetailScreen merender judul, body, dan payload',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: NotificationDetailScreen(
            data: {
              'title': 'Pengumuman UTS',
              'body': 'Jadwal sudah terbit',
              'kategori': 'akademik',
            },
          ),
        ),
      );

      expect(find.text('Detail Notifikasi'), findsOneWidget);
      expect(find.text('Pengumuman UTS'), findsOneWidget);
      expect(find.text('Jadwal sudah terbit'), findsOneWidget);
      expect(find.text('kategori'), findsOneWidget);
      expect(find.text('akademik'), findsOneWidget);
    });

    testWidgets('LoginScreen merender form, tombol daftar, dan toggle password',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(find.text('Login'), findsNWidgets(2));
      expect(find.text('Belum punya akun? Daftar'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();

      expect(find.byIcon(Icons.visibility), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();
      expect(find.text('Email dan password wajib diisi.'), findsOneWidget);

      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Akun'), findsOneWidget);
      expect(find.text('Buat Akun Baru'), findsOneWidget);
    });

    testWidgets('RegisterScreen memvalidasi form kosong & konfirmasi password',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: RegisterScreen(),
        ),
      );

      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pump();

      expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Password minimal 6 karakter'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Sari Dewi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'sari@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '123456',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Konfirmasi Password'),
        'abcdef',
      );

      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pump();

      expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);
    });

    test('ChatColors memakai palet hijau WhatsApp sesuai acuan', () {
      expect(ChatColors.primary, const Color(0xFF008069));
      expect(ChatColors.accent, const Color(0xFF25D366));
      expect(ChatColors.fab, const Color(0xFF1DAA61));
      expect(ChatColors.background, const Color(0xFFEFEAE2));
      expect(ChatColors.myBubble, const Color(0xFFD9FDD3));
      expect(ChatColors.readTick, const Color(0xFF53BDEB));
    });
  });
}
