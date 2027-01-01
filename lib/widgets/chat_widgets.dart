import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/models/chat.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_format.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_stickers.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/voice_note_player.dart';

/// [Materi 10] Widget kecil yang dipakai beberapa halaman chat.

/// Warna khas WhatsApp (versi terbaru)
class ChatColors {
  ChatColors._();

  static const primary =
      Color(0xFF008069); // hijau AppBar (sama dengan tema di main.dart)
  static const accent = Color(0xFF25D366); // hijau terang (badge belum dibaca)
  static const fab = Color(0xFF1DAA61); // tombol (+) dan kirim
  static const background = Color(0xFFEFEAE2); // latar ruang chat
  static const myBubble = Color(0xFFD9FDD3); // gelembung pesan kita
  static const readTick = Color(0xFF53BDEB); // centang biru
}

/// Avatar bulat berisi huruf pertama nama: latar pastel + huruf berwarna,
/// warnanya tetap per user (ditentukan dari [seed], biasanya id user).
class ChatAvatar extends StatelessWidget {
  final String name;
  final int seed;
  final double radius;

  const ChatAvatar({
    super.key,
    required this.name,
    required this.seed,
    this.radius = 24,
  });

  static const _colors = [
    Colors.teal,
    Colors.indigo,
    Colors.orange,
    Colors.purple,
    Colors.blueGrey,
    Colors.pink,
    Colors.green,
    Colors.brown,
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final base = _colors[seed.abs() % _colors.length];
    return CircleAvatar(
      radius: radius,
      // Color.lerp(a, b, t): campuran a -> b sebanyak t (0..1)
      backgroundColor: Color.lerp(base, Colors.white, 0.82),
      child: Text(
        trimmed.isEmpty ? '?' : trimmed[0].toUpperCase(),
        style: TextStyle(
          color: Color.lerp(base, Colors.black, 0.15),
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Ikon centang sesuai status pesan.
class StatusTick extends StatelessWidget {
  final MessageStatus status;
  final double size;

  const StatusTick({super.key, required this.status, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      MessageStatus.sending =>
        Icon(Icons.access_time, size: size - 2, color: Colors.grey),
      MessageStatus.failed =>
        Icon(Icons.error_outline, size: size, color: Colors.red),
      MessageStatus.sent => Icon(Icons.done, size: size, color: Colors.grey),
      MessageStatus.delivered =>
        Icon(Icons.done_all, size: size, color: Colors.grey),
      MessageStatus.read =>
        Icon(Icons.done_all, size: size, color: ChatColors.readTick),
    };
  }
}

/// Menggambar bentuk gelembung + "ekor" kecil di sudut atas (seperti WhatsApp).
/// CustomPainter = kita menggambar sendiri dengan Canvas (garis, kotak, path).
class BubblePainter extends CustomPainter {
  final Color color;
  final bool mine; // true = ekor di kanan atas, false = kiri atas
  final bool showTail;

  const BubblePainter({
    required this.color,
    required this.mine,
    required this.showTail,
  });

  static const radius = 8.0;
  static const tail = 8.0; // lebar ekor (di luar kotak gelembung)

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(radius);
    final body = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: (!mine && showTail) ? Radius.zero : r,
      topRight: (mine && showTail) ? Radius.zero : r,
      bottomLeft: r,
      bottomRight: r,
    );
    final path = Path()..addRRect(body);
    if (showTail) {
      final tailPath = Path();
      if (mine) {
        tailPath
          ..moveTo(size.width - 1, 0)
          ..lineTo(size.width + tail, 0)
          ..lineTo(size.width - 1, tail + 2)
          ..close();
      } else {
        tailPath
          ..moveTo(1, 0)
          ..lineTo(-tail, 0)
          ..lineTo(1, tail + 2)
          ..close();
      }
      path.addPath(tailPath, Offset.zero);
    }
    canvas.drawShadow(path, Colors.black26, 1, false);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(BubblePainter old) =>
      old.color != color || old.mine != mine || old.showTail != showTail;
}

/// Gelembung satu pesan. Pesan kita di kanan (hijau), pesan lawan di kiri (putih).
class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final MessageStatus? status; // hanya untuk pesan kita
  final VoidCallback? onRetry; // diisi jika status gagal

  /// Ekor hanya di pesan PERTAMA dari rangkaian pesan berturut-turut pengirim yang sama
  final bool showTail;

  const MessageBubble({
    super.key,
    required this.message,
    this.status,
    this.onRetry,
    this.showTail = true,
  });

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    final sticker = message.sticker;

    // Jam + centang di pojok kanan bawah gelembung
    final meta = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formatJam(message.createdAt),
          style: TextStyle(
            fontSize: 11,
            color: sticker != null ? Colors.white : Colors.black54,
          ),
        ),
        if (mine && status != null) ...[
          const SizedBox(width: 3),
          StatusTick(status: status!),
        ],
      ],
    );

