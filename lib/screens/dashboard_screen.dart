import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/api/api_service.dart';
import 'package:latihan_009_aplikasi_mobile/fcm_token_card.dart';
import 'package:latihan_009_aplikasi_mobile/models/user_profile.dart';
import 'package:latihan_009_aplikasi_mobile/notification_service.dart';
import 'package:latihan_009_aplikasi_mobile/screens/chat_list_screen.dart';
import 'package:latihan_009_aplikasi_mobile/screens/inbox_screen.dart';
import 'package:latihan_009_aplikasi_mobile/screens/profile_screen.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/app_header_bar.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/common_widgets.dart';

/// Dashboard setelah login:
///   1. POST /api/me/login                 -> user tercatat di MySQL, profil diambil
///   2. POST /api/me/devices               -> FCM token HP ini didaftarkan ke backend
///   3. GET  /api/me/notifications?unread=1 -> jumlah belum dibaca (badge)
///   4. GET  /api/me/chats                 -> jumlah pesan chat belum dibaca ([Materi 11])
class DashboardScreen extends StatefulWidget {
  final User user;

  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<UserProfile> _profileFuture;
  int _unread = 0;
  int _chatUnread = 0;
  StreamSubscription? _messageSub;

  @override
  void initState() {
    super.initState();
    _profileFuture = _syncWithBackend();
    _messageSub =
        NotificationService.onForegroundMessage.listen((_) => _loadUnread());
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    super.dispose();
  }

  Future<UserProfile> _syncWithBackend() async {
    final profile = await ApiService.login();

    try {
      final token = await NotificationService.getToken();
      if (token != null) await ApiService.registerDevice(token);
    } on ApiException catch (e) {
      debugPrint('[API] Gagal mendaftarkan device: $e');
    }

    _loadUnread();
    return profile;
  }

  Future<void> _loadUnread() async {
    try {
      final page = await ApiService.getNotifications(unreadOnly: true);
      if (mounted) setState(() => _unread = page.unreadCount);
    } on ApiException catch (e) {
      debugPrint('[API] Gagal memuat jumlah belum dibaca: $e');
    }
    try {
      final chats = await ApiService.getChats();
      if (mounted) setState(() => _chatUnread = chats.totalUnread);
    } on ApiException catch (e) {
      debugPrint('[API] Gagal memuat chat belum dibaca: $e');
    }
  }

  void _retry() => setState(() => _profileFuture = _syncWithBackend());

  Future<void> _logout() async {
    try {
      final token = await NotificationService.getToken();
      if (token != null) await ApiService.unregisterDevice(token);
    } on ApiException catch (e) {
      debugPrint('[API] Gagal menghapus device: $e');
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _openProfile(UserProfile profile) async {
    final updated = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(profile: profile)),
    );
    if (updated != null) {
      setState(() => _profileFuture = Future.value(updated));
    }
  }

