import 'dart:convert';
import 'dart:ffi';
import 'dart:io' show Directory, File, Platform;
import 'package:crypto/crypto.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'api_client.dart';

typedef _PlaySoundWNative = Int32 Function(Pointer<Utf16> pszSound, IntPtr hmod, Uint32 fdwSound);
typedef _PlaySoundWDart = int Function(Pointer<Utf16> pszSound, int hmod, int fdwSound);

const int _sndAsync = 0x0001;
const int _sndNoDefault = 0x0002;
const int _sndFilename = 0x00020000;

abstract class TtsService {
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 1.0});
  Future<void> stop();
}

class PlatformTtsService implements TtsService {
  static const MethodChannel _channel = MethodChannel('com.hardstudy/gate');
  final ApiClient? api;
  FlutterTts? _tts;
  bool _unavailable = false;
  DynamicLibrary? _winmm;
  _PlaySoundWDart? _playSoundW;

  PlatformTtsService({this.api});

  @override
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 1.0}) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return false;
    final clampedRate = rate.clamp(0.6, 1.5);

    // 1. Try neural cached WAV from Python backend (/api/tts?format=wav)
    if (!kIsWeb && api != null) {
      final playedNeural = await _tryPlayNeuralWav(cleaned, lang: lang, rate: clampedRate);
      if (playedNeural) return true;
    }

    // 2. Fallback to offline OS FlutterTts (scales speed cleanly for SAPI/TTS engines)
    if (_unavailable) return false;
    try {
      _tts ??= FlutterTts();
      await _tts!.setLanguage(lang);
      await _tts!.setSpeechRate((0.48 * clampedRate).clamp(0.25, 0.9));
      await _tts!.speak(cleaned);
      return true;
    } catch (_) {
      _unavailable = true;
      return false;
    }
  }

  Future<bool> _tryPlayNeuralWav(String text, {required String lang, required double rate}) async {
    try {
      final key = sha256.convert(utf8.encode('$lang|$rate|$text')).toString().substring(0, 24);
      final cacheDir = Directory('${Directory.systemTemp.path}${Platform.pathSeparator}hard_study_tts_cache');
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }
      final wavFile = File('${cacheDir.path}${Platform.pathSeparator}$key.wav');

      if (!await wavFile.exists() || await wavFile.length() < 44) {
        final bytes = await api!.fetchTtsAudioBytes(
          text: text,
          lang: lang,
          rate: rate,
          format: 'wav',
        );
        if (bytes == null || bytes.length < 44) return false;
        await wavFile.writeAsBytes(bytes, flush: true);
      }

      if (Platform.isWindows) {
        return _playWavWindows(wavFile.path);
      }
      if (Platform.isAndroid) {
        final ok = await _channel.invokeMethod<bool>('playAudioFile', {'path': wavFile.path});
        return ok ?? false;
      }
    } catch (_) {
      return false;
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

  @override
  Future<void> stop() async {
    if (!kIsWeb) {
      try {
        if (Platform.isWindows && _playSoundW != null) {
          _playSoundW!(nullptr, 0, 0);
        } else if (Platform.isAndroid) {
          await _channel.invokeMethod<void>('stopAudioFile');
        }
      } catch (_) {}
    }
    if (_tts != null) {
      try {
        await _tts!.stop();
      } catch (_) {}
    }
  }
}

class NoopTtsService implements TtsService {
  final List<({String text, String lang, double rate})> spoken = [];

  @override
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 1.0}) async {
    spoken.add((text: text, lang: lang, rate: rate));
    return true;
  }

  @override
  Future<void> stop() async {}
}
