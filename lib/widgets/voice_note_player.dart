import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/api/api_service.dart';
import 'package:latihan_009_aplikasi_mobile/utils/chat_format.dart';
import 'package:latihan_009_aplikasi_mobile/widgets/voice_waveform.dart';

/// Pemutar Voice Note ala WhatsApp di dalam gelembung chat.
/// Memastikan hanya 1 voice note yang diputar pada satu waktu.
class VoiceNotePlayer extends StatefulWidget {
  final String mediaUrl;
  final int? durationS;
  final bool isMine;

  const VoiceNotePlayer({
    super.key,
    required this.mediaUrl,
    this.durationS,
    required this.isMine,
  });

  static final Map<String, List<double>> _waveformCache = {};

  /// Pindahkan cache waveform dari path lokal sementara ke URL server saat pesan terkirim.
  static void aliasWaveform(String fromKey, String toKey) {
    final cached = _waveformCache[fromKey];
    if (cached != null) {
      _waveformCache[toKey] = cached;
    }
  }

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  static const int _barCount = 24;
  static _VoiceNotePlayerState? _activePlayer;

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;

  late List<double> _bars;
  bool _loading = false;
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _total = Duration.zero;

  @override
  void initState() {
    super.initState();
    _bars = VoiceNotePlayer._waveformCache[widget.mediaUrl] ??
        fallbackWaveform(widget.mediaUrl, barCount: _barCount);
    if (widget.durationS != null && widget.durationS! > 0) {
      _total = Duration(seconds: widget.durationS!);
    }
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _playing = state == PlayerState.playing);
    });
    _posSub = _player.onPositionChanged.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _durSub = _player.onDurationChanged.listen((dur) {
      if (mounted && dur > Duration.zero) setState(() => _total = dur);
    });
    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _position = Duration.zero;
        });
      }
    });
    _loadRealWaveform();
  }

  @override
  void didUpdateWidget(covariant VoiceNotePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaUrl != widget.mediaUrl) {
      _bars = VoiceNotePlayer._waveformCache[widget.mediaUrl] ??
          fallbackWaveform(widget.mediaUrl, barCount: _barCount);
      _loadRealWaveform();
    }
  }

  Future<void> _loadRealWaveform() async {
    final key = widget.mediaUrl;
    if (VoiceNotePlayer._waveformCache.containsKey(key)) return;
    try {
      File? file;
      if (_isLocalPath) {
        final f = File(key);
        if (await f.exists()) file = f;
      } else if (Firebase.apps.isNotEmpty) {
        file = await ApiService.downloadVoiceNote(key);
      }
      if (file == null) return;
      await _applyWaveformFromFile(key, file);
    } catch (_) {
      // Tetap gunakan fallback jika file belum dapat diunduh
    }
  }

  Future<void> _applyWaveformFromFile(String key, File file) async {
    final bytes = await file.readAsBytes();
    final extracted = extractWaveformFromBytes(bytes, barCount: _barCount);
    final result = extracted ?? fallbackWaveform(key, barCount: _barCount);
    VoiceNotePlayer._waveformCache[key] = result;
    if (mounted && widget.mediaUrl == key) {
      setState(() => _bars = result);
    }
  }

  @override
  void dispose() {
    if (_activePlayer == this) _activePlayer = null;
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  bool get _isLocalPath =>
      !widget.mediaUrl.startsWith('/me/') &&
      !widget.mediaUrl.startsWith('http');

  Future<void> _toggle() async {
    if (_loading) return;
    if (_playing) {
      await _player.pause();
      return;
    }

    // Hentikan player lain yang sedang aktif
    if (_activePlayer != null && _activePlayer != this) {
      await _activePlayer!._player.pause();
    }
    _activePlayer = this;

    if (_position > Duration.zero && _total > Duration.zero) {
      await _player.resume();
      return;
    }

    setState(() => _loading = true);
    try {
      final path = _isLocalPath
          ? widget.mediaUrl
          : (await ApiService.downloadVoiceNote(widget.mediaUrl)).path;
      if (!VoiceNotePlayer._waveformCache.containsKey(widget.mediaUrl)) {
        unawaited(_applyWaveformFromFile(widget.mediaUrl, File(path)));
      }
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gainTransient,
          ),
        ),
      );
      await _player.setVolume(1.0);
      await _player.play(DeviceFileSource(path));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memutar pesan suara: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalMs = _total.inMilliseconds;
    final progress = totalMs <= 0
        ? 0.0
        : (_position.inMilliseconds / totalMs).clamp(0.0, 1.0);
    final displayedS = _playing || _position > Duration.zero
        ? _position.inSeconds
        : (widget.durationS ?? _total.inSeconds);
    final accent =
        widget.isMine ? const Color(0xFF008069) : const Color(0xFF1DAA61);

    return SizedBox(
      width: 215,
      child: Row(
        children: [
          InkWell(
            onTap: _toggle,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: _loading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    )
                  : Icon(
                      _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: accent,
                      size: 26,
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 26,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _bars.length; i++)
                        Container(
                          width: 3,
                          height: 3.5 + 21.5 * _bars[i],
                          decoration: BoxDecoration(
                            color: (i / _bars.length) <= progress
                                ? accent
                                : Colors.black26,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  formatVoiceDuration(displayedS),
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
