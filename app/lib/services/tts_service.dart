import 'dart:async';
import 'dart:ffi';
import 'dart:io' show File, Platform;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'api_client.dart';
import 'edge_neural_tts.dart';

typedef _PlaySoundWNative = Int32 Function(Pointer<Utf16> pszSound, IntPtr hmod, Uint32 fdwSound);
typedef _PlaySoundWDart = int Function(Pointer<Utf16> pszSound, int hmod, int fdwSound);
typedef _MciSendStringWNative = Uint32 Function(
  Pointer<Utf16> lpstrCommand,
  Pointer<Utf16> lpstrReturnString,
  Uint32 uReturnLength,
  IntPtr hwndCallback,
);
typedef _MciSendStringWDart = int Function(
  Pointer<Utf16> lpstrCommand,
  Pointer<Utf16> lpstrReturnString,
  int uReturnLength,
  int hwndCallback,
);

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

/// Fallback duration estimator for 48kbps CBR MP3 (`6000 bytes/sec`).
Duration computeMp3Duration(int byteLength) {
  final rawMs = ((byteLength * 1000) / 6000.0).round();
  return Duration(milliseconds: rawMs.clamp(500, 30000));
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
  final Map<String, Future<File?>> _inflight = {};

  FlutterTts? _tts;
  bool _unavailable = false;
  DynamicLibrary? _winmm;
  _PlaySoundWDart? _playSoundW;
  _MciSendStringWDart? _mciSendStringW;
  int _playToken = 0;
  Timer? _playbackTimer;

  PlatformTtsService({this.api});

  @override
  ValueListenable<TtsPlaybackState> get playbackState => _state;

  Future<File> _cacheFileFor(String keyHex) async {
    final dir = EdgeNeuralTtsClient.cacheDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}${Platform.pathSeparator}$keyHex.mp3');
  }

  Future<File?> _ensureCachedMp3(
    String cleanText, {
    required String lang,
    required double rate,
  }) async {
    final normalizedLang = lang.toLowerCase().startsWith('ja') ? 'ja-JP' : 'en-US';
    final keyHex = ttsSha256KeyHex(cleanText, normalizedLang, rate);
    final mp3File = await _cacheFileFor(keyHex);
    if (await mp3File.exists() && await mp3File.length() >= 1000) {
      return mp3File;
    }

    final existing = _inflight[keyHex];
    if (existing != null) return existing;

    final future = () async {
      try {
        // 1. Bundled 78 neural MP3 assets (zero network, instant)
        final bundled = await BundledTtsAssetLoader.loadBundledMp3(
          text: cleanText,
          lang: normalizedLang,
          rate: rate,
        );
        if (bundled != null && bundled.length >= 1000) {
          await mp3File.writeAsBytes(bundled, flush: true);
          return mp3File;
        }

        // 2. Backend `/api/tts?format=mp3`
        if (api != null) {
          final detailed = await api!.fetchTtsAudioDetailed(
            text: cleanText,
            lang: normalizedLang,
            rate: rate,
            format: 'mp3',
          );
          final bytes = detailed.bytes;
          if (bytes != null && bytes.length >= 1000) {
            await mp3File.writeAsBytes(bytes, flush: true);
            return mp3File;
          }
        }

        // 3. Direct zero-Python Microsoft Edge Neural WebSocket synthesis
        final direct = await EdgeNeuralTtsClient.synthesizeMp3(
          cleanText,
          lang: normalizedLang,
          rate: rate,
        );
        if (direct != null && direct.length >= 1000) {
          await mp3File.writeAsBytes(direct, flush: true);
          return mp3File;
        }
        return null;
      } catch (_) {
        return null;
      } finally {
        _inflight.remove(keyHex);
      }
    }();

    _inflight[keyHex] = future;
    return future;
  }

  @override
  Future<void> prefetch(String text, {String lang = 'ja-JP', double rate = 1.0}) async {
    if (kIsWeb) return;
    final clean = sanitizeTtsTextForLang(text, lang);
    if (clean.isEmpty) return;
    final clampedRate = rate.clamp(0.6, 1.5);
    await _ensureCachedMp3(clean, lang: lang, rate: clampedRate);
  }

  @override
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 1.0}) async {
    final normalizedLang = lang.toLowerCase().startsWith('ja') ? 'ja-JP' : 'en-US';
    final clean = sanitizeTtsTextForLang(text, normalizedLang);
    if (clean.isEmpty) return false;
    final clampedRate = rate.clamp(0.6, 1.5);

    final token = ++_playToken;
    _playbackTimer?.cancel();
    _stopNativeOnly();

    if (!kIsWeb) {
      final keyHex = ttsSha256KeyHex(clean, normalizedLang, clampedRate);
      final maybeFile = await _cacheFileFor(keyHex);
      final hasLocalCache = await maybeFile.exists() && await maybeFile.length() >= 1000;

      if (!hasLocalCache) {
        _state.value = TtsPlaybackState(
          phase: TtsAudioPhase.loading,
          activeText: clean,
          activeLang: normalizedLang,
          rate: clampedRate,
        );
      }

      final file = await _ensureCachedMp3(clean, lang: normalizedLang, rate: clampedRate);
      if (token != _playToken) return false;

      if (file != null) {
        final bytes = await file.readAsBytes();
        final played = await _playNativeMp3(file.path);
        if (played.ok && token == _playToken) {
          final dur = played.duration ?? computeMp3Duration(bytes.length);
          _state.value = TtsPlaybackState(
            phase: TtsAudioPhase.playing,
            activeText: clean,
            activeLang: normalizedLang,
            rate: clampedRate,
            duration: dur,
          );
          _playbackTimer = Timer(dur, () {
            if (_playToken == token) {
              _state.value = const TtsPlaybackState();
            }
          });
          return true;
        }
      }
    }

    // 4. Strictly validated OS FlutterTts fallback ONLY if an exact matching language voice exists!
    // NEVER speak Japanese with a Korean/English voice!
    if (_unavailable) {
      if (_playToken == token) _state.value = const TtsPlaybackState();
      return false;
    }

    try {
      _tts ??= FlutterTts();
      final prefix = normalizedLang.startsWith('ja') ? 'ja' : 'en';
      final voices = await _tts!.getVoices;
      Map<String, String>? matchedVoice;
      if (voices is List) {
        for (final v in voices) {
          if (v is Map) {
            final locale = (v['locale'] ?? v['language'] ?? '').toString().toLowerCase();
            if (locale.startsWith(prefix)) {
              matchedVoice = {
                'name': (v['name'] ?? '').toString(),
                'locale': (v['locale'] ?? normalizedLang).toString(),
              };
              break;
            }
          }
        }
      }
      if (matchedVoice == null || matchedVoice['name']!.isEmpty) {
        if (_playToken == token) _state.value = const TtsPlaybackState();
        return false;
      }

      await _tts!.setVoice(matchedVoice);
      await _tts!.setSpeechRate((0.48 * clampedRate).clamp(0.25, 0.9));
      if (token != _playToken) return false;

      _state.value = TtsPlaybackState(
        phase: TtsAudioPhase.playing,
        activeText: clean,
        activeLang: normalizedLang,
        rate: clampedRate,
        duration: const Duration(seconds: 3),
      );
      await _tts!.speak(clean);
      _playbackTimer = Timer(const Duration(seconds: 3), () {
        if (_playToken == token) {
          _state.value = const TtsPlaybackState();
        }
      });
      return true;
    } catch (_) {
      _unavailable = true;
      if (_playToken == token) _state.value = const TtsPlaybackState();
      return false;
    }
  }

  Future<({bool ok, Duration? duration})> _playNativeMp3(String path) async {
    if (Platform.isWindows) {
      return _playMp3WindowsMci(path);
    }
    if (Platform.isAndroid) {
      try {
        final ok = await _channel.invokeMethod<bool>('playAudioFile', {'path': path});
        return (ok: ok ?? false, duration: null);
      } catch (_) {
        return (ok: false, duration: null);
      }
    }
    return (ok: false, duration: null);
  }

  String _mciSend(String command) {
    _winmm ??= DynamicLibrary.open('winmm.dll');
    _mciSendStringW ??= _winmm!.lookupFunction<_MciSendStringWNative, _MciSendStringWDart>('mciSendStringW');
    final cmdPtr = command.toNativeUtf16();
    final retPtr = calloc<Uint16>(256).cast<Utf16>();
    try {
      final rc = _mciSendStringW!(cmdPtr, retPtr, 255, 0);
      if (rc != 0) return '__ERR_$rc';
      return retPtr.toDartString().trim();
    } finally {
      calloc.free(cmdPtr);
      calloc.free(retPtr);
    }
  }

  ({bool ok, Duration? duration}) _playMp3WindowsMci(String path) {
    try {
      _mciSend('close hardstudy_tts');
      final openRes = _mciSend('open "$path" type mpegvideo alias hardstudy_tts');
      if (openRes.startsWith('__ERR_')) {
        return (ok: false, duration: null);
      }
      _mciSend('set hardstudy_tts time format milliseconds');
      final lenStr = _mciSend('status hardstudy_tts length');
      final ms = int.tryParse(lenStr);
      final playRes = _mciSend('play hardstudy_tts');
      if (playRes.startsWith('__ERR_')) {
        return (ok: false, duration: null);
      }
      return (
        ok: true,
        duration: (ms != null && ms > 0) ? Duration(milliseconds: ms.clamp(500, 30000)) : null,
      );
    } catch (_) {
      return (ok: false, duration: null);
    }
  }

  void _stopNativeOnly() {
    if (!kIsWeb) {
      try {
        if (Platform.isWindows) {
          if (_mciSendStringW != null) {
            _mciSend('close hardstudy_tts');
          }
          if (_playSoundW != null) {
            _playSoundW!(nullptr, 0, 0);
          } else {
            _winmm ??= DynamicLibrary.open('winmm.dll');
            _playSoundW = _winmm!.lookupFunction<_PlaySoundWNative, _PlaySoundWDart>('PlaySoundW');
            _playSoundW!(nullptr, 0, 0);
          }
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
