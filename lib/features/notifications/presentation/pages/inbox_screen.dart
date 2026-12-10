import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/core/di/service_locator.dart';
import 'package:latihan_009_aplikasi_mobile/core/errors/api_exception.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/error_state_view.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/responsive_body.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/theme_toggle_button.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/domain/entities/app_notification.dart';
import 'package:latihan_009_aplikasi_mobile/features/notifications/presentation/pages/notification_detail_screen.dart';

/// Kotak Masuk notifikasi dari backend (`GET /api/me/notifications`).
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final _di = ServiceLocator.instance;
  late Future<NotificationPage> _future;
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    _future = _di.getNotifications();
  }

  Future<void> _reload() async {
    final future = _di.getNotifications(unreadOnly: _unreadOnly);
    setState(() => _future = future);
    await future;
  }

  Future<void> _markAllRead() async {
    try {
      await _di.markAllNotificationsRead();
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _open(AppNotification notification) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            NotificationDetailScreen(data: notification.toDetailMap()),
      ),
    );
    _reload();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kotak Masuk'),
        actions: [
          const ThemeToggleButton(),
          Semantics(
            label: 'Tandai semua dibaca',
            button: true,
            child: IconButton(
              icon: const Icon(Icons.done_all),
              tooltip: 'Tandai semua dibaca',
              onPressed: _markAllRead,
            ),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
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
                  Widget content;
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    content = const Center(
                      key: ValueKey('loading'),
                      child: CircularProgressIndicator(),
                    );
                  } else if (snapshot.hasError) {
                    content = ErrorStateView(
                      key: const ValueKey('error'),
                      message: snapshot.error.toString(),
                      onRetry: _reload,
                    );
                  } else {
                    final items = snapshot.data!.items;
                    content = RefreshIndicator(
                      key: ValueKey('data-${items.length}-$_unreadOnly'),
                      onRefresh: _reload,
                      child: items.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 120),
                                Center(child: Text('Belum ada notifikasi')),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, i) {
                                final n = items[i];
                                final unreadBg = isDark
                                    ? Colors.amber.shade700
                                    : Colors.amber.shade700;
                                final readBg = isDark
                                    ? Colors.grey.shade800
                                    : Colors.grey.shade200;

                                return Card(
                                  margin: EdgeInsets.zero,
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          n.isRead ? readBg : unreadBg,
                                      child: Icon(
                                        n.isRead
                                            ? Icons.drafts
                                            : Icons.mark_email_unread,
                                        color: n.isRead
                                            ? (isDark
                                                ? Colors.grey.shade400
                                                : Colors.grey.shade600)
                                            : Colors.white,
                                        size: 20,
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
                                    trailing: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          _formatTime(n.createdAt),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                        if (n.imageUrl != null &&
                                            n.imageUrl!.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Icon(
                                            Icons.image_outlined,
                                            size: 14,
                                            color: colorScheme.primary,
                                          ),
                                        ],
                                      ],
                                    ),
                                    onTap: () => _open(n),
                                  ),
                                );
                              },
                            ),
                    );
                  }

                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: content,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
