import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io' show Directory, File, Platform;
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'api_client.dart';

typedef _PlaySoundWNative = Int32 Function(Pointer<Utf16> pszSound, IntPtr hmod, Uint32 fdwSound);
typedef _PlaySoundWDart = int Function(Pointer<Utf16> pszSound, int hmod, int fdwSound);

const int _sndAsync = 0x0001;
const int _sndNoDefault = 0x0002;
const int _sndFilename = 0x00020000;

enum TtsAudioPhase { idle, loading, playing }

class TtsPlaybackState {
  final TtsAudioPhase phase;
  final String? activeText;
  final String? activeLang;
  final double rate;
  final Duration duration;

  const TtsPlaybackState({
    this.phase = TtsAudioPhase.idle,
    this.activeText,
    this.activeLang,
    this.rate = 1.0,
    this.duration = Duration.zero,
  });

  bool get isLoading => phase == TtsAudioPhase.loading;
  bool get isPlaying => phase == TtsAudioPhase.playing;
  bool get isActive => phase != TtsAudioPhase.idle;
}

/// Computes WAV playback duration from [byteLength] (or RIFF header bytes
/// 28..31 LE when [wavBytes] is provided). Clamped cleanly to 500ms..30000ms.
Duration computeWavDuration(int byteLength, {int byteRate = 48000, Uint8List? wavBytes}) {
  var effectiveByteRate = byteRate > 0 ? byteRate : 48000;
  var dataBytes = byteLength > 44 ? byteLength - 44 : 0;

  if (wavBytes != null && wavBytes.length >= 44) {
    final bd = ByteData.sublistView(wavBytes);
    final isRiff = wavBytes[0] == 0x52 && wavBytes[1] == 0x49 && wavBytes[2] == 0x46 && wavBytes[3] == 0x46;
    if (isRiff) {
      final headerRate = bd.getUint32(28, Endian.little);
      if (headerRate >= 4000 && headerRate <= 384000) {
        effectiveByteRate = headerRate;
      }
      dataBytes = wavBytes.length - 44;
    }
  }

  final rawMs = ((dataBytes * 1000) / effectiveByteRate).round();
  final clampedMs = rawMs.clamp(500, 30000);
  return Duration(milliseconds: clampedMs);
}

abstract class TtsService {
  ValueListenable<TtsPlaybackState> get playbackState;
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 1.0});
  Future<void> prefetch(String text, {String lang = 'ja-JP', double rate = 1.0});
  Future<void> stop();
}

class PlatformTtsService implements TtsService {
  static const MethodChannel _channel = MethodChannel('com.hardstudy/gate');
  final ApiClient? api;
  final ValueNotifier<TtsPlaybackState> _state = ValueNotifier(const TtsPlaybackState());
  final Map<String, Future<({File? file, bool networkError})>> _inflight = {};

  FlutterTts? _tts;
  bool _unavailable = false;
  DynamicLibrary? _winmm;
  _PlaySoundWDart? _playSoundW;
  int _playToken = 0;
  Timer? _playbackTimer;

  PlatformTtsService({this.api});

  @override
  ValueListenable<TtsPlaybackState> get playbackState => _state;

  String _cacheKey(String text, String lang, double rate) {
    final rateKey = rate.clamp(0.6, 1.5).toStringAsFixed(2);
    return sha256.convert(utf8.encode('$lang|$rateKey|$text')).toString().substring(0, 24);
  }

