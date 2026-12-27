import 'package:flutter_tts/flutter_tts.dart';

abstract class TtsService {
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 0.48});
  Future<void> stop();
}

class PlatformTtsService implements TtsService {
  FlutterTts? _tts;
  bool _unavailable = false;

  @override
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 0.48}) async {
    if (_unavailable || text.trim().isEmpty) return false;
    try {
      _tts ??= FlutterTts();
      await _tts!.setLanguage(lang);
      await _tts!.setSpeechRate(rate.clamp(0.25, 0.9));
      await _tts!.speak(text);
      return true;
    } catch (_) {
      _unavailable = true;
      return false;
    }
  }

  @override
  Future<void> stop() async {
    if (_tts == null) return;
    try {
      await _tts!.stop();
    } catch (_) {
      // Safe fallback when TTS plugin is absent.
    }
  }
}

class NoopTtsService implements TtsService {
  final List<({String text, String lang, double rate})> spoken = [];

  @override
  Future<bool> speak(String text, {String lang = 'ja-JP', double rate = 0.48}) async {
    spoken.add((text: text, lang: lang, rate: rate));
    return true;
  }

  @override
  Future<void> stop() async {}
}
