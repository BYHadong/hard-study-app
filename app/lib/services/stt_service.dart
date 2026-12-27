import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'api_client.dart';
import 'text_normalizer.dart';

class SttStopResult {
  final String transcript;
  final String engine;
  final bool lowVolumeWarning;
  final double micLevel;

  const SttStopResult({
    required this.transcript,
    required this.engine,
    this.lowVolumeWarning = false,
    this.micLevel = 0.0,
  });
}

abstract class SttService {
  Future<bool> ensureInitialized();
  Future<bool> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
  });
  Future<SttStopResult?> stopListening();
  bool get isListening;
}

class PlatformSttService implements SttService {
  static const MethodChannel _channel = MethodChannel('com.hardstudy/gate');
  final ApiClient? api;

  SpeechToText? _speech;
  bool _initialized = false;
  bool _available = false;
  bool _neuralActive = false;
  bool _androidRecording = false;
  String _activeLocale = 'ja-JP';
  void Function(String text, bool isFinal)? _activeCallback;

  PlatformSttService({this.api});

  @override
  bool get isListening => _neuralActive || _androidRecording || (_speech?.isListening ?? false);

  @override
  Future<bool> ensureInitialized() async {
    if (_initialized) return _available;
    _initialized = true;
    try {
      _speech = SpeechToText();
      _available = await _speech!.initialize(
        onError: (_) {},
        onStatus: (_) {},
      );
      return _available;
    } catch (_) {
      _available = false;
      return false;
    }
  }

  @override
  Future<bool> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
  }) async {
    _activeLocale = localeId;
    _activeCallback = onResult;

    // 1. On Windows with backend online, use direct PC mic -> faster-whisper-small
    if (!kIsWeb && api != null) {
      try {
        if (Platform.isWindows) {
          final started = await api!.startSttRecording(lang: localeId, maxSeconds: 12);
          if (started) {
            _neuralActive = true;
            return true;
          }
        } else if (Platform.isAndroid) {
          final started = await _channel.invokeMethod<bool>('startMicRecording');
          if (started == true) {
            _androidRecording = true;
            return true;
          }
        }
      } catch (_) {}
    }

    // 2. Fallback to offline OS SpeechToText with strict target locale resolution
    final ok = await ensureInitialized();
    if (!ok || _speech == null) return false;
    try {
      final resolvedLocale = await _resolveSpeechLocale(localeId);
      await _speech!.listen(
        listenOptions: SpeechListenOptions(
          partialResults: true,
          localeId: resolvedLocale,
        ),
        onResult: (res) {
          final cleaned = TextNormalizer.sanitizeTranscriptForLanguage(
            res.recognizedWords,
            localeId,
          );
          onResult(cleaned, res.finalResult);
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String> _resolveSpeechLocale(String targetLocale) async {
    final wantsEn = targetLocale.toLowerCase().startsWith('en');
    final prefix = wantsEn ? 'en' : 'ja';
    try {
      final locales = await _speech!.locales();
      for (final loc in locales) {
        final norm = loc.localeId.toLowerCase().replaceAll('-', '_');
        if (norm == (wantsEn ? 'en_us' : 'ja_jp')) return loc.localeId;
      }
      for (final loc in locales) {
        if (loc.localeId.toLowerCase().startsWith(prefix)) return loc.localeId;
      }
    } catch (_) {}
    return targetLocale;
  }

  @override
  Future<SttStopResult?> stopListening() async {
    // 1. Windows Neural Whisper stop
    if (_neuralActive && api != null) {
      _neuralActive = false;
      final res = await api!.stopSttRecording();
      if (res != null) {
        final raw = res['transcript'] as String? ?? '';
        final cleaned = TextNormalizer.sanitizeTranscriptForLanguage(raw, _activeLocale);
        _activeCallback?.call(cleaned, true);
        return SttStopResult(
          transcript: cleaned,
          engine: res['engine'] as String? ?? 'faster-whisper-small',
          lowVolumeWarning: res['low_volume_warning'] as bool? ?? false,
          micLevel: (res['mic_level'] as num?)?.toDouble() ?? 0.0,
        );
      }
      return null;
    }

    // 2. Android MediaRecorder stop -> upload base64 m4a to Whisper backend
    if (_androidRecording) {
      _androidRecording = false;
      try {
        final base64Audio = await _channel.invokeMethod<String>('stopMicRecording');
        if (base64Audio != null && base64Audio.isNotEmpty && api != null) {
          final res = await api!.transcribeSttAudio(
            audioBase64: base64Audio,
            filename: 'mic.m4a',
            lang: _activeLocale,
          );
          if (res != null) {
            final raw = res['transcript'] as String? ?? '';
            final cleaned = TextNormalizer.sanitizeTranscriptForLanguage(raw, _activeLocale);
            _activeCallback?.call(cleaned, true);
            return SttStopResult(
              transcript: cleaned,
              engine: res['engine'] as String? ?? 'faster-whisper-small',
              lowVolumeWarning: res['low_volume_warning'] as bool? ?? false,
              micLevel: (res['mic_level'] as num?)?.toDouble() ?? 0.0,
            );
          }
        }
      } catch (_) {}
      return null;
    }

    // 3. Offline plugin stop
    if (_speech != null) {
      try {
        await _speech!.stop();
      } catch (_) {}
    }
    return null;
  }
}

class NoopSttService implements SttService {
  @override
  bool get isListening => false;

  @override
  Future<bool> ensureInitialized() async => false;

  @override
  Future<bool> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
  }) async {
    return false;
  }

  @override
  Future<SttStopResult?> stopListening() async => null;
}
