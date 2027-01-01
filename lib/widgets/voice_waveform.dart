import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/services/voice_note_service.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_format.dart';

/// Mengekstrak profil amplitudo nyata (`0.06..1.0`) langsung dari byte file WAV 16-bit PCM.
/// Mengembalikan `null` jika [bytes] bukan header `RIFF/WAVE`.
List<double>? extractWaveformFromBytes(
  Uint8List bytes, {
  int barCount = 24,
}) {
  if (bytes.length < 44) return null;
  // Cek signature "RIFF" dan "WAVE"
  if (bytes[0] != 0x52 ||
      bytes[1] != 0x49 ||
      bytes[2] != 0x46 ||
      bytes[3] != 0x46 ||
      bytes[8] != 0x57 ||
      bytes[9] != 0x41 ||
      bytes[10] != 0x56 ||
      bytes[11] != 0x45) {
    return null;
  }

  // Cari subchunk "data" secara dinamis
  final view = ByteData.sublistView(bytes);
  var offset = 12;
  var dataStart = -1;
  var dataEnd = bytes.length;
  while (offset + 8 <= bytes.length) {
    final chunkId = view.getUint32(offset, Endian.big);
    final chunkSize = view.getUint32(offset + 4, Endian.little);
    if (chunkId == 0x64617461) {
      // "data"
      dataStart = offset + 8;
      dataEnd = math.min(bytes.length, dataStart + chunkSize);
      break;
    }
    final step = 8 + chunkSize + (chunkSize.isOdd ? 1 : 0);
    if (step <= 8) break;
    offset += step;
  }
  if (dataStart < 0 || dataEnd <= dataStart + 1) {
    return List<double>.filled(barCount, 0.08);
  }

  final totalSamples = (dataEnd - dataStart) ~/ 2;
  if (totalSamples <= 0) return List<double>.filled(barCount, 0.08);

  final bars = <double>[];
  for (var b = 0; b < barCount; b++) {
    final start = (b * totalSamples) ~/ barCount;
    final end = ((b + 1) * totalSamples) ~/ barCount;
    if (end <= start) {
      bars.add(0.08);
      continue;
    }
    var sumSq = 0.0;
    var peak = 0;
    final count = end - start;
    // Ambil sampel tiap N langkah bila segmen sangat panjang agar selalu < 2 ms
    final stride = math.max(1, count ~/ 400);
    var sampled = 0;
    for (var i = start; i < end; i += stride) {
      final s = view.getInt16(dataStart + i * 2, Endian.little);
      final a = s < 0 ? -s : s;
      if (a > peak) peak = a;
      sumSq += s * s;
      sampled++;
    }
    final rms = sampled > 0 ? math.sqrt(sumSq / sampled) : 0.0;
    final blended = math.min(32767, (rms * 1.15 + peak * 0.25).round());
    final db = VoiceNoteService.computeDbFromPeak(blended);
    final norm = ((db + 55.0) / 55.0).clamp(0.06, 1.0);
    bars.add(norm);
  }
  return bars;
}

/// Variasi bentuk gelombang deterministik per key untuk file lawas non-WAV (mis. `.m4a`).
List<double> fallbackWaveform(String key, {int barCount = 24}) {
  var h = key.hashCode & 0x7FFFFFFF;
  if (h == 0) h = 13579;
  return List<double>.generate(barCount, (i) {
    h = (h * 1103515245 + 12345 + i * 97) & 0x7FFFFFFF;
    return 0.18 + ((h % 72) / 100.0);
  });
}

/// [Inisiatif UAS] Visualizer gelombang suara ala WhatsApp saat merekam Voice Note.
///
/// Batang-batang terbaru muncul di kanan lalu bergeser ke kiri seperti tampilan
/// rekaman suara WhatsApp, sehingga pengguna langsung tahu mikrofon menangkap suara.
class VoiceRecordingVisualizer extends StatelessWidget {
  final List<double> samples;
  final int seconds;
  final VoidCallback onCancel;
  final Color activeColor;
  final int maxBars;

  const VoiceRecordingVisualizer({
    super.key,
    required this.samples,
    required this.seconds,
    required this.onCancel,
    this.activeColor = const Color(0xFF008069),
    this.maxBars = 28,
  });

  @override
  Widget build(BuildContext context) {
    // Buat salinan snapshot baru agar CustomPainter selalu repaint walau list sumber dimutasi.
    final visible = List<double>.unmodifiable(
      samples.length > maxBars
          ? samples.sublist(samples.length - maxBars)
          : samples,
    );

    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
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
        children: [
          Semantics(
            identifier: 'btn_voice_cancel',
            child: IconButton(
              tooltip: 'Batal',
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: onCancel,
            ),
          ),
          _PulsingMicDot(active: seconds.isEven),
          const SizedBox(width: 6),
          Text(
            formatVoiceDuration(seconds),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              identifier: 'voice_visualizer',
              child: SizedBox(
                height: 30,
                child: CustomPaint(
                  painter: _WaveformPainter(
                    samples: visible,
                    maxBars: maxBars,
                    activeColor: activeColor,
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingMicDot extends StatelessWidget {
  final bool active;

  const _PulsingMicDot({required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      width: active ? 10 : 8,
      height: active ? 10 : 8,
      decoration: BoxDecoration(
        color: active ? Colors.red : Colors.red.withValues(alpha: 0.45),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> samples;
  final int maxBars;
  final Color activeColor;

  _WaveformPainter({
    required this.samples,
    required this.maxBars,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final slotWidth = size.width / maxBars;
    final barWidth = (slotWidth * 0.52).clamp(2.0, 4.0);
    final midY = size.height / 2;
    final maxBarHeight = size.height - 4;
    const minBarHeight = 3.5;

    final idlePaint = Paint()
      ..color = Colors.black12
      ..strokeCap = StrokeCap.round;

    // Gambar slot dari kanan (terbaru) ke kiri (terlama)
    for (var i = 0; i < maxBars; i++) {
      final sampleIndex = samples.length - 1 - i;
      final x = size.width - (i + 0.5) * slotWidth;
      if (sampleIndex < 0) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, midY),
            width: barWidth,
            height: minBarHeight,
          ),
          Radius.circular(barWidth / 2),
        );
        canvas.drawRRect(rect, idlePaint);
        continue;
      }

      final amp = samples[sampleIndex].clamp(0.0, 1.0);
      final h = minBarHeight + (maxBarHeight - minBarHeight) * amp;
      final hasSignal = amp > 0.06;
      final paint = Paint()
        ..color = hasSignal
            ? activeColor.withValues(alpha: (0.45 + 0.55 * amp).clamp(0.0, 1.0))
            : Colors.black26;

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, midY),
          width: barWidth,
          height: h,
        ),
        Radius.circular(barWidth / 2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      !listEquals(old.samples, samples) ||
      old.activeColor != activeColor ||
      old.maxBars != maxBars;
}
