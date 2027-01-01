import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// [Inisiatif UAS] Pembungkus plugin perekam suara (`record`) untuk Voice Note.
class VoiceNoteService {
  final AudioRecorder _recorder = AudioRecorder();
  String? _currentPath;

  /// Cek & minta izin mikrofon.
  Future<bool> hasPermission() => _recorder.hasPermission();

  /// Aliran level suara mikrofon saat merekam (~12 fps untuk visualizer WA).
  Stream<Amplitude> get amplitudeStream =>
      _recorder.onAmplitudeChanged(const Duration(milliseconds: 80));

  /// Mulai merekam suara ke file `.m4a` sementara.
  /// Memakai MediaRecorder legacy + mono 44.1kHz agar stabil di semua HP Android.
  Future<String> startRecording() async {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/vn_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 96000,
        sampleRate: 44100,
        numChannels: 1,
        androidConfig: AndroidRecordConfig(
          useLegacy: true,
          manageBluetooth: false,
          audioSource: AndroidAudioSource.mic,
        ),
      ),
      path: path,
    );
    _currentPath = path;
    return path;
  }

  /// Hentikan rekaman dan kembalikan path file hasil rekaman.
  Future<String?> stopRecording() async {
    final recorded = await _recorder.stop();
    final path = recorded ?? _currentPath;
    _currentPath = null;
    return path;
  }

  /// Batalkan rekaman dan hapus file sementara jika ada.
  Future<void> cancelRecording() async {
    try {
      await _recorder.stop();
    } catch (_) {
      // Abaikan jika recorder tidak aktif
    }
    final path = _currentPath;
    _currentPath = null;
    if (path != null) {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    }
  }

  Future<void> dispose() => _recorder.dispose();
}
