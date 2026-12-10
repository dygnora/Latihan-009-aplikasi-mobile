import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/core/di/service_locator.dart';
import 'package:latihan_009_aplikasi_mobile/core/errors/api_exception.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/app_header_bar.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/error_state_view.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/responsive_body.dart';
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
  NotificationPage? _page;
  bool _isLoading = true;
  bool _isMarkingAll = false;
  String? _error;
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final page = await _di.getNotifications(unreadOnly: _unreadOnly);
      if (!mounted) return;
      setState(() {
        _page = page;
        _error = null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllRead() async {
    if (_isMarkingAll) return;
    setState(() => _isMarkingAll = true);
    try {
      await _di.markAllNotificationsRead();
      await _loadNotifications(showSpinner: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua notifikasi ditandai sudah dibaca'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _isMarkingAll = false);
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
    await _loadNotifications(showSpinner: false);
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
      appBar: AppHeaderBar(
        title: 'Kotak Masuk',
        subtitle: _page == null
            ? null
            : (_page!.unreadCount > 0
                ? '${_page!.unreadCount} belum dibaca'
                : 'Semua sudah dibaca'),
        actions: [
          Semantics(
            label: 'Tandai semua dibaca',
            button: true,
            child: AppBarActionButton(
              tooltip: 'Tandai semua dibaca',
              onPressed: _isMarkingAll ? null : _markAllRead,
              icon: _isMarkingAll
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.done_all_rounded),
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
                      setState(() => _unreadOnly = value);
                      _loadNotifications();
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: _buildBody(isDark, colorScheme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(bool isDark, ColorScheme colorScheme) {
    if (_isLoading && _page == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _page == null) {
      return ErrorStateView(
        message: _error!,
        onRetry: _loadNotifications,
      );
    }

    final items = _page?.items ?? const <AppNotification>[];
    return RefreshIndicator(
      onRefresh: () => _loadNotifications(showSpinner: false),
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
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final n = items[i];
                final unreadBg = Colors.amber.shade700;
                final readBg =
                    isDark ? Colors.grey.shade800 : Colors.grey.shade200;

                return Card(
                  key: ValueKey('inbox-${n.id}-${n.isRead}'),
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: n.isRead ? readBg : unreadBg,
                      child: Icon(
                        n.isRead ? Icons.drafts : Icons.mark_email_unread,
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
                        fontWeight:
                            n.isRead ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      n.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _formatTime(n.createdAt),
                          style: TextStyle(
                            fontSize: 11,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (n.imageUrl != null && n.imageUrl!.isNotEmpty) ...[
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
}
