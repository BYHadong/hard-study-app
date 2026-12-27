import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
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
  final String stopReason;

  const SttStopResult({
    required this.transcript,
    required this.engine,
    this.lowVolumeWarning = false,
    this.micLevel = 0.0,
    this.stopReason = 'stopped',
  });
}

abstract class SttService {
  Future<bool> ensureInitialized();
  Future<bool> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
    void Function(String phase)? onPhaseChanged,
    void Function(SttStopResult? result)? onAutoStopped,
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
  void Function(String phase)? _activePhaseCallback;
  void Function(SttStopResult? result)? _activeAutoStopCallback;

  int _sessionToken = 0;
  Timer? _pollTimer;
  bool _pollInFlight = false;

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

  void _cancelPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _pollInFlight = false;
  }

  @override
  Future<bool> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
    void Function(String phase)? onPhaseChanged,
    void Function(SttStopResult? result)? onAutoStopped,
  }) async {
    _cancelPolling();
    final token = ++_sessionToken;
    _activeLocale = localeId;
    _activeCallback = onResult;
    _activePhaseCallback = onPhaseChanged;
    _activeAutoStopCallback = onAutoStopped;

    // 1. On Windows with backend online, use direct PC mic -> faster-whisper-small + 2s silence VAD
    if (!kIsWeb && api != null) {
      try {
        if (Platform.isWindows) {
          final started = await api!.startSttRecording(
            lang: localeId,
            maxSeconds: 15,
            silenceTimeoutSec: 2.0,
          );
          if (started && token == _sessionToken) {
            _neuralActive = true;
            _activePhaseCallback?.call('listening');
            _startWindowsPolling(token);
            return true;
          }
        } else if (Platform.isAndroid) {
          final started = await _channel.invokeMethod<bool>('startMicRecording');
          if (started == true && token == _sessionToken) {
            _androidRecording = true;
            _activePhaseCallback?.call('listening');
            _startAndroidAmplitudeVad(token);
            return true;
          }
        }
      } catch (_) {}
    }

    // 2. Fallback to offline OS SpeechToText with strict target locale resolution + 2s pause
    final ok = await ensureInitialized();
    if (!ok || _speech == null || token != _sessionToken) return false;
    try {
      final resolvedLocale = await _resolveSpeechLocale(localeId);
      _activePhaseCallback?.call('listening');
      await _speech!.listen(
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 2),
          partialResults: true,
          localeId: resolvedLocale,
        ),
        onResult: (res) {
          if (token != _sessionToken) return;
          final cleaned = TextNormalizer.sanitizeTranscriptForLanguage(
            res.recognizedWords,
            localeId,
          );
          onResult(cleaned, res.finalResult);
          if (res.finalResult) {
            _activeAutoStopCallback?.call(
              SttStopResult(
                transcript: cleaned,
                engine: 'os-speech-to-text',
                stopReason: 'silence_timeout',
              ),
            );
          }
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  void _startWindowsPolling(int token) {
    var notifiedSpeech = false;
    _pollTimer = Timer.periodic(const Duration(milliseconds: 220), (_) async {
      if (token != _sessionToken || !_neuralActive || _pollInFlight || api == null) return;
      _pollInFlight = true;
      try {
        final res = await api!.pollSttRecording();
        if (token != _sessionToken || res == null) return;

        if (res['speech_detected'] == true && !notifiedSpeech) {
          notifiedSpeech = true;
          _activePhaseCallback?.call('speech_detected');
        }

        if (res['completed'] == true) {
          _cancelPolling();
          _neuralActive = false;
          final raw = res['transcript'] as String? ?? '';
          final cleaned = TextNormalizer.sanitizeTranscriptForLanguage(raw, _activeLocale);
          final stopResult = SttStopResult(
            transcript: cleaned,
            engine: res['engine'] as String? ?? 'faster-whisper-small',
            lowVolumeWarning: res['low_volume_warning'] as bool? ?? false,
            micLevel: (res['mic_level'] as num?)?.toDouble() ?? 0.0,
            stopReason: res['stop_reason'] as String? ?? 'silence_timeout',
          );
          if (cleaned.isNotEmpty) {
            _activeCallback?.call(cleaned, true);
          }
          _activeAutoStopCallback?.call(stopResult);
        }
      } catch (_) {
        // Keep polling gracefully on transient error.
      } finally {
        _pollInFlight = false;
      }
    });
  }

  void _startAndroidAmplitudeVad(int token) {
    final startedAt = DateTime.now();
    DateTime? lastSpeechAt;
    var speechDetected = false;
    var speechTicks = 0;
    var noiseAmp = 600.0;

    _pollTimer = Timer.periodic(const Duration(milliseconds: 200), (_) async {
      if (token != _sessionToken || !_androidRecording || _pollInFlight) return;
      _pollInFlight = true;
      try {
        final amp = await _channel.invokeMethod<int>('getMicAmplitude') ?? 0;
        if (token != _sessionToken || !_androidRecording) return;

        final now = DateTime.now();
        final totalSec = now.difference(startedAt).inMilliseconds / 1000.0;
        final threshold = math.max(900.0, noiseAmp * 2.5);

        if (amp >= threshold) {
          speechTicks++;
          lastSpeechAt = now;
          if (!speechDetected && speechTicks >= 2) {
            speechDetected = true;
            _activePhaseCallback?.call('speech_detected');
          }
        } else if (!speechDetected) {
          final clamped = amp.toDouble().clamp(300.0, 2500.0);
          noiseAmp = (noiseAmp * 0.85) + (clamped * 0.15);
        }

        final silenceSec = lastSpeechAt != null ? now.difference(lastSpeechAt!).inMilliseconds / 1000.0 : 0.0;
        final shouldStop = (speechDetected && silenceSec >= 2.0) ||
            (!speechDetected && totalSec >= 6.0) ||
            totalSec >= 15.0;

        if (shouldStop) {
          _cancelPolling();
          _activePhaseCallback?.call('transcribing');
          final stopRes = await _stopAndroidAndTranscribe();
          if (token == _sessionToken) {
            _activeAutoStopCallback?.call(stopRes);
          }
        }
      } catch (_) {
      } finally {
        _pollInFlight = false;
      }
    });
  }

  Future<SttStopResult?> _stopAndroidAndTranscribe() async {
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
          if (cleaned.isNotEmpty) {
            _activeCallback?.call(cleaned, true);
          }
          return SttStopResult(
            transcript: cleaned,
            engine: res['engine'] as String? ?? 'faster-whisper-small',
            lowVolumeWarning: res['low_volume_warning'] as bool? ?? false,
            micLevel: (res['mic_level'] as num?)?.toDouble() ?? 0.0,
            stopReason: 'silence_timeout',
          );
        }
      }
    } catch (_) {}
    return null;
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
    _sessionToken++;
    _cancelPolling();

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
          stopReason: res['stop_reason'] as String? ?? 'manual_stop',
        );
      }
      return null;
    }

    // 2. Android MediaRecorder stop -> upload base64 m4a to Whisper backend
    if (_androidRecording) {
      return _stopAndroidAndTranscribe();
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
  final bool shouldStartSucceed;
  void Function(String text, bool isFinal)? _lastOnResult;
  void Function(String phase)? _lastOnPhaseChanged;
  void Function(SttStopResult? result)? _lastOnAutoStopped;

  NoopSttService({this.shouldStartSucceed = false});

  @override
  bool get isListening => false;

  @override
  Future<bool> ensureInitialized() async => shouldStartSucceed;

  @override
  Future<bool> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
    void Function(String phase)? onPhaseChanged,
    void Function(SttStopResult? result)? onAutoStopped,
  }) async {
    _lastOnResult = onResult;
    _lastOnPhaseChanged = onPhaseChanged;
    _lastOnAutoStopped = onAutoStopped;
    return shouldStartSucceed;
  }

  void triggerPhase(String phase) {
    _lastOnPhaseChanged?.call(phase);
  }

  void triggerAutoStop(SttStopResult result) {
    if (result.transcript.isNotEmpty) {
      _lastOnResult?.call(result.transcript, true);
    }
    _lastOnAutoStopped?.call(result);
  }

  @override
  Future<SttStopResult?> stopListening() async => null;
}
