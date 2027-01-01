/// [Inisiatif UAS] Katalog stiker WhatsApp-style dan encoder/parser pesan stiker.
///
/// Format payload yang dikirim ke API chat tetap string biasa di kolom `body`:
/// `[sticker:<id>]` (contoh: `[sticker:halo]`). Dengan begitu database `messages`
/// tidak perlu diubah dan tetap kompatibel dengan endpoint chat yang sudah ada.
class ChatSticker {
  final String id;
  final String label;

  const ChatSticker({required this.id, required this.label});

  String get assetPath => 'assets/stickers/$id.png';
  String get token => '[sticker:$id]';
}

const List<ChatSticker> chatStickers = [
  ChatSticker(id: 'halo', label: 'Halo!'),
  ChatSticker(id: 'oke', label: 'Oke Siap!'),
  ChatSticker(id: 'semangat', label: 'Semangat!'),
  ChatSticker(id: 'ngakak', label: 'Wkwkwk!'),
  ChatSticker(id: 'gas', label: 'Gass!'),
  ChatSticker(id: 'makasih', label: 'Makasih!'),
  ChatSticker(id: 'kopi', label: 'Ngopi Dulu'),
  ChatSticker(id: 'lari', label: 'Ayo Lari!'),
  ChatSticker(id: 'otw', label: 'OTW Nih!'),
  ChatSticker(id: 'mantap', label: 'Mantap!'),
  ChatSticker(id: 'maaf', label: 'Maaf Ya'),
  ChatSticker(id: 'deadline', label: 'Deadline!'),
];

final Map<String, ChatSticker> _stickerById = {
  for (final s in chatStickers) s.id: s,
};

/// Jika [body] berformat `[sticker:<id>]` dan id dikenal, kembalikan [ChatSticker].
ChatSticker? parseSticker(String body) {
  final trimmed = body.trim();
  if (!trimmed.startsWith('[sticker:') || !trimmed.endsWith(']')) {
    return null;
  }
  final id = trimmed.substring(9, trimmed.length - 1).trim();
  return _stickerById[id];
}

/// Teks ringkas untuk daftar chat, Aktivitas Terbaru, dan pencarian.
String formatMessagePreview(String body) {
  final sticker = parseSticker(body);
  if (sticker != null) return '🖼️ Stiker (${sticker.label})';
  return body;
}