    if (sticker != null) {
      final stickerBubble = Container(
        margin: EdgeInsets.only(
          top: showTail ? 6 : 2,
          bottom: 2,
          left: mine ? 56 : 14,
          right: mine ? 14 : 56,
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Image.asset(
                    sticker.assetPath,
                    width: 148,
                    height: 148,
                    fit: BoxFit.contain,
                    semanticLabel: 'Stiker ${sticker.label}',
                  ),
                ),
                Positioned(
                  right: 4,
                  bottom: 0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0x991F2C34),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: meta,
                  ),
                ),
              ],
            ),
            if (status == MessageStatus.failed)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  'Gagal terkirim. Ketuk untuk kirim ulang.',
                  style: TextStyle(fontSize: 11, color: Colors.red),
                ),
              ),
          ],
        ),
      );
      return Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: status == MessageStatus.failed
            ? GestureDetector(onTap: onRetry, child: stickerBubble)
            : stickerBubble,
      );
    }

    // Trik WhatsApp: di akhir teks disisipkan ruang KOSONG selebar jam+centang.
    // Teks pendek -> jam muat sebaris di kanan; teks panjang -> jam turun ke bawah.
    final Widget content;
    if (message.isVoiceNote) {
      content = Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 2, right: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            VoiceNotePlayer(
              key: ValueKey(message.mediaUrl),
              mediaUrl: message.mediaUrl!,
              durationS: message.durationS,
              isMine: mine,
            ),
            const SizedBox(height: 2),
            meta,
          ],
        ),
      );
    } else {
      content = Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: message.body,
                    style:
                        const TextStyle(fontSize: 15.5, color: Colors.black87),
                  ),
                  WidgetSpan(child: SizedBox(width: mine ? 68 : 44, height: 12)),
                ],
              ),
            ),
          ),
          Positioned(right: 0, bottom: 0, child: meta),
        ],
      );
    }

    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.78,
      ),
      margin: EdgeInsets.only(
        top: showTail ? 6 : 2,
        bottom: 1,
        left: mine ? 56 : 14,
        right: mine ? 14 : 56,
      ),
      child: CustomPaint(
        painter: BubblePainter(
          color: mine ? ChatColors.myBubble : Colors.white,
          mine: mine,
          showTail: showTail,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 6, 8, 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              content,
              if (status == MessageStatus.failed)
                const Text(
                  'Gagal terkirim. Ketuk untuk kirim ulang.',
                  style: TextStyle(fontSize: 11, color: Colors.red),
                ),
            ],
          ),
        ),
      ),
    );

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: status == MessageStatus.failed
          ? GestureDetector(onTap: onRetry, child: bubble)
          : bubble,
    );
  }
}

/// Label tanggal di tengah ("Hari ini", "Kemarin", ...).
class DateChip extends StatelessWidget {
  final DateTime date;

  const DateChip({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F6FB),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 1,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          formatLabelTanggal(date),
          style: const TextStyle(fontSize: 12.5, color: Color(0xFF3B4A54)),
        ),
      ),
    );
  }
}

/// Panel pemilih stiker WhatsApp-style di bawah kolom input chat.
class StickerPicker extends StatelessWidget {
  final ValueChanged<ChatSticker> onSelected;

  const StickerPicker({super.key, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 256,
      decoration: const BoxDecoration(
        color: Color(0xFFF7F8FA),
        border: Border(top: BorderSide(color: Color(0xFFE0E4E7))),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                const Icon(
                  Icons.sticky_note_2_outlined,
                  size: 18,
                  color: ChatColors.primary,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Stiker Kampus',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF3B4A54),
                  ),
                ),
                const Spacer(),
                Text(
                  '${chatStickers.length} stiker',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemCount: chatStickers.length,
              itemBuilder: (_, i) {
                final sticker = chatStickers[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelected(sticker),
                  child: Tooltip(
                    message: sticker.label,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.asset(
                        sticker.assetPath,
                        fit: BoxFit.contain,
                      ),
                    ),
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
