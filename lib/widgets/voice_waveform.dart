import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_format.dart';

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
