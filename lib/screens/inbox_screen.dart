import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/api/api_service.dart';
import 'package:latihan_009_aplikasi_mobile/models/app_notification.dart';
import 'package:latihan_009_aplikasi_mobile/notification_detail_screen.dart';
import 'package:latihan_009_aplikasi_mobile/notification_service.dart';

/// Kotak Masuk -> GET /api/me/notifications
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  late Future<NotificationPage> _future;
  bool _unreadOnly = false;
  StreamSubscription? _pushSub;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _future = ApiService.getNotifications();
    // Auto-refresh saat ada notifikasi masuk ketika aplikasi dibuka
    _pushSub = NotificationService.onForegroundMessage.listen((message) {
      final type = message.data['type'];
      if (type != 'chat' && type != 'chat_read' && mounted) {
        _reload();
      }
    });
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (mounted) _reload();
      },
    );
  }

  @override
  void dispose() {
    _pushSub?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = ApiService.getNotifications(unreadOnly: _unreadOnly);
    setState(() => _future = future);
    await future;
  }

  Future<void> _markAllRead() async {
    try {
      await ApiService.markAllAsRead();
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _open(AppNotification n) async {
    // Halaman detail yang sama dengan saat notifikasi push di-klik.
    // Di dalamnya otomatis memanggil PATCH .../read
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationDetailScreen(data: n.toDetailMap()),
      ),
    );
    _reload(); // perbarui status "dibaca"
  }

  String _formatTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'baru saja';
    if (diff.inHours < 1) return '${diff.inMinutes} menit lalu';
    if (diff.inDays < 1) return '${diff.inHours} jam lalu';
    return '${t.day}/${t.month}/${t.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kotak Masuk'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: 'Tandai semua dibaca',
            onPressed: _markAllRead,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Belum dibaca saja'),
                  selected: _unreadOnly,
                  onSelected: (value) {
                    _unreadOnly = value;
                    _reload();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<NotificationPage>(
              future: _future,
              builder: (context, snapshot) {
                // 1. LOADING
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                // 2. ERROR
                if (snapshot.hasError) {
                  return _ErrorView(
                    message: snapshot.error.toString(),
                    onRetry: _reload,
                  );
                }
                // 3. DATA
                final items = snapshot.data!.items;
                return RefreshIndicator(
                  onRefresh: _reload,
                  child: items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            Center(child: Text('Belum ada notifikasi')),
                          ],
                        )
                      : ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final n = items[i];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: n.isRead
                                    ? Colors.grey.shade300
                                    : Colors.blue,
                                child: Icon(
                                  n.isRead
                                      ? Icons.drafts
                                      : Icons.mark_email_unread,
                                  color: n.isRead ? Colors.grey : Colors.white,
                                ),
                              ),
                              title: Text(
                                n.title,
                                style: TextStyle(
                                  fontWeight: n.isRead
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                n.body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                _formatTime(n.createdAt),
                                style: const TextStyle(fontSize: 12),
                              ),
                              onTap: () => _open(n),
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