  Future<void> _openInbox() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InboxScreen()),
    );
    _loadUnread();
  }

  Future<void> _openChats() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatListScreen()),
    );
    _loadUnread();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppHeaderBar(
        title: 'Dashboard',
        subtitle: 'Akun & Notifikasi',
        leadingIcon: Icons.notifications_active_rounded,
        centerTitle: false,
        actions: [
          Semantics(
            label: 'Chat, $_chatUnread belum dibaca',
            button: true,
            child: AppBarActionButton(
              tooltip: 'Chat',
              onPressed: _openChats,
              icon: Badge(
                isLabelVisible: _chatUnread > 0,
                label: Text('$_chatUnread'),
                child: const Icon(Icons.chat_rounded),
              ),
            ),
          ),
          Semantics(
            label: 'Kotak Masuk, $_unread belum dibaca',
            button: true,
            child: AppBarActionButton(
              tooltip: 'Kotak Masuk',
              onPressed: _openInbox,
              icon: Badge(
                isLabelVisible: _unread > 0,
                label: Text('$_unread'),
                child: const Icon(Icons.notifications_rounded),
              ),
            ),
          ),
          Semantics(
            label: 'Logout',
            button: true,
            child: AppBarActionButton(
              tooltip: 'Logout',
              onPressed: _logout,
              backgroundColor: isDark
                  ? Colors.red.shade900.withAlpha(80)
                  : Colors.red.shade50,
              foregroundColor:
                  isDark ? Colors.red.shade200 : Colors.red.shade700,
              icon: const Icon(Icons.logout_rounded),
            ),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: FutureBuilder<UserProfile>(
          future: _profileFuture,
          builder: (context, snapshot) {
            Widget child;
            if (snapshot.connectionState == ConnectionState.waiting) {
              child = const Center(
                key: ValueKey('loading'),
                child: CircularProgressIndicator(),
              );
            } else if (snapshot.hasError) {
              child = ErrorStateView(
                key: const ValueKey('error'),
                message: snapshot.error.toString(),
                onRetry: _retry,
              );
            } else {
              child = _buildProfile(snapshot.data!);
            }

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: child,
            );
          },
        ),
      ),
    );
  }

  Widget _buildProfile(UserProfile profile) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final photo = profile.photoUrl ?? widget.user.photoURL;

    return ListView(
      key: ValueKey('profile-${profile.id}'),
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: CircleAvatar(
            radius: 48,
            backgroundColor: isDark
                ? Colors.amber.shade900.withAlpha(130)
                : Colors.amber.shade100,
            backgroundImage: photo != null ? NetworkImage(photo) : null,
            child: photo == null
                ? Text(
                    profile.initial,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? Colors.amber.shade200
                          : Colors.amber.shade900,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          profile.displayName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          profile.email,
          textAlign: TextAlign.center,
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        if (!profile.isComplete)
          Card(
            color: isDark
                ? Colors.amber.shade900.withAlpha(80)
                : Colors.amber.shade50,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: isDark ? Colors.amber.shade700 : Colors.amber.shade300,
              ),
            ),
            child: ListTile(
              leading: Icon(
                Icons.info_outline,
                color: isDark ? Colors.amber.shade300 : Colors.amber.shade800,
              ),
              title: const Text(
                'Lengkapi profil Anda',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text('NIM dan Program Studi belum diisi'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openProfile(profile),
            ),
          ),
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            children: [
              _row(Icons.badge_rounded, 'NIM', profile.nim),
              _row(Icons.school_rounded, 'Program Studi', profile.prodi),
              _row(
                Icons.calendar_today_rounded,
                'Angkatan',
                profile.angkatan?.toString(),
              ),
              _row(Icons.phone_rounded, 'No. HP', profile.phone),
              _row(Icons.verified_user_rounded, 'Role', profile.role),
              const Divider(height: 1),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.amber.shade900.withAlpha(90)
                        : Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    color: colorScheme.primary,
                    size: 18,
                  ),
                ),
                title: const Text(
                  'Ubah profil',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openProfile(profile),
              ),
            ],
          ),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.amber.shade900.withAlpha(90)
                    : Colors.amber.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.chat_rounded, color: colorScheme.primary),
            ),
            title: const Text(
              'Chat',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              _chatUnread > 0
                  ? '$_chatUnread pesan belum dibaca'
                  : 'Kirim pesan ke teman & dosen',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _openChats,
          ),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.amber.shade900.withAlpha(90)
                    : Colors.amber.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.inbox_rounded, color: colorScheme.primary),
            ),
            title: const Text(
              'Kotak Masuk',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              _unread > 0 ? '$_unread belum dibaca' : 'Semua sudah dibaca',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _openInbox,
          ),
        ),
        ExpansionTile(
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.amber.shade900.withAlpha(90)
                  : Colors.amber.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.vpn_key_rounded, color: colorScheme.primary),
          ),
          title: const Text('Info teknis: FCM Token'),
          children: const [FcmTokenCard()],
        ),
      ],
    );
  }

  Widget _row(IconData icon, String label, String? value) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 18, color: colorScheme.primary),
      title: Text(
        label,
        style: TextStyle(color: colorScheme.onSurfaceVariant),
      ),
      trailing: Text(
        (value != null && value.isNotEmpty) ? value : '-',
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
    );
  }
}
