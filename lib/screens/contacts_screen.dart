import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/api/api_service.dart';
import 'package:latihan_009_aplikasi_mobile/models/chat.dart';
import 'package:latihan_009_aplikasi_mobile/screens/chat_room_screen.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/app_header_bar.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/chat_widgets.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/common_widgets.dart';

/// Pilih kontak untuk memulai chat (`GET /api/me/contacts`).
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  late Future<List<ChatUser>> _future;
  Timer? _debounce;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _future = ApiService.getContacts();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// Cari setelah user berhenti mengetik 400 ms (tidak request di setiap huruf).
  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() => _future = ApiService.getContacts(search: text.trim()));
    });
  }

  Future<void> _start(ChatUser user) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final chat = await ApiService.openChat(user.id);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomScreen(
            chatId: chat.id,
            title: chat.title,
            avatarSeed: user.id,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _opening = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeaderBar(
        title: 'Pilih Kontak',
        subtitle: 'Mulai percakapan baru',
      ),
      body: ResponsiveBody(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                onChanged: _onSearch,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Cari nama, email, atau NIM',
                  isDense: true,
                ),
              ),
            ),
            if (_opening) const LinearProgressIndicator(),
            Expanded(
              child: FutureBuilder<List<ChatUser>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(
                      message: snapshot.error.toString(),
                      onRetry: () => setState(
                        () => _future = ApiService.getContacts(),
                      ),
                    );
                  }
                  final users = snapshot.data!;
                  if (users.isEmpty) {
                    return const Center(child: Text('Kontak tidak ditemukan'));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    itemCount: users.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final u = users[i];
                      final info = [u.nim, u.prodi]
                          .whereType<String>()
                          .where((s) => s.trim().isNotEmpty)
                          .join(' • ');
                      return Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          leading: ChatAvatar(name: u.displayName, seed: u.id),
                          title: Text(
                            u.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(info.isEmpty ? u.email : info),
                          trailing: u.role == 'mahasiswa'
                              ? null
                              : Chip(
                                  label: Text(u.role),
                                  visualDensity: VisualDensity.compact,
                                ),
                          onTap: () => _start(u),
                        ),
                      );
                    },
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
