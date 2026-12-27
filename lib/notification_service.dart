import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:latihan_009_aplikasi_mobile/api/api_service.dart';
import 'package:latihan_009_aplikasi_mobile/firebase_options.dart';
import 'package:latihan_009_aplikasi_mobile/notification_detail_screen.dart';
import 'package:latihan_009_aplikasi_mobile/screens/chat_room_screen.dart';

/// Kunci global Navigator untuk navigasi dari luar widget (saat notifikasi diklik).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Handler top-level wajib `@pragma('vm:entry-point')` untuk pesan background / terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM] Pesan BACKGROUND: ${message.messageId}');
  debugPrint('[FCM] Data: ${message.data}');
}

class NotificationService {
  NotificationService._();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  static final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();

  /// Stream siaran saat pesan masuk ketika aplikasi sedang dibuka (foreground).
  static Stream<RemoteMessage> get onForegroundMessage =>
      _foregroundController.stream;

  /// Mengambil FCM token device untuk didaftarkan ke backend.
  static Future<String?> getToken() async {
    try {
      // ignore: deprecated_member_use
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('[FCM] Gagal mengambil token: $e');
      return null;
    }
  }

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'Notifikasi Penting',
    description: 'Channel untuk notifikasi dari Firebase Cloud Messaging',
    importance: Importance.max,
  );

  static Future<void> init() async {
    // 1. Inisialisasi local notifications + channel terlebih dahulu
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _localNotif.initialize(
      settings: const InitializationSettings(android: androidInit),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          _openDetail(jsonDecode(response.payload!) as Map<String, dynamic>);
        }
      },
    );
    await _localNotif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // 2. Daftarkan listener FCM SEBELUM call jaringan (subscribeToTopic/getToken)
    // agar event klik notifikasi tidak pernah terlewat atau terblokir.
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[FCM] Dibuka dari BACKGROUND');
      _openDetail(_messageToMap(message));
    });

    // 3. Cek apakah aplikasi dibuka dari notifikasi saat kondisi MATI (terminated)
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('[FCM] Dibuka dari kondisi MATI (terminated)');
      _openDetail(_messageToMap(initialMessage));
    }

    final launchDetails = await _localNotif.getNotificationAppLaunchDetails();
    final payload = launchDetails?.notificationResponse?.payload;
    if ((launchDetails?.didNotificationLaunchApp ?? false) && payload != null) {
      _openDetail(jsonDecode(payload) as Map<String, dynamic>);
    }

    // 4. Minta izin notifikasi & dengarkan refresh token
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('[FCM] Status izin: ${settings.authorizationStatus}');
    } catch (e) {
      debugPrint('[FCM] Gagal meminta izin: $e');
    }

    // ignore: deprecated_member_use
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('[FCM] TOKEN BARU: $newToken');
      if (FirebaseAuth.instance.currentUser != null) {
        try {
          await ApiService.registerDevice(newToken);
        } on ApiException catch (e) {
          debugPrint('[API] Gagal memperbarui token: $e');
        }
      }
    });

    // 5. Ambil token & subscribe topic tanpa memblokir listener di atas
    unawaited(_initTokenAndTopic());
  }

  static Future<void> _initTokenAndTopic() async {
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      debugPrint('[FCM] TOKEN: $token');
    } catch (e) {
      debugPrint('[FCM] Gagal mengambil token: $e');
    }

    try {
      await _messaging.subscribeToTopic('kelas');
    } catch (e) {
      debugPrint('[FCM] Gagal subscribe topic kelas: $e');
    }
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    debugPrint('[FCM] Pesan FOREGROUND: ${message.notification?.title}');
    _foregroundController.add(message);

    final notification = message.notification;
    if (notification == null) return; // contoh: chat_read (data-only)

    // [Materi 11] Pesan dari chat yang SEDANG DIBUKA -> tidak perlu pop-up,
    // ruang chat sudah memperbarui dirinya lewat stream di atas.
    final isChat = message.data['type'] == 'chat';
    if (isChat &&
        message.data['chat_id'] == '${ChatRoomScreen.activeChatId}') {
      return;
    }

    final title = notification.title ?? message.data['title']?.toString();
    final body = notification.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    final imageUrl = _extractImageUrl(message);
    debugPrint('[FCM] Foreground imageUrl: $imageUrl');

    final imagePath =
        imageUrl == null ? null : await _downloadImageToTempFile(imageUrl);
    final bitmap = imagePath == null ? null : FilePathAndroidBitmap(imagePath);

    final fallbackId =
        (message.messageId ?? '${DateTime.now().microsecondsSinceEpoch}')
                .hashCode &
            0x7fffffff;
    final notifId = isChat
        ? (100000 + (int.tryParse('${message.data['chat_id']}') ?? 0))
        : fallbackId;

    final androidDetails = AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      largeIcon: bitmap,
      styleInformation: bitmap != null
          ? BigPictureStyleInformation(
              bitmap,
              largeIcon: bitmap,
              hideExpandedLargeIcon: true,
              showBigPictureWhenCollapsed: true,
              contentTitle: title,
              summaryText: body,
            )
          : null,
    );

    final payloadJson = jsonEncode(_messageToMap(message));
    try {
      await _localNotif.show(
        id: notifId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(android: androidDetails),
        payload: payloadJson,
      );
    } catch (e) {
      debugPrint('[FCM] Gagal tampilkan notifikasi bergambar, fallback teks: $e');
      await _localNotif.show(
        id: notifId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: payloadJson,
      );
    }
  }

  static String? _extractImageUrl(RemoteMessage message) {
    final raw = message.notification?.android?.imageUrl ??
        message.notification?.apple?.imageUrl ??
        message.data['image']?.toString() ??
        message.data['image_url']?.toString();
    final trimmed = raw?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
  }

  /// Mengunduh gambar ke file sementara agar `FilePathAndroidBitmap`
  /// menghindari batas ukuran IPC MethodChannel / Binder Android.
  static Future<String?> _downloadImageToTempFile(String url) async {
    try {
      final response = await http
          .get(Uri.parse(url), headers: const {'Accept': 'image/*'})
          .timeout(const Duration(seconds: 4));
      debugPrint(
        '[FCM] Download gambar status=${response.statusCode} bytes=${response.bodyBytes.length}',
      );
      final contentType = response.headers['content-type']?.toLowerCase() ?? '';
      if (response.statusCode == 200 &&
          response.bodyBytes.isNotEmpty &&
          (contentType.isEmpty || contentType.startsWith('image/'))) {
        final file = File(
          '${Directory.systemTemp.path}/fcm_img_${DateTime.now().microsecondsSinceEpoch}.img',
        );
        await file.writeAsBytes(response.bodyBytes, flush: true);
        return file.path;
      }
    } catch (e) {
      debugPrint('[FCM] Gagal mengunduh gambar notifikasi: $e');
    }
    return null;
  }

  /// Menggabungkan title, body, imageUrl, dan data payload menjadi satu Map.
  static Map<String, dynamic> _messageToMap(RemoteMessage message) {
    final imageUrl = _extractImageUrl(message);

    return {
      ...message.data,
      'title': message.notification?.title ??
          message.data['title']?.toString() ??
          '-',
      'body': message.notification?.body ??
          message.data['body']?.toString() ??
          '-',
      'image': ?imageUrl,
    };
  }

  static void _openDetail(Map<String, dynamic> data, {int retries = 10}) {
    final nav = navigatorKey.currentState;
    if (nav != null) {
      final Widget page;
      if (data['type'] == 'chat') {
        final chatId = int.tryParse('${data['chat_id'] ?? ''}');
        if (chatId == null) return;
        if (ChatRoomScreen.activeChatId == chatId) return; // sudah terbuka
        page = ChatRoomScreen(
          chatId: chatId,
          title: '${data['chat_title'] ?? data['title'] ?? 'Chat'}',
          avatarSeed: int.tryParse('${data['sender_id'] ?? ''}') ?? chatId,
        );
      } else {
        page = NotificationDetailScreen(data: data);
      }
      nav.push(MaterialPageRoute(builder: (_) => page));
      return;
    }

    if (retries <= 0) {
      debugPrint('[FCM] Navigator belum siap untuk membuka detail notifikasi');
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openDetail(data, retries: retries - 1);
    });
  }
}