  Future<File> _cacheFileFor(String key) async {
    final cacheDir = Directory('${Directory.systemTemp.path}${Platform.pathSeparator}hard_study_tts_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    return File('${cacheDir.path}${Platform.pathSeparator}$key.wav');
  }

  Future<({File? file, bool networkError})> _ensureCachedWav(
    String text, {
    required String lang,
    required double rate,
  }) async {
    final key = _cacheKey(text, lang, rate);
    final wavFile = await _cacheFileFor(key);
    if (await wavFile.exists() && await wavFile.length() >= 44) {
      return (file: wavFile, networkError: false);
    }

    final existing = _inflight[key];
    if (existing != null) {
      return existing;
    }

    final future = () async {
      try {
        final detailed = await api!.fetchTtsAudioDetailed(
          text: text,
          lang: lang,
          rate: rate,
          format: 'wav',
        );
        final bytes = detailed.bytes;
        if (bytes == null || bytes.length < 44) {
          return (file: null, networkError: detailed.networkError);
        }
        await wavFile.writeAsBytes(bytes, flush: true);
        return (file: wavFile, networkError: false);
      } catch (_) {
        return (file: null, networkError: false);
      } finally {
        _inflight.remove(key);
      }
    }();

    _inflight[key] = future;
    return future;
  }

  @override
  Future<void> prefetch(String text, {String lang = 'ja-JP', double rate = 1.0}) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty || kIsWeb || api == null) return;
    final clampedRate = rate.clamp(0.6, 1.5);
    await _ensureCachedWav(cleaned, lang: lang, rate: clampedRate);
  }

  @override
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 1.0}) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return false;
    final clampedRate = rate.clamp(0.6, 1.5);

    final token = ++_playToken;
    _playbackTimer?.cancel();
    _stopNativeOnly();

    var shouldFallbackOffline = api == null || kIsWeb;

    // 1. Try neural cached WAV from Python backend (/api/tts?format=wav)
    if (!kIsWeb && api != null) {
      final key = _cacheKey(cleaned, lang, clampedRate);
      final maybeFile = await _cacheFileFor(key);
      final hasLocalCache = await maybeFile.exists() && await maybeFile.length() >= 44;

      if (!hasLocalCache) {
        _state.value = TtsPlaybackState(
          phase: TtsAudioPhase.loading,
          activeText: cleaned,
          activeLang: lang,
          rate: clampedRate,
        );
      }

      final fetched = await _ensureCachedWav(cleaned, lang: lang, rate: clampedRate);
      if (token != _playToken) return false;

      if (fetched.file != null) {
        final bytes = await fetched.file!.readAsBytes();
        final duration = computeWavDuration(bytes.length, wavBytes: bytes);
        final played = await _playNativeFile(fetched.file!.path);
        if (played && token == _playToken) {
          _state.value = TtsPlaybackState(
            phase: TtsAudioPhase.playing,
            activeText: cleaned,
            activeLang: lang,
            rate: clampedRate,
            duration: duration,
          );
          _playbackTimer = Timer(duration, () {
            if (_playToken == token) {
              _state.value = const TtsPlaybackState();
            }
          });
          return true;
        }
        return false;
      }

      // CRITICAL: Never fall back to robotic Windows SAPI5 when backend is reachable!
      shouldFallbackOffline = fetched.networkError;
      if (!shouldFallbackOffline) {
        if (_playToken == token) {
          _state.value = const TtsPlaybackState();
        }
        return false;
      }
    }

    // 2. Offline fallback only (api == null or SocketException/ClientException)
    if (!shouldFallbackOffline || _unavailable) {
      if (_playToken == token) {
        _state.value = const TtsPlaybackState();
      }
      return false;
    }

    try {
      _tts ??= FlutterTts();
      await _tts!.setLanguage(lang);
      await _tts!.setSpeechRate((0.48 * clampedRate).clamp(0.25, 0.9));
      if (token != _playToken) return false;
      _state.value = TtsPlaybackState(
        phase: TtsAudioPhase.playing,
        activeText: cleaned,
        activeLang: lang,
        rate: clampedRate,
        duration: const Duration(seconds: 3),
      );
      await _tts!.speak(cleaned);
      _playbackTimer = Timer(const Duration(seconds: 3), () {
        if (_playToken == token) {
          _state.value = const TtsPlaybackState();
        }
      });
      return true;
    } catch (_) {
      _unavailable = true;
      if (_playToken == token) {
        _state.value = const TtsPlaybackState();
      }
      return false;
    }
  }

  Future<bool> _playNativeFile(String path) async {
    if (Platform.isWindows) {
      return _playWavWindows(path);
    }
    if (Platform.isAndroid) {
      try {
        final ok = await _channel.invokeMethod<bool>('playAudioFile', {'path': path});
        return ok ?? false;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  bool _playWavWindows(String path) {
    try {
      _winmm ??= DynamicLibrary.open('winmm.dll');
      _playSoundW ??= _winmm!.lookupFunction<_PlaySoundWNative, _PlaySoundWDart>('PlaySoundW');
      final ptr = path.toNativeUtf16();
      try {
        final rc = _playSoundW!(ptr, 0, _sndFilename | _sndAsync | _sndNoDefault);
        return rc != 0;
      } finally {
        calloc.free(ptr);
      }
    } catch (_) {
      return false;
    }
  }

  void _stopNativeOnly() {
    if (!kIsWeb) {
      try {
        if (Platform.isWindows && _playSoundW != null) {
          _playSoundW!(nullptr, 0, 0);
        }
      } catch (_) {}
    }
  }

  @override
  Future<void> stop() async {
    _playToken++;
    _playbackTimer?.cancel();
    _stopNativeOnly();
    if (!kIsWeb) {
      try {
        if (Platform.isAndroid) {
          await _channel.invokeMethod<void>('stopAudioFile');
        }
      } catch (_) {}
    }
    if (_tts != null) {
      try {
        await _tts!.stop();
      } catch (_) {}
    }
    _state.value = const TtsPlaybackState();
  }
}

class NoopTtsService implements TtsService {
  final ValueNotifier<TtsPlaybackState> _state = ValueNotifier(const TtsPlaybackState());
  final List<({String text, String lang, double rate})> spoken = [];
  final List<({String text, String lang, double rate})> prefetched = [];
  int stopCount = 0;

  @override
  ValueListenable<TtsPlaybackState> get playbackState => _state;

  @override
  Future<void> prefetch(String text, {String lang = 'ja-JP', double rate = 1.0}) async {
    prefetched.add((text: text, lang: lang, rate: rate));
  }

  @override
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 1.0}) async {
    spoken.add((text: text, lang: lang, rate: rate));
    _state.value = TtsPlaybackState(
      phase: TtsAudioPhase.playing,
      activeText: text,
      activeLang: lang,
      rate: rate,
      duration: const Duration(seconds: 2),
    );
    return true;
  }

  @override
  Future<void> stop() async {
    stopCount++;
    _state.value = const TtsPlaybackState();
  }
}
