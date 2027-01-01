import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// [Inisiatif UAS] Pembungkus plugin perekam suara (`record`) untuk Voice Note.
///
/// Menggunakan `AudioEncoder.pcm16bits` (`AudioRecord` stream 48 kHz mono, sesuai
/// format native HAL Android) lalu menulis file `.wav` 16 kHz mono secara langsung
/// dan menghitung dBFS langsung dari sampel PCM asli untuk visualizer WhatsApp.
class VoiceNoteService {
  static const int captureSampleRate = 48000;
  static const int downsampleFactor = 3; // 48000 / 3 = 16000 Hz
  static const int outputSampleRate = captureSampleRate ~/ downsampleFactor;

  final AudioRecorder _recorder = AudioRecorder();
  final StreamController<Amplitude> _ampController =
      StreamController<Amplitude>.broadcast();

  StreamSubscription<Uint8List>? _pcmSub;
  RandomAccessFile? _raf;
  String? _currentPath;
  int _dataBytes = 0;
  bool _stopping = false;

  // State lintas chunk agar konversi byte -> sample 16-bit & downsample 3:1 mulus
  int? _carryByte;
  int _dsAccum = 0;
  int _dsCount = 0;

  // State perhitungan amplitudo (~12.5 fps setiap 80ms)
  int _windowPeak = 0;
  int _windowSamples = 0;
  double _maxDb = -160.0;

  /// Cek & minta izin mikrofon.
  Future<bool> hasPermission() => _recorder.hasPermission();

  /// Aliran level suara mikrofon saat merekam (~12 fps untuk visualizer WA).
  Stream<Amplitude> get amplitudeStream => _ampController.stream;

  /// Hitung dBFS dari puncak absolut sampel PCM 16-bit (`0..32767`).
  static double computeDbFromPeak(int peak) {
    if (peak <= 0) return -160.0;
    return math.min(0.0, 20.0 * (math.log(peak / 32767.0) / math.ln10));
  }

  /// Buat header RIFF/WAVE standar 44-byte untuk PCM 16-bit little-endian.
  static Uint8List buildWavHeader(
    int dataLength, {
    int sampleRate = outputSampleRate,
    int channels = 1,
    int bitsPerSample = 16,
  }) {
    final byteRate = sampleRate * channels * (bitsPerSample ~/ 8);
    final blockAlign = channels * (bitsPerSample ~/ 8);
    final data = ByteData(44);
    // "RIFF"
    data.setUint8(0, 0x52);
    data.setUint8(1, 0x49);
    data.setUint8(2, 0x46);
    data.setUint8(3, 0x46);
    data.setUint32(4, 36 + dataLength, Endian.little);
    // "WAVE"
    data.setUint8(8, 0x57);
    data.setUint8(9, 0x41);
    data.setUint8(10, 0x56);
    data.setUint8(11, 0x45);
    // "fmt "
    data.setUint8(12, 0x66);
    data.setUint8(13, 0x6D);
    data.setUint8(14, 0x74);
    data.setUint8(15, 0x20);
    data.setUint32(16, 16, Endian.little); // PCM subchunk size
    data.setUint16(20, 1, Endian.little); // AudioFormat = 1 (PCM)
    data.setUint16(22, channels, Endian.little);
    data.setUint32(24, sampleRate, Endian.little);
    data.setUint32(28, byteRate, Endian.little);
    data.setUint16(32, blockAlign, Endian.little);
    data.setUint16(34, bitsPerSample, Endian.little);
    // "data"
    data.setUint8(36, 0x64);
    data.setUint8(37, 0x61);
    data.setUint8(38, 0x74);
    data.setUint8(39, 0x61);
    data.setUint32(40, dataLength, Endian.little);
    return data.buffer.asUint8List();
  }

