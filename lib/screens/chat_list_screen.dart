import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/api/api_service.dart';
import 'package:latihan_009_aplikasi_mobile/models/chat.dart';
import 'package:latihan_009_aplikasi_mobile/notification_service.dart';
import 'package:latihan_009_aplikasi_mobile/screens/chat_room_screen.dart';
import 'package:latihan_009_aplikasi_mobile/screens/contacts_screen.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_format.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/app_header_bar.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/chat_widgets.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/common_widgets.dart';

/// Daftar percakapan (`GET /api/me/chats`).
/// Diperbarui saat: dibuka, tarik-ke-bawah, ada push chat, dan setiap 10 detik.
class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  ChatList? _data;
  String? _error;
  Timer? _pollTimer;
  StreamSubscription? _pushSub;

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) => _load());
    _pushSub = NotificationService.onForegroundMessage.listen((message) {
      final type = message.data['type'];
      if (type == 'chat' || type == 'chat_read') _load();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pushSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.getChats();
      if (mounted) {
        setState(() {
          _data = data;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _open(Conversation c) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          chatId: c.id,
          title: c.title,
          avatarSeed: c.peer?.id ?? c.id,
        ),
      ),
    );
    _load();
  }

  Future<void> _newChat() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ContactsScreen()),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final unread = _data?.totalUnread ?? 0;
    return Scaffold(
      appBar: AppHeaderBar(
        title: 'Chat',
        subtitle: _data == null
            ? null
            : (unread > 0 ? '$unread pesan belum dibaca' : 'Semua sudah dibaca'),
      ),
      body: ResponsiveBody(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _buildBody(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.amber.shade700,
        foregroundColor: Colors.white,
        tooltip: 'Chat baru',
        onPressed: _newChat,
        child: const Icon(Icons.chat_rounded),
      ),
    );
  }

  Widget _buildBody() {
    if (_data == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_data == null) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          ErrorStateView(message: _error!, onRetry: _load),
        ],
      );
    }
    final items = _data!.items;
    if (items.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Icon(
            Icons.forum_outlined,
            size: 72,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada percakapan.\nTekan tombol chat untuk mulai.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _tile(items[i]),
    );
  }

  Widget _tile(Conversation c) {
    final last = c.lastMessage;
    final unread = c.unreadCount > 0;
    final status = c.lastMessageStatus;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: () => _open(c),
        leading: ChatAvatar(name: c.title, seed: c.peer?.id ?? c.id),
        title: Text(
          c.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Row(
          children: [
            if (status != null) ...[
              StatusTick(status: status),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                last?.body ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: unread ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (last != null)
              Text(
                formatWaktuDaftar(last.createdAt),
                style: TextStyle(
                  fontSize: 12,
                  color: unread
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 4),
            if (unread)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.shade700,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${c.unreadCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
