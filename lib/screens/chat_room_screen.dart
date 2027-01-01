import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/api/api_service.dart';
import 'package:latihan_009_aplikasi_mobile/models/chat.dart';
import 'package:record/record.dart' show Amplitude;
import 'package:latihan_009_aplikasi_mobile/notification_service.dart';
import 'package:latihan_009_aplikasi_mobile/services/voice_note_service.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_format.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_stickers.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/chat_background.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/chat_widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// [Materi 10] Ruang chat (seperti layar percakapan WhatsApp).
///
/// Pesan baru didapat dengan DUA cara:
///   1. PUSH    - FCM "mencolek" aplikasi (type: chat / chat_read) -> ambil pesan baru
///   2. POLLING - setiap 5 detik cek GET .../messages?after_id=... (cadangan)
class ChatRoomScreen extends StatefulWidget {
  final int chatId;
  final String title;
  final int avatarSeed;

  const ChatRoomScreen({
    super.key,
    required this.chatId,
    required this.title,
    this.avatarSeed = 0,
  });

  /// Chat yang sedang dibuka di layar. NotificationService memakai ini
  /// agar TIDAK memunculkan notifikasi untuk chat yang sedang dilihat.
  static int? activeChatId;

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen>
    with WidgetsBindingObserver {
  static const _pollInterval = Duration(seconds: 5);

  final _input = TextEditingController();
  final _focusNode = FocusNode();
  final _scroll = ScrollController();
  final _random = Random();
  final _voice = VoiceNoteService();

  /// Urut dari yang LAMA ke yang BARU
  final List<ChatMessage> _messages = [];
  int _deliveredUpTo = 0;
  int _readUpTo = 0;
  bool _hasMore = false;

  /// Lawan bicara: nama, HP, status online (dari server, diperbarui setiap polling)
  ChatUser? _peer;

  bool _loading = true;
  String? _error;
  bool _fetching = false;
  bool _loadingOlder = false;
  bool _showStickers = false;
  bool _hasText = false;
  bool _recording = false;
  int _recordSeconds = 0;
  double _micLevel = 0;
  Timer? _recordTimer;
  StreamSubscription<Amplitude>? _ampSub;

  Timer? _pollTimer;
  StreamSubscription? _pushSub;

  @override
  void initState() {
    super.initState();
    ChatRoomScreen.activeChatId = widget.chatId;
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    _input.addListener(() {
      final has = _input.text.trim().isNotEmpty;
      if (has != _hasText && mounted) setState(() => _hasText = has);
    });
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && _showStickers) {
        setState(() => _showStickers = false);
      }
    });
    _pushSub = NotificationService.onForegroundMessage.listen((message) {
      final data = message.data;
      if (data['chat_id'] == '${widget.chatId}') _fetchNew();
    });
    _loadInitial();
  }

  @override
  void dispose() {
    if (ChatRoomScreen.activeChatId == widget.chatId) {
      ChatRoomScreen.activeChatId = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _recordTimer?.cancel();
    _ampSub?.cancel();
    _pushSub?.cancel();
    _voice.dispose();
    _input.dispose();
    _focusNode.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Hentikan polling saat aplikasi ke background (hemat baterai & kuota),
  /// lanjutkan lagi saat aplikasi dibuka kembali.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ChatRoomScreen.activeChatId = widget.chatId;
      _fetchNew();
      _startPolling();
    } else if (state == AppLifecycleState.paused) {
      ChatRoomScreen.activeChatId = null; // di background -> notifikasi boleh muncul
      _pollTimer?.cancel();
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) => _fetchNew());
  }

  // --------------------------------------------------------------- DATA

  /// Pertama kali dibuka: ambil 30 pesan terbaru.
  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _waitForLogin();
      final page = await ApiService.getMessages(widget.chatId);
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(page.messages);
        _deliveredUpTo = page.deliveredUpTo;
        _readUpTo = page.readUpTo;
        _hasMore = page.hasMore;
        _peer = page.peer ?? _peer;
        _loading = false;
      });
      _markRead();
      _startPolling();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  /// Dibuka dari notifikasi saat aplikasi MATI -> sesi login mungkin belum siap.
  Future<void> _waitForLogin() async {
    if (FirebaseAuth.instance.currentUser != null) return;
    await FirebaseAuth.instance
        .authStateChanges()
        .firstWhere((user) => user != null)
        .timeout(const Duration(seconds: 5), onTimeout: () => null);
  }

  /// ID pesan terakhir yang sudah ada di server (pesan "sedang dikirim" belum punya id).
  int get _lastServerId {
    for (final m in _messages.reversed) {
      if (m.id != null) return m.id!;
    }
    return 0;
  }

  /// Ambil pesan BARU saja (setelah id terakhir) + perbarui status centang.
  Future<void> _fetchNew() async {
    if (_fetching || _loading || !mounted) return;
    _fetching = true;
    try {
      final page =
          await ApiService.getMessages(widget.chatId, afterId: _lastServerId);
      if (!mounted) return;
      var adaPesanMasuk = false;
      setState(() {
        for (final m in page.messages) {
          if (_mergeFromServer(m) && !m.isMine) adaPesanMasuk = true;
        }
        _deliveredUpTo = page.deliveredUpTo;
        _readUpTo = page.readUpTo;
        _peer = page.peer ?? _peer; // status Online ikut diperbarui
      });
      if (adaPesanMasuk) _markRead();
    } on ApiException catch (e) {
      debugPrint('[CHAT] Gagal mengambil pesan baru: $e');
    } finally {
      _fetching = false;
    }
  }

  /// Masukkan pesan dari server ke daftar. Jika pesan itu adalah pesan kita
  /// yang masih "sedang dikirim" (client_id sama), GANTI - jangan dobel.
  /// Mengembalikan true jika pesan benar-benar baru.
  bool _mergeFromServer(ChatMessage m) {
    if (_messages.any((x) => x.id == m.id)) return false;
    final i = _messages.indexWhere(
      (x) => x.id == null && x.clientId != null && x.clientId == m.clientId,
    );
    if (i >= 0) {
      _messages[i] = m;
      return false;
    }
    _messages.add(m);
    return true;
  }

  /// Scroll ke atas -> muat pesan yang lebih lama.
  void _onScroll() {
    // ListView dibalik (reverse), jadi "atas" = maxScrollExtent
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
      _loadOlder();
    }
  }

  Future<void> _loadOlder() async {
    if (!_hasMore ||
        _loadingOlder ||
        _messages.isEmpty ||
        _messages.first.id == null) {
      return;
    }
    setState(() => _loadingOlder = true);
    try {
      final page = await ApiService.getMessages(
        widget.chatId,
        beforeId: _messages.first.id,
      );
      if (!mounted) return;
      setState(() {
        _messages.insertAll(0, page.messages);
        _hasMore = page.hasMore;
      });
    } on ApiException catch (e) {
      debugPrint('[CHAT] Gagal memuat pesan lama: $e');
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  Future<void> _markRead() async {
    try {
      await ApiService.markChatRead(widget.chatId);
    } on ApiException catch (e) {
      debugPrint('[CHAT] Gagal menandai dibaca: $e');
    }
  }

  // --------------------------------------------------------------- KIRIM

  String _newClientId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    await _sendText(text);
  }

  Future<void> _sendSticker(ChatSticker sticker) async {
    await _sendText(sticker.token);
  }

  Future<void> _sendText(String text) async {
    // 1. Tampilkan dulu (status pending) - tidak perlu menunggu server
    final pending = ChatMessage.pending(
      conversationId: widget.chatId,
      body: text,
      clientId: _newClientId(),
    );
    setState(() => _messages.add(pending));
    _scrollToBottom();
    await _deliver(pending);
  }

  void _toggleStickers() {
    if (_showStickers) {
      setState(() => _showStickers = false);
      _focusNode.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
      setState(() => _showStickers = true);
    }
  }

  Future<void> _startVoiceRecording() async {
    if (_recording) return;
    final granted = await _voice.hasPermission();
    if (!mounted) return;
    if (!granted) {
      _snack('Izin mikrofon ditolak. Aktifkan izin mikrofon di pengaturan.');
      return;
    }
    try {
      FocusScope.of(context).unfocus();
      await _voice.startRecording();
      if (!mounted) return;
      _recordTimer?.cancel();
      _ampSub?.cancel();
      setState(() {
        _showStickers = false;
        _recording = true;
        _recordSeconds = 0;
        _micLevel = 0;
      });
      _ampSub = _voice.amplitudeStream.listen((amp) {
        if (!mounted) return;
        // Normalisasi dBFS (-50..0) ke 0..1 untuk indikator suara masuk
        final norm = ((amp.current + 50) / 50).clamp(0.0, 1.0);
        setState(() => _micLevel = norm);
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
    } catch (e) {
      _snack('Gagal memulai rekaman suara: $e');
    }
  }

  Future<void> _cancelVoiceRecording() async {
    _recordTimer?.cancel();
    _ampSub?.cancel();
    await _voice.cancelRecording();
    if (mounted) {
      setState(() {
        _recording = false;
        _recordSeconds = 0;
        _micLevel = 0;
      });
    }
  }

  Future<void> _sendVoiceRecording() async {
    _recordTimer?.cancel();
    _ampSub?.cancel();
    final duration = _recordSeconds < 1 ? 1 : _recordSeconds;
    final path = await _voice.stopRecording();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _recordSeconds = 0;
      _micLevel = 0;
    });
    if (path == null) {
      _snack('Rekaman suara tidak tersimpan.');
      return;
    }
    final pending = ChatMessage.pendingVoice(
      conversationId: widget.chatId,
      localPath: path,
      durationS: duration,
      clientId: _newClientId(),
    );
    setState(() => _messages.add(pending));
    _scrollToBottom();
    await _deliver(pending);
  }

  /// 2. Kirim ke server. Berhasil -> ganti dengan versi server. Gagal -> status failed.
  Future<void> _deliver(ChatMessage pending) async {
    try {
      final saved = pending.isVoiceNote
          ? await ApiService.sendVoiceNote(
              widget.chatId,
              filePath: pending.mediaUrl!,
              durationS: pending.durationS ?? 1,
              clientId: pending.clientId!,
            )
          : await ApiService.sendMessage(
              widget.chatId,
              pending.body,
              pending.clientId!,
            );
      if (!mounted) return;
      setState(() {
        final i = _messages.indexWhere(
          (m) => m.clientId == pending.clientId && m.id == null,
        );
        if (i >= 0) {
          _messages[i] = saved;
        } else {
          _mergeFromServer(saved); // sudah keburu masuk lewat polling
        }
      });
    } on ApiException catch (e) {
      debugPrint('[CHAT] Gagal mengirim: $e');
      if (!mounted) return;
      setState(() {
        final i = _messages.indexWhere(
          (m) => m.clientId == pending.clientId && m.id == null,
        );
        if (i >= 0) {
          _messages[i] = pending.copyWith(localStatus: MessageStatus.failed);
        }
      });
    }
  }

  /// Kirim ulang pesan gagal dengan client_id YANG SAMA -> server tidak membuat dobel.
  void _retry(ChatMessage failed) {
    final again = failed.copyWith(localStatus: MessageStatus.sending);
    setState(() {
      final i = _messages.indexOf(failed);
      if (i >= 0) _messages[i] = again;
    });
    _deliver(again);
  }

  // --------------------------------------------------------------- KONTAK

  /// Buka aplikasi Telepon dengan nomor lawan bicara (tidak langsung menelepon).
  Future<void> _call() async {
    final phone = _peer?.phone;
    if (phone == null || phone.isEmpty) {
      _snack('Nomor HP ${widget.title} belum diisi di profilnya');
      return;
    }
    final ok = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!ok) _snack('Tidak bisa membuka aplikasi Telepon');
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Lembar info kontak (menu -> Info kontak)
  void _showContact() {
    final p = _peer;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ChatAvatar(name: widget.title, seed: widget.avatarSeed, radius: 40),
            const SizedBox(height: 8),
            Text(
              widget.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            if (_statusText != null)
              Text(
                _statusText!,
                style: const TextStyle(color: Colors.black54),
              ),
            const SizedBox(height: 8),
            if (p != null) ...[
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(p.email),
              ),
              if (p.nim != null)
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: Text(p.nim!),
                ),
              if (p.prodi != null)
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: Text(p.prodi!),
                ),
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(p.phone ?? 'Nomor HP belum diisi'),
                onTap: p.phone == null ? null : _call,
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// "Online" / "terakhir dilihat ..." / null
  String? get _statusText => _peer == null
      ? null
      : formatStatusOnline(
          isOnline: _peer!.isOnline,
          lastSeenAt: _peer!.lastSeenAt,
        );

  void _scrollToBottom() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  // --------------------------------------------------------------- TAMPILAN

  @override
  Widget build(BuildContext context) {
    final status = _statusText;
    return PopScope(
      canPop: !_showStickers,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showStickers) {
          setState(() => _showStickers = false);
        }
      },
      child: Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        // Ketuk nama -> info kontak (seperti WhatsApp)
        title: InkWell(
          onTap: _showContact,
          child: Row(
            children: [
              ChatAvatar(
                name: widget.title,
                seed: widget.avatarSeed,
                radius: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18),
                    ),
                    if (status != null)
                      Text(
                        status,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Telepon',
            icon: const Icon(Icons.call),
            onPressed: _call,
          ),
          PopupMenuButton<String>(
            onSelected: (value) =>
                value == 'info' ? _showContact() : _loadInitial(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'info', child: Text('Info kontak')),
              PopupMenuItem(value: 'reload', child: Text('Muat ulang')),
            ],
          ),
        ],
      ),
      body: ChatBackground(
        child: Column(
          children: [
            Expanded(child: _buildMessages()),
            _buildInput(),
            if (_showStickers) StickerPicker(onSelected: _sendSticker),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildMessages() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadInitial,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (_messages.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada pesan.\nSapa duluan! 👋',
          textAlign: TextAlign.center,
        ),
      );
    }

    // Susun baris: pemisah tanggal + gelembung, lalu dibalik
    // (ListView reverse: true -> pesan terbaru menempel di bawah, seperti WhatsApp)
    final rows = <Widget>[];
    for (var i = 0; i < _messages.length; i++) {
      final m = _messages[i];
      final hariBaru =
          i == 0 || !hariSama(_messages[i - 1].createdAt, m.createdAt);
      if (hariBaru) rows.add(DateChip(date: m.createdAt));
      rows.add(
        MessageBubble(
          message: m,
          status: m.isMine
              ? m.statusWith(deliveredUpTo: _deliveredUpTo, readUpTo: _readUpTo)
              : null,
          onRetry: () => _retry(m),
          // Ekor hanya di pesan pertama dari rangkaian pengirim yang sama
          showTail: hariBaru || _messages[i - 1].isMine != m.isMine,
        ),
      );
    }
    if (_loadingOlder) {
      rows.insert(
        0,
        const Padding(
          padding: EdgeInsets.all(8),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }
    final reversed = rows.reversed.toList();

    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: reversed.length,
      itemBuilder: (_, i) => reversed[i],
    );
  }

  Widget _buildInput() {
    if (_recording) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 1,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Semantics(
                        identifier: 'btn_voice_cancel',
                        child: IconButton(
                          tooltip: 'Batal',
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: _cancelVoiceRecording,
                        ),
                      ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Merekam  ${formatVoiceDuration(_recordSeconds)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _micLevel,
                            minHeight: 6,
                            backgroundColor: Colors.black12,
                            color: ChatColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Semantics(
                identifier: 'btn_voice_send',
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: FloatingActionButton(
                    heroTag: 'send',
                    shape: const CircleBorder(),
                    backgroundColor: ChatColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 1,
                    onPressed: _sendVoiceRecording,
                    child: const Icon(Icons.send),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 1,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                padding: const EdgeInsets.only(left: 4, right: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Semantics(
                      identifier: 'btn_sticker_picker',
                      child: IconButton(
                        tooltip: _showStickers ? 'Keyboard' : 'Stiker',
                        icon: Icon(
                          _showStickers
                              ? Icons.keyboard_alt_outlined
                              : Icons.emoji_emotions_outlined,
                          color: _showStickers
                              ? ChatColors.primary
                              : Colors.black54,
                        ),
                        onPressed: _toggleStickers,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _input,
                        focusNode: _focusNode,
                        minLines: 1,
                        maxLines: 5,
                        maxLength: 2000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Ketik pesan',
                          border: InputBorder.none,
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            Semantics(
              identifier: _hasText ? 'btn_send_text' : 'btn_voice_record',
              child: SizedBox(
                width: 48,
                height: 48,
                child: FloatingActionButton(
                  heroTag: 'send',
                  shape: const CircleBorder(),
                  backgroundColor: ChatColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 1,
                  onPressed: _hasText ? _send : _startVoiceRecording,
                  child: Icon(_hasText ? Icons.send : Icons.mic),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
