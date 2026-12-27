import 'package:speech_to_text/speech_to_text.dart';

abstract class SttService {
  Future<bool> ensureInitialized();
  Future<bool> startListening({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
  });
  Future<void> stopListening();
  bool get isListening;
}

class PlatformSttService implements SttService {
  SpeechToText? _speech;
  bool _initialized = false;
  bool _available = false;

  @override
  bool get isListening => _speech?.isListening ?? false;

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
    final ok = await ensureInitialized();
    if (!ok || _speech == null) return false;
    try {
      await _speech!.listen(
        listenOptions: SpeechListenOptions(
          partialResults: true,
          localeId: localeId,
        ),
        onResult: (res) {
          onResult(res.recognizedWords, res.finalResult);
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    if (_speech == null) return;
    try {
      await _speech!.stop();
    } catch (_) {
      // Safe fallback.
    }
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
  Future<void> stopListening() async {}
}
