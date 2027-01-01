import 'dart:convert';
import 'dart:io' show SocketException;
import 'package:http/http.dart' as http;
import '../models/api_models.dart';
import '../models/presets.dart';

class ApiClient {
  final http.Client _client;
  String baseUrl;

  ApiClient({
    required this.baseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  String get _cleanBase {
    final trimmed = baseUrl.trim();
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_cleanBase$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Map<String, String> get _jsonHeaders => const {
        'Content-Type': 'application/json; charset=utf-8',
        'Accept': 'application/json',
      };

  dynamic _decodeBody(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, text.isEmpty ? 'HTTP ${res.statusCode}' : text);
    }
    return jsonDecode(text);
  }

  Future<HealthStatus> getHealth() async {
    final res = await _client.get(_uri('/api/health')).timeout(const Duration(seconds: 4));
    return HealthStatus.fromJson(_decodeBody(res) as Map<String, dynamic>);
  }

  Future<OllamaStatus> getOllamaStatus() async {
    final res = await _client.get(_uri('/api/ollama/status')).timeout(const Duration(seconds: 4));
    return OllamaStatus.fromJson(_decodeBody(res) as Map<String, dynamic>);
  }

  Future<void> recordGameEvent({required String exe, required String action}) async {
    try {
      await _client
          .post(
            _uri('/api/game/event'),
            headers: _jsonHeaders,
            body: jsonEncode({'exe_name': exe, 'exe': exe, 'action': action}),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<List<QuizQuestion>> getNextQuiz({
    int count = 1,
    String? category,
    String? subjectCode,
    String? languagePart,
    bool silentMode = false,
    int? maxDifficulty,
  }) async {
    final q = <String, String>{
      'count': count.toString(),
      'silent_mode': silentMode ? 'true' : 'false',
    };
    if (category != null && category.isNotEmpty && category != 'all') {
      q['category'] = category;
    }
    if (subjectCode != null && subjectCode.isNotEmpty) {
      q['subject'] = subjectCode;
    }
    if (languagePart != null && languagePart.isNotEmpty) {
      q['part'] = languagePart;
    }
    if (maxDifficulty != null) {
      q['max_difficulty'] = maxDifficulty.toString();
    }
    final res = await _client.get(_uri('/api/quiz/next', q)).timeout(const Duration(seconds: 6));
    final data = _decodeBody(res) as Map<String, dynamic>;
    final rawList = data['questions'] as List? ?? const [];
    return rawList.map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<QuizSubmitResult> submitQuiz({
    required int questionId,
    String? userAnswer,
    String? selfGrade,
    String? spokenTranscript,
    int elapsedMs = 0,
    bool dontKnow = false,
  }) async {
    final body = jsonEncode({
      'question_id': questionId,
      'user_answer': userAnswer,
      'self_grade': selfGrade,
      'spoken_transcript': spokenTranscript,
      'elapsed_ms': elapsedMs,
      'dont_know': dontKnow,
    });
    final res = await _client
        .post(_uri('/api/quiz/submit'), headers: _jsonHeaders, body: body)
        .timeout(const Duration(seconds: 6));
    return QuizSubmitResult.fromJson(_decodeBody(res) as Map<String, dynamic>);
  }

  Future<SkipResult> skipGate({
    required String target,
    required String targetType,
    String reason = 'user_skip',
  }) async {
    final body = jsonEncode({
      'target': target,
      'target_type': targetType,
      'reason': reason,
    });
    final res = await _client
        .post(_uri('/api/gate/skip'), headers: _jsonHeaders, body: body)
        .timeout(const Duration(seconds: 5));
    return SkipResult.fromJson(_decodeBody(res) as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> unlockGate({
    required String target,
    required String targetType,
    required List<int> solvedQuestionIds,
    int durationMinutes = 15,
  }) async {
    final body = jsonEncode({
      'target': target,
      'target_type': targetType,
      'solved_question_ids': solvedQuestionIds,
      'duration_minutes': durationMinutes,
    });
    final res = await _client
        .post(_uri('/api/gate/unlock'), headers: _jsonHeaders, body: body)
        .timeout(const Duration(seconds: 5));
    return _decodeBody(res) as Map<String, dynamic>;
  }

  Future<List<StudyMaterial>> getMaterials() async {
    final res = await _client.get(_uri('/api/materials')).timeout(const Duration(seconds: 6));
    final data = _decodeBody(res);
    final list = data is List ? data : (data is Map ? (data['items'] ?? data['materials'] ?? []) : []);
    return (list as List).map((e) => StudyMaterial.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<StudyMaterial> createMaterial({
    required String subjectCode,
    required String title,
    String sourceType = 'note',
    required String content,
  }) async {
    final body = jsonEncode({
      'subject_code': subjectCode,
      'title': title,
      'source_type': sourceType,
      'content': content,
    });
    final res = await _client
        .post(_uri('/api/materials'), headers: _jsonHeaders, body: body)
        .timeout(const Duration(seconds: 6));
    return StudyMaterial.fromJson(_decodeBody(res) as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> generateBatch({
    required String subjectCode,
    int? materialId,
    required int count,
    required String theme,
    String? languagePart,
  }) async {
    final body = jsonEncode({
      'subject_code': subjectCode,
      'material_id': materialId,
      'count': count,
      'theme': theme,
      if (languagePart != null && languagePart.isNotEmpty) 'language_part': languagePart,
    });
    final res = await _client
        .post(_uri('/api/generate/batch'), headers: _jsonHeaders, body: body)
        .timeout(const Duration(seconds: 180));
    return _decodeBody(res) as Map<String, dynamic>;
  }

  Future<List<WrongNoteItem>> getWrongNotes({String? subjectCode}) async {
    final q = (subjectCode != null && subjectCode.isNotEmpty) ? {'subject': subjectCode} : null;
    final res = await _client.get(_uri('/api/wrong-notes', q)).timeout(const Duration(seconds: 6));
    final data = _decodeBody(res) as Map<String, dynamic>;
    final raw = data['items'] as List? ?? const [];
    return raw.map((e) => WrongNoteItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<StatsSummary> getStatsSummary() async {
    final res = await _client.get(_uri('/api/stats/summary')).timeout(const Duration(seconds: 5));
    return StatsSummary.fromJson(_decodeBody(res) as Map<String, dynamic>);
  }

  Future<AppSettingsModel> getSettings() async {
    final res = await _client.get(_uri('/api/settings')).timeout(const Duration(seconds: 5));
    return AppSettingsModel.fromJson(_decodeBody(res) as Map<String, dynamic>);
  }

  Future<AppSettingsModel> updateSettings(AppSettingsModel settings) async {
    final res = await _client
        .put(_uri('/api/settings'), headers: _jsonHeaders, body: jsonEncode(settings.toJson()))
        .timeout(const Duration(seconds: 5));
    final data = _decodeBody(res);
    if (data is Map<String, dynamic>) {
      if (data.containsKey('settings') && data['settings'] is Map<String, dynamic>) {
        return AppSettingsModel.fromJson(data['settings'] as Map<String, dynamic>);
      }
      return AppSettingsModel.fromJson(data);
    }
    return settings;
  }

  Future<List<QuizQuestion>> downloadSyncPack({int limit = 150}) async {
    final res = await _client
        .get(_uri('/api/sync/pack', {'limit': limit.toString()}))
        .timeout(const Duration(seconds: 15));
    final data = _decodeBody(res) as Map<String, dynamic>;
    final raw = data['questions'] as List? ?? const [];
    return raw.map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Map<String, dynamic>> uploadSyncQueue({
    required List<QueuedAttempt> attempts,
    required List<QueuedSkip> skips,
  }) async {
    final body = jsonEncode({
      'attempts': attempts.map((e) => e.toJson()).toList(),
      'skips': skips.map((e) => e.toJson()).toList(),
    });
    final res = await _client
        .post(_uri('/api/sync/upload'), headers: _jsonHeaders, body: body)
        .timeout(const Duration(seconds: 10));
    return _decodeBody(res) as Map<String, dynamic>;
  }

  String ttsEndpointUrl(String text, String lang, {double rate = 1.0, String format = 'wav'}) {
    return _uri('/api/tts', {
      'text': text,
      'lang': lang,
      'rate': rate.toStringAsFixed(2),
      'format': format,
    }).toString();
  }

  Future<({List<int>? bytes, bool networkError})> fetchTtsAudioDetailed({
    required String text,
    required String lang,
    double rate = 1.0,
    String format = 'wav',
  }) async {
    try {
      final uri = _uri('/api/tts', {
        'text': text,
        'lang': lang,
        'rate': rate.toStringAsFixed(2),
        'format': format,
      });
      final res = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        return (bytes: res.bodyBytes, networkError: false);
      }
      if (res.statusCode == 503) {
        return (bytes: null, networkError: true);
      }
      return (bytes: null, networkError: false);
    } on SocketException {
      return (bytes: null, networkError: true);
    } on http.ClientException {
      return (bytes: null, networkError: true);
    } catch (_) {
      // Timeout while server is reachable or other non-connection error
      return (bytes: null, networkError: false);
    }
  }

  Future<List<int>?> fetchTtsAudioBytes({
    required String text,
    required String lang,
    double rate = 1.0,
    String format = 'wav',
  }) async {
    final res = await fetchTtsAudioDetailed(
      text: text,
      lang: lang,
      rate: rate,
      format: format,
    );
    return res.bytes;
  }

  Future<bool> startSttRecording({
    required String lang,
    int maxSeconds = 15,
    double silenceTimeoutSec = 2.0,
  }) async {
    try {
      final res = await _client
          .post(
            _uri('/api/stt/record/start'),
            headers: _jsonHeaders,
            body: jsonEncode({
              'lang': lang,
              'max_seconds': maxSeconds,
              'silence_timeout_sec': silenceTimeoutSec,
            }),
          )
          .timeout(const Duration(seconds: 4));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> pollSttRecording() async {
    try {
      final res = await _client
          .get(_uri('/api/stt/record/poll'))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return _decodeBody(res) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> stopSttRecording() async {
    try {
      final res = await _client
          .post(_uri('/api/stt/record/stop'), headers: _jsonHeaders)
          .timeout(const Duration(seconds: 25));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return _decodeBody(res) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> transcribeSttAudio({
    required String audioBase64,
    required String filename,
    required String lang,
  }) async {
    try {
      final res = await _client
          .post(
            _uri('/api/stt/transcribe'),
            headers: _jsonHeaders,
            body: jsonEncode({
              'audio_base64': audioBase64,
              'filename': filename,
              'lang': lang,
            }),
          )
          .timeout(const Duration(seconds: 25));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return _decodeBody(res) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}
