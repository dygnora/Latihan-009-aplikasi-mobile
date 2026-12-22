import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/models/chat.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_format.dart';

/// Palet warna chat bernuansa Amber Day/Night yang tetap kompatibel dengan `ChatColors`.
class ChatColors {
  ChatColors._();

  static const primary = Color(0xFFFFA000); // amber.shade700
  static const accent = Color(0xFFFF8F00); // amber.shade800
  static const background = Color(0xFFFFF8E8); // latar chat siang
  static const darkBackground = Color(0xFF14120E); // latar chat malam
  static const myBubble = Color(0xFFFFECB3); // gelembung pesan kita (siang)
  static const myDarkBubble = Color(0xFF4A3512); // gelembung pesan kita (malam)
  static const readTick = Color(0xFF1E88E5); // centang dua biru
}

/// Avatar bulat berisi huruf pertama nama, warnanya tetap per user.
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
    Colors.amber,
    Colors.deepOrange,
    Colors.teal,
    Colors.indigo,
    Colors.purple,
    Colors.blueGrey,
    Colors.pink,
    Colors.brown,
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    return CircleAvatar(
      radius: radius,
      backgroundColor: _colors[seed.abs() % _colors.length],
      child: Text(
        trimmed.isEmpty ? '?' : trimmed[0].toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.8,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    return switch (status) {
      MessageStatus.sending =>
        Icon(Icons.access_time, size: size - 2, color: mutedColor),
      MessageStatus.failed =>
        Icon(Icons.error_outline, size: size, color: Colors.red),
      MessageStatus.sent => Icon(Icons.done, size: size, color: mutedColor),
      MessageStatus.delivered =>
        Icon(Icons.done_all, size: size, color: mutedColor),
      MessageStatus.read =>
        Icon(Icons.done_all, size: size, color: ChatColors.readTick),
    };
  }
}

/// Gelembung satu pesan. Pesan kita di kanan, pesan lawan di kiri.
class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final MessageStatus? status; // hanya untuk pesan kita
  final VoidCallback? onRetry; // diisi jika status gagal

  const MessageBubble({
    super.key,
    required this.message,
    this.status,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mine = message.isMine;

    final bubbleColor = mine
        ? (isDark ? ChatColors.myDarkBubble : ChatColors.myBubble)
        : (isDark ? const Color(0xFF231F19) : Colors.white);
    final textColor = isDark ? Colors.white : Colors.black87;
    final timeColor = isDark ? Colors.grey.shade300 : Colors.black54;

    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.78,
      ),
      margin: EdgeInsets.only(
        top: 3,
        bottom: 3,
        left: mine ? 48 : 10,
        right: mine ? 10 : 48,
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(14),
          topRight: const Radius.circular(14),
          bottomLeft: Radius.circular(mine ? 14 : 2),
          bottomRight: Radius.circular(mine ? 2 : 14),
        ),
        border: Border.all(
          color: isDark
              ? Colors.amber.shade900.withAlpha(mine ? 130 : 70)
              : Colors.amber.shade200.withAlpha(mine ? 180 : 100),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 45 : 15),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              message.body,
              style: TextStyle(fontSize: 15, color: textColor, height: 1.35),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatJam(message.createdAt),
                style: TextStyle(fontSize: 11, color: timeColor),
              ),
              if (mine && status != null) ...[
                const SizedBox(width: 4),
                StatusTick(status: status!),
              ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF2B241A)
              : Colors.amber.shade100.withAlpha(200),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark
                ? Colors.amber.shade800.withAlpha(110)
                : Colors.amber.shade300.withAlpha(140),
          ),
        ),
        child: Text(
          formatLabelTanggal(date),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
          ),
        ),
      ),
    );
  }
}
