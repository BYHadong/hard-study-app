import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/api_models.dart';

class OfflineStore {
  static const String _keyBackendUrl = 'backend_url';
  static const String _keyHomeWifiSsid = 'home_wifi_ssid';
  static const String _keySilentUntil = 'silent_mode_until_ms';
  static const String _keyPackJson = 'offline_quiz_pack_json';
  static const String _keyPackUpdatedAt = 'offline_quiz_pack_updated_at';
  static const String _keyQueuedAttempts = 'offline_queued_attempts';
  static const String _keyQueuedSkips = 'offline_queued_skips';
  static const String _keyHistoryMap = 'offline_question_history';
  static const String _keySelectedCategory = 'selected_quiz_category';
  static const String _keySelectedSubject = 'selected_quiz_subject';
  static const String _keySelectedLanguagePart = 'selected_quiz_language_part';

  final SharedPreferences _prefs;

  OfflineStore(this._prefs);

  static Future<OfflineStore> create() async {
    final prefs = await SharedPreferences.getInstance();
    return OfflineStore(prefs);
  }

  String? getBackendUrl() => _prefs.getString(_keyBackendUrl);
  Future<void> setBackendUrl(String url) => _prefs.setString(_keyBackendUrl, url);

  String getHomeWifiSsid() => _prefs.getString(_keyHomeWifiSsid) ?? '';
  Future<void> setHomeWifiSsid(String ssid) => _prefs.setString(_keyHomeWifiSsid, ssid);

  String getSelectedCategory() => _prefs.getString(_keySelectedCategory) ?? 'all';
  Future<void> setSelectedCategory(String category) => _prefs.setString(_keySelectedCategory, category);

  String getSelectedSubject() => _prefs.getString(_keySelectedSubject) ?? '';
  Future<void> setSelectedSubject(String subject) => _prefs.setString(_keySelectedSubject, subject);

  String getSelectedLanguagePart() => _prefs.getString(_keySelectedLanguagePart) ?? '';
  Future<void> setSelectedLanguagePart(String part) => _prefs.setString(_keySelectedLanguagePart, part);

  DateTime? getSilentUntil() {
    final ms = _prefs.getInt(_keySilentUntil);
    if (ms == null) return null;
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    if (dt.isBefore(DateTime.now())) return null;
    return dt;
  }

  Future<void> setSilentUntil(DateTime? dt) async {
    if (dt == null) {
      await _prefs.remove(_keySilentUntil);
    } else {
      await _prefs.setInt(_keySilentUntil, dt.millisecondsSinceEpoch);
    }
  }

  Future<void> saveQuizPack(List<QuizQuestion> questions) async {
    final payload = jsonEncode(questions.map((e) => e.toPackJson()).toList());
    await _prefs.setString(_keyPackJson, payload);
    await _prefs.setString(_keyPackUpdatedAt, DateTime.now().toIso8601String());
  }

  List<QuizQuestion> loadQuizPack() {
    final raw = _prefs.getString(_keyPackJson);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return const [];
    }
  }

  int getQuizPackBytes() {
    final raw = _prefs.getString(_keyPackJson);
    if (raw == null) return 0;
    return utf8.encode(raw).length;
  }

  String? getQuizPackUpdatedAt() => _prefs.getString(_keyPackUpdatedAt);

  List<QueuedAttempt> loadQueuedAttempts() {
    final raw = _prefs.getString(_keyQueuedAttempts);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => QueuedAttempt.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> addQueuedAttempt(QueuedAttempt attempt) async {
    final list = List<QueuedAttempt>.from(loadQueuedAttempts())..add(attempt);
    await _prefs.setString(_keyQueuedAttempts, jsonEncode(list.map((e) => e.toJson()).toList()));
    await _recordLocalHistory(
      attempt.questionId,
      attempt.isCorrect,
      attempt.attemptedAt,
      isDontKnow: attempt.isDontKnow,
    );
  }

  Future<void> clearQueuedAttempts() => _prefs.remove(_keyQueuedAttempts);

  List<QueuedSkip> loadQueuedSkips() {
    final raw = _prefs.getString(_keyQueuedSkips);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => QueuedSkip.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> addQueuedSkip(QueuedSkip skip) async {
    final list = List<QueuedSkip>.from(loadQueuedSkips())..add(skip);
    await _prefs.setString(_keyQueuedSkips, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<void> clearQueuedSkips() => _prefs.remove(_keyQueuedSkips);

  HistoryReminder getLocalHistoryReminder(int questionId) {
    final map = _loadHistoryMap();
    final entry = map[questionId.toString()];
    if (entry == null) {
      return const HistoryReminder(
        previousAttempts: 0,
        previousWrongCount: 0,
        message: '처음 풀어본 문제입니다. (오프라인 채점)',
      );
    }
    final attempts = (entry['attempts'] as num?)?.toInt() ?? 0;
    final wrongs = (entry['wrongs'] as num?)?.toInt() ?? 0;
    final dontKnows = (entry['dont_knows'] as num?)?.toInt() ?? 0;
    final lastAt = entry['last_at'] as String?;
    int? days;
    if (lastAt != null) {
      final parsed = DateTime.tryParse(lastAt);
      if (parsed != null) {
        days = DateTime.now().difference(parsed).inDays;
      }
    }
    final whenStr = days != null && days > 0 ? '$days일 전' : '최근';
    final String msg;
    if (wrongs > 0 && dontKnows > 0) {
      msg = '$whenStr에도 봤고, 이전 $wrongs번 오답 · $dontKnows번 모르겠음으로 넘겼던 문제입니다!';
    } else if (dontKnows > 0) {
      msg = '$whenStr에 모르겠음($dontKnows회)으로 복습장에 등록했던 문제입니다!';
    } else if (wrongs > 0) {
      msg = '$whenStr에도 풀었고, 오프라인 기록 기준 이전 $wrongs번 틀렸습니다!';
    } else {
      msg = '이전에 $attempts번 풀었던 문제입니다. (오프라인 채점)';
    }
    return HistoryReminder(
      previousAttempts: attempts,
      previousWrongCount: wrongs,
      previousDontKnowCount: dontKnows,
      lastAttemptedAt: lastAt,
      daysSinceLast: days,
      message: msg,
    );
  }

  Map<String, dynamic> _loadHistoryMap() {
    final raw = _prefs.getString(_keyHistoryMap);
    if (raw == null || raw.isEmpty) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> _recordLocalHistory(
    int questionId,
    bool isCorrect,
    String atIso, {
    bool isDontKnow = false,
  }) async {
    final map = _loadHistoryMap();
    final key = questionId.toString();
    final prev = (map[key] as Map<String, dynamic>?) ?? {};
    final attempts = ((prev['attempts'] as num?)?.toInt() ?? 0) + 1;
    final wrongs = ((prev['wrongs'] as num?)?.toInt() ?? 0) + (!isCorrect && !isDontKnow ? 1 : 0);
    final dontKnows = ((prev['dont_knows'] as num?)?.toInt() ?? 0) + (isDontKnow ? 1 : 0);
    map[key] = {'attempts': attempts, 'wrongs': wrongs, 'dont_knows': dontKnows, 'last_at': atIso};
    await _prefs.setString(_keyHistoryMap, jsonEncode(map));
  }
}