  /// Mulai merekam suara ke file `.wav` sementara melalui PCM stream 48 kHz mono.
  Future<String> startRecording() async {
    await _cleanupActiveSession();

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/vn_${DateTime.now().millisecondsSinceEpoch}.wav';
    final file = File(path);
    final raf = await file.open(mode: FileMode.write);
    await raf.writeFrom(buildWavHeader(0));

    _raf = raf;
    _currentPath = path;
    _dataBytes = 0;
    _stopping = false;
    _carryByte = null;
    _dsAccum = 0;
    _dsCount = 0;
    _windowPeak = 0;
    _windowSamples = 0;
    _maxDb = -160.0;

    try {
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: captureSampleRate,
          numChannels: 1,
          audioInterruption: AudioInterruptionMode.none,
          androidConfig: AndroidRecordConfig(
            manageBluetooth: false,
            audioSource: AndroidAudioSource.mic,
          ),
        ),
      );
      _pcmSub = stream.listen(
        _onPcmChunk,
        onError: (Object err) {
          debugPrint('[VoiceNote] stream error: $err');
        },
      );
    } catch (_) {
      await _cleanupActiveSession(deleteFile: true);
      rethrow;
    }

    return path;
  }

  void _onPcmChunk(Uint8List chunk) {
    if (_stopping || _raf == null || chunk.isEmpty) return;

    // 1. Gabungkan byte ganjil tersisa jika chunk sebelumnya berjumlah ganjil
    Uint8List bytes = chunk;
    if (_carryByte != null) {
      final combined = Uint8List(chunk.length + 1);
      combined[0] = _carryByte!;
      combined.setRange(1, combined.length, chunk);
      _carryByte = null;
      bytes = combined;
    }
    var usableLen = bytes.length;
    if (usableLen.isOdd) {
      _carryByte = bytes[usableLen - 1];
      usableLen -= 1;
    }
    if (usableLen < 2) return;

    final inView = ByteData.sublistView(bytes, 0, usableLen);
    final inCount = usableLen ~/ 2;
    final maxOut = (inCount + _dsCount) ~/ downsampleFactor;
    final outBytes = Uint8List(maxOut * 2);
    final outView = ByteData.sublistView(outBytes);
    var outIdx = 0;

    for (var i = 0; i < inCount; i++) {
      final sample = inView.getInt16(i * 2, Endian.little);
      final absSample = sample < 0 ? -sample : sample;
      if (absSample > _windowPeak) _windowPeak = absSample;
      _windowSamples++;

      // Emit amplitudo setiap ~80ms (3840 sampel pada 48 kHz)
      if (_windowSamples >= 3840) {
        final db = computeDbFromPeak(_windowPeak);
        if (db > _maxDb) _maxDb = db;
        if (!_ampController.isClosed) {
          _ampController.add(Amplitude(current: db, max: _maxDb));
        }
        _windowPeak = 0;
        _windowSamples = 0;
      }

      // Downsample 48 kHz -> 16 kHz dengan rata-rata 3 sampel (boxcar filter)
      _dsAccum += sample;
      _dsCount++;
      if (_dsCount == downsampleFactor) {
        final averaged = (_dsAccum ~/ downsampleFactor).clamp(-32768, 32767);
        outView.setInt16(outIdx * 2, averaged, Endian.little);
        outIdx++;
        _dsAccum = 0;
        _dsCount = 0;
      }
    }

    if (outIdx > 0 && _raf != null && !_stopping) {
      final writeLen = outIdx * 2;
      _raf!.writeFromSync(outBytes, 0, writeLen);
      _dataBytes += writeLen;
    }
  }

  /// Hentikan rekaman, perbarui header WAV, dan kembalikan path file rekaman.
  Future<String?> stopRecording() async {
    _stopping = true;
    await _pcmSub?.cancel();
    _pcmSub = null;
    try {
      await _recorder.stop();
    } catch (_) {
      // Abaikan jika stream sudah berhenti
    }

    final raf = _raf;
    final path = _currentPath;
    _raf = null;
    _currentPath = null;

    if (raf != null) {
      try {
        await raf.setPosition(0);
        await raf.writeFrom(buildWavHeader(_dataBytes));
        await raf.flush();
      } finally {
        await raf.close();
      }
    }

    debugPrint('[VoiceNote] stopped path=$path dataBytes=$_dataBytes maxDb=${_maxDb.toStringAsFixed(1)}');
    if (path == null || _dataBytes == 0) {
      return null;
    }
    return path;
  }

  /// Batalkan rekaman dan hapus file sementara jika ada.
  Future<void> cancelRecording() async {
    await _cleanupActiveSession(deleteFile: true);
  }

  Future<void> _cleanupActiveSession({bool deleteFile = false}) async {
    _stopping = true;
    await _pcmSub?.cancel();
    _pcmSub = null;
    try {
      await _recorder.stop();
    } catch (_) {
      // Abaikan jika recorder tidak aktif
    }
    final raf = _raf;
    _raf = null;
    if (raf != null) {
      try {
        await raf.close();
      } catch (_) {}
    }
    final path = _currentPath;
    _currentPath = null;
    if (deleteFile && path != null) {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    }
  }

  Future<void> dispose() async {
    await _cleanupActiveSession(deleteFile: true);
    await _ampController.close();
    await _recorder.dispose();
  }
}
