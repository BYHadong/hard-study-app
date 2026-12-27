import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/api_models.dart';
import 'android_gate_bridge.dart';
import 'api_client.dart';
import 'offline_store.dart';
import 'stt_service.dart';
import 'text_normalizer.dart';
import 'tts_service.dart';

class AppController extends ChangeNotifier {
  final OfflineStore store;
  final ApiClient api;
  final TtsService tts;
  final SttService stt;
  final AndroidGateBridge gateBridge;

  bool _initializing = true;
  bool get initializing => _initializing;

  bool _online = false;
  bool get online => _online;

  bool _offlineModeActive = false;
  bool get offlineModeActive => _offlineModeActive;

  HealthStatus? _health;
  HealthStatus? get health => _health;

  String _selectedSubject = '';
  String get selectedSubject => _selectedSubject;

  DateTime? _silentUntil;
  bool get silentMode => _silentUntil != null && _silentUntil!.isAfter(DateTime.now());
  DateTime? get silentUntil => silentMode ? _silentUntil : null;

  // Quiz session state
  List<QuizQuestion> _sessionQueue = [];
  int _sessionIndex = 0;
  final List<int> _sessionSolvedIds = [];
  bool _loadingQuiz = false;
  bool get loadingQuiz => _loadingQuiz;
  QuizSubmitResult? _lastResult;
  QuizSubmitResult? get lastResult => _lastResult;
  bool _submitting = false;
  bool get submitting => _submitting;
  DateTime? _questionStartedAt;
  String? _activeGatePackage;
  String? get activeGatePackage => _activeGatePackage;
  String? _sessionError;
  String? get sessionError => _sessionError;

  QuizQuestion? get currentQuestion =>
      _sessionIndex < _sessionQueue.length ? _sessionQueue[_sessionIndex] : null;
  int get sessionTotal => _sessionQueue.length;
  int get sessionPosition => _sessionQueue.isEmpty ? 0 : min(_sessionIndex + 1, _sessionQueue.length);

  // Materials
  List<StudyMaterial> _materials = [];
  List<StudyMaterial> get materials => _materials;
  bool _loadingMaterials = false;
  bool get loadingMaterials => _loadingMaterials;
  bool _generatingBatch = false;
  bool get generatingBatch => _generatingBatch;
  BatchGenerateResult? _lastBatchResult;
  BatchGenerateResult? get lastBatchResult => _lastBatchResult;

  // Wrong notes
  List<WrongNoteItem> _wrongNotes = [];
  List<WrongNoteItem> get wrongNotes => _wrongNotes;
  bool _loadingWrongNotes = false;
  bool get loadingWrongNotes => _loadingWrongNotes;

  // Stats
  StatsSummary? _stats;
  StatsSummary? get stats => _stats;
  bool _loadingStats = false;
  bool get loadingStats => _loadingStats;

  // Settings & Sync
  AppSettingsModel _settings = const AppSettingsModel();
  AppSettingsModel get settings => _settings;
  int _packCount = 0;
  int get packCount => _packCount;
  int _packBytes = 0;
  int get packBytes => _packBytes;
  String? _packUpdatedAt;
  String? get packUpdatedAt => _packUpdatedAt;
  int _pendingSyncCount = 0;
  int get pendingSyncCount => _pendingSyncCount;
  bool _syncing = false;
  bool get syncing => _syncing;

  // Android Gate
  AndroidGateStatus _gateStatus = AndroidGateStatus.unsupported();
  AndroidGateStatus get gateStatus => _gateStatus;

  AppController({
    required this.store,
    required this.api,
    required this.tts,
    required this.stt,
    required this.gateBridge,
  });

  static String defaultBackendUrl() {
    if (kIsWeb) return 'http://127.0.0.1:8765';
    try {
      if (Platform.isAndroid) return 'http://192.168.0.10:8765';
    } catch (_) {}
    return 'http://127.0.0.1:8765';
  }

  Future<void> init() async {
    _initializing = true;
    notifyListeners();

    final savedUrl = store.getBackendUrl();
    if (savedUrl != null && savedUrl.isNotEmpty) {
      api.baseUrl = savedUrl;
    }
    _silentUntil = store.getSilentUntil();
    await _ensureBundledSeedPackLoaded();
    _refreshLocalPackMeta();

    _gateStatus = await gateBridge.getStatus();
    if (_gateStatus.pendingGatePackage != null) {
      _activeGatePackage = _gateStatus.pendingGatePackage;
    }

    await checkHealth();
    if (_online) {
      await Future.wait([
        loadStats(),
        loadSettings(),
        loadMaterials(),
        loadWrongNotes(),
      ]);
      if (_pendingSyncCount > 0) {
        await uploadPendingSync();
      }
    }

    if (_activeGatePackage != null) {
      await startQuizSession(count: 1);
    } else if (_sessionQueue.isEmpty) {
      await startQuizSession(count: 10);
    }

    _initializing = false;
    notifyListeners();
  }

  Future<void> _ensureBundledSeedPackLoaded() async {
    if (store.loadQuizPack().isNotEmpty) return;
    try {
      final raw = await rootBundle.loadString('assets/seed_pack.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = decoded['questions'] as List? ?? const [];
      final questions = list
          .map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>))
          .toList();
      if (questions.isNotEmpty) {
        await store.saveQuizPack(questions);
      }
    } catch (_) {
      // Gracefully ignore when asset bundle is unavailable in minimal test harnesses.
    }
  }

  void _refreshLocalPackMeta() {
    final pack = store.loadQuizPack();
    _packCount = pack.length;
    _packBytes = store.getQuizPackBytes();
    _packUpdatedAt = store.getQuizPackUpdatedAt();
    _pendingSyncCount = store.loadQueuedAttempts().length + store.loadQueuedSkips().length;
  }

  Future<void> checkHealth() async {
    try {
      _health = await api.getHealth();
      _online = _health?.status == 'ok';
    } catch (_) {
      _online = false;
    }
    notifyListeners();
  }

  void setSelectedSubject(String code) {
    if (_selectedSubject == code) return;
    _selectedSubject = code;
    notifyListeners();
  }

  Future<void> selectSubjectAndLoad(String code, {int count = 10}) async {
    _selectedSubject = code;
    notifyListeners();
    await startQuizSession(count: count, subjectOverride: code);
  }

  Future<void> toggleSilentMode(bool enable) async {
    if (enable) {
      _silentUntil = DateTime.now().add(const Duration(hours: 1));
    } else {
      _silentUntil = null;
    }
    await store.setSilentUntil(_silentUntil);
    notifyListeners();

    // If user toggled silent mode while on a listening/speaking question, swap immediately.
    final cur = currentQuestion;
    if (enable && cur != null && (cur.questionType == 'listening' || cur.questionType == 'speaking')) {
      await startQuizSession(count: max(1, _sessionQueue.length - _sessionIndex));
    }
  }

  Future<void> startQuizSession({int count = 3, String? subjectOverride}) async {
    _loadingQuiz = true;
    _lastResult = null;
    _sessionError = null;
    _sessionSolvedIds.clear();
    _sessionIndex = 0;
    _offlineModeActive = false;
    notifyListeners();

    final subject = subjectOverride ?? _selectedSubject;
    try {
      final list = await api.getNextQuiz(
        count: count,
        subjectCode: subject.isEmpty ? null : subject,
        silentMode: silentMode,
      );
      if (list.isEmpty) {
        _sessionQueue = [];
        _sessionError = '조건에 맞는 문제가 없습니다. 교재 탭에서 문제를 생성해 보세요.';
      } else {
        _sessionQueue = list;
        _online = true;
        _questionStartedAt = DateTime.now();
        _prefetchQueueTts();
      }
    } catch (_) {
      _online = false;
      final offlineList = _pickOfflineQuestions(count: count, subjectCode: subject);
      if (offlineList.isNotEmpty) {
        _sessionQueue = offlineList;
        _offlineModeActive = true;
        _questionStartedAt = DateTime.now();
      } else {
        _sessionQueue = [];
        _sessionError = '백엔드 연결이 오프라인이고 저장된 문제 팩이 없습니다. 설정 탭에서 문제 팩을 동기화하세요.';
      }
    } finally {
      _loadingQuiz = false;
      notifyListeners();
    }
  }

  void launchReviewFromWrongNote(WrongNoteItem item) {
    _sessionQueue = [item.toReplayQuestion()];
    _sessionIndex = 0;
    _lastResult = null;
    _sessionError = null;
    _sessionSolvedIds.clear();
    _questionStartedAt = DateTime.now();
    _offlineModeActive = !_online;
    notifyListeners();
    _prefetchQueueTts();
  }

  void launchWrongNotesBattle(List<WrongNoteItem> items, {WrongNoteItem? startWith}) {
    if (items.isEmpty) return;
    final ordered = <WrongNoteItem>[
      ?startWith,
      ...items.where((e) => startWith == null || e.questionId != startWith.questionId),
    ].take(10).toList();
    _sessionQueue = ordered.map((e) => e.toReplayQuestion()).toList();
    _sessionIndex = 0;
    _lastResult = null;
    _sessionError = null;
    _sessionSolvedIds.clear();
    _questionStartedAt = DateTime.now();
    _offlineModeActive = !_online;
    notifyListeners();
    _prefetchQueueTts();
  }

  List<QuizQuestion> _pickOfflineQuestions({required int count, required String subjectCode}) {
    final pack = store.loadQuizPack();
    var candidates = pack.where((q) {
      if (subjectCode.isNotEmpty && q.subjectCode != subjectCode) return false;
      if (silentMode && (q.questionType == 'listening' || q.questionType == 'speaking')) {
        return false;
      }
      return true;
    }).toList();
    if (candidates.isEmpty) {
      candidates = pack.where((q) {
        if (silentMode && (q.questionType == 'listening' || q.questionType == 'speaking')) {
          return false;
        }
        return true;
      }).toList();
    }
    candidates.shuffle(Random());
    return candidates.take(count).toList();
  }

  Future<QuizSubmitResult?> submitAnswer({
    String? userAnswer,
    String? selfGrade,
    String? spokenTranscript,
    bool dontKnow = false,
  }) async {
    final q = currentQuestion;
    if (q == null || _submitting) return null;

    _submitting = true;
    notifyListeners();

    final elapsedMs = _questionStartedAt != null
        ? DateTime.now().difference(_questionStartedAt!).inMilliseconds
        : 0;

    try {
      if (!_offlineModeActive) {
        final result = await api.submitQuiz(
          questionId: q.id,
          userAnswer: dontKnow ? null : userAnswer,
          selfGrade: dontKnow ? null : selfGrade,
          spokenTranscript: dontKnow ? null : spokenTranscript,
          elapsedMs: elapsedMs,
          dontKnow: dontKnow,
        );
        _lastResult = result;
        _sessionSolvedIds.add(q.id);
        _online = true;
        if (!result.isCorrect || result.isDontKnow) {
          loadWrongNotes();
          loadStats();
        }
        return result;
      }
    } catch (_) {
      _online = false;
      _offlineModeActive = true;
    } finally {
      _submitting = false;
      notifyListeners();
    }

    // Offline local grading fallback
    final expected = q.offlineAnswer ?? q.selfGradeSolution ?? '';
    final reminder = store.getLocalHistoryReminder(q.id);
    final nowIso = DateTime.now().toIso8601String();

    if (dontKnow) {
      await store.addQueuedAttempt(
        QueuedAttempt(
          questionId: q.id,
          elapsedMs: elapsedMs,
          isCorrect: false,
          isDontKnow: true,
          attemptedAt: nowIso,
        ),
      );
      _refreshLocalPackMeta();
      final offlineResult = QuizSubmitResult(
        questionId: q.id,
        isCorrect: false,
        isDontKnow: true,
        similarityScore: 0.0,
        correctAnswer: expected,
        explanation: q.offlineExplanation ?? 'PC 백엔드 연결 시 상세 해설과 오답 복습 스케줄이 동기화됩니다.',
        historyReminder: reminder,
        nextReviewAt: DateTime.now().add(const Duration(hours: 12)).toIso8601String(),
        gradedOffline: true,
        references: q.offlineReferences,
        consensusNote: q.offlineConsensusNote,
      );
      _lastResult = offlineResult;
      _sessionSolvedIds.add(q.id);
      _submitting = false;
      notifyListeners();
      return offlineResult;
    }

    final input = (spokenTranscript?.isNotEmpty == true ? spokenTranscript : userAnswer) ?? '';
    final graded = TextNormalizer.gradeOffline(
      questionType: q.questionType,
      answer: expected,
      userInput: input,
      furiganaPrompt: q.furiganaPrompt,
      selfGrade: selfGrade,
    );
    await store.addQueuedAttempt(
      QueuedAttempt(
        questionId: q.id,
        userAnswer: userAnswer,
        selfGrade: selfGrade,
        spokenTranscript: spokenTranscript,
        elapsedMs: elapsedMs,
        isCorrect: graded.isCorrect,
        attemptedAt: nowIso,
      ),
    );
    _refreshLocalPackMeta();

    final offlineResult = QuizSubmitResult(
      questionId: q.id,
      isCorrect: graded.isCorrect,
      similarityScore: graded.score,
      correctAnswer: expected,
      explanation: q.offlineExplanation ?? 'PC 백엔드 연결 시 상세 해설과 오답 복습 스케줄이 동기화됩니다.',
      historyReminder: reminder,
      nextReviewAt: DateTime.now().add(Duration(days: graded.isCorrect ? 3 : 1)).toIso8601String(),
      gradedOffline: true,
      references: q.offlineReferences,
      consensusNote: q.offlineConsensusNote,
    );
    _lastResult = offlineResult;
    _sessionSolvedIds.add(q.id);
    _submitting = false;
    notifyListeners();
    return offlineResult;
  }

  void _prefetchQueueTts() {
    if (!_online || _sessionQueue.isEmpty) return;
    final ordered = <QuizQuestion>[
      ?currentQuestion,
      ..._sessionQueue.skip(_sessionIndex + 1),
    ];
    () async {
      for (final q in ordered) {
        if (q.subjectCode != 'English' && q.subjectCode != 'Japanese') continue;
        final text = (q.ttsText?.trim().isNotEmpty == true)
            ? q.ttsText!.trim()
            : ((q.questionType == 'listening' || q.questionType == 'speaking') ? q.prompt.trim() : '');
        if (text.isEmpty) continue;
        final lang = q.ttsLang ?? (q.subjectCode == 'English' ? 'en-US' : 'ja-JP');
        await tts.prefetch(text, lang: lang, rate: 1.0);
        if (q.subjectCode == 'English' && q == currentQuestion) {
          await tts.prefetch(text, lang: lang, rate: 0.8);
          await tts.prefetch(text, lang: lang, rate: 1.2);
        }
      }
    }();
  }

  Future<bool> advanceToNextQuestion() async {
    await tts.stop();
    if (_sessionIndex + 1 < _sessionQueue.length) {
      _sessionIndex++;
      _lastResult = null;
      _questionStartedAt = DateTime.now();
      notifyListeners();
      _prefetchQueueTts();
      return true;
    }

    // Session finished! If launched from Android Gate mode, grant unlock.
    final pkg = _activeGatePackage;
    if (pkg != null) {
      if (_online) {
        try {
          await api.unlockGate(
            target: pkg,
            targetType: 'app',
            solvedQuestionIds: List<int>.from(_sessionSolvedIds),
            durationMinutes: _settings.unlockMinutes,
          );
        } catch (_) {}
      }
      await gateBridge.clearGateCooldown(pkg, minutes: _settings.unlockMinutes);
      _activeGatePackage = null;
    }

    _sessionQueue = [];
    _sessionIndex = 0;
    _lastResult = null;
    _questionStartedAt = null;
    notifyListeners();

    if (_online) {
      await loadStats();
      await loadWrongNotes();
    }
    return false;
  }

  Future<SkipResult> skipCurrentGate({String reason = 'user_skip'}) async {
    final target = _activeGatePackage ?? 'study_session';
    final targetType = _activeGatePackage != null ? 'app' : 'app';
    try {
      final res = await api.skipGate(target: target, targetType: targetType, reason: reason);
      if (_activeGatePackage != null) {
        await gateBridge.clearGateCooldown(_activeGatePackage!, minutes: 15);
        _activeGatePackage = null;
      }
      _sessionQueue = [];
      _lastResult = null;
      notifyListeners();
      await loadStats();
      return res;
    } catch (_) {
      final nowIso = DateTime.now().toIso8601String();
      await store.addQueuedSkip(
        QueuedSkip(
          target: target,
          targetType: targetType,
          reason: reason,
          skippedAt: nowIso,
        ),
      );
      _refreshLocalPackMeta();
      if (_activeGatePackage != null) {
        await gateBridge.clearGateCooldown(_activeGatePackage!, minutes: 15);
        _activeGatePackage = null;
      }
      _sessionQueue = [];
      _lastResult = null;
      notifyListeners();
      return SkipResult(
        target: target,
        unlocked: true,
        unlockedUntil: DateTime.now().add(const Duration(minutes: 15)).toIso8601String(),
        remainingSeconds: 900,
        todaySkipCount: store.loadQueuedSkips().length,
        weekSkipCount: store.loadQueuedSkips().length,
        roastMessage: '오프라인이라고 도망가면 모를 줄 알았지? PC 켜지자마자 전부 서버로 올라갑니다!',
      );
    }
  }

  // Materials & Ollama
  Future<void> loadMaterials() async {
    _loadingMaterials = true;
    notifyListeners();
    try {
      _materials = await api.getMaterials();
      _online = true;
    } catch (_) {
      _online = false;
    } finally {
      _loadingMaterials = false;
      notifyListeners();
    }
  }

  Future<bool> addMaterial({
    required String subjectCode,
    required String title,
    required String content,
    String sourceType = 'note',
  }) async {
    try {
      final created = await api.createMaterial(
        subjectCode: subjectCode,
        title: title,
        sourceType: sourceType,
        content: content,
      );
      _materials = [created, ..._materials];
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<BatchGenerateResult> generateBatch({
    required String subjectCode,
    int? materialId,
    required int count,
    required String theme,
  }) async {
    _generatingBatch = true;
    notifyListeners();
    try {
      final res = await api.generateBatch(
        subjectCode: subjectCode,
        materialId: materialId,
        count: count,
        theme: theme,
      );
      final parsed = BatchGenerateResult.fromJson(res);
      _lastBatchResult = parsed;
      await checkHealth();
      return parsed;
    } catch (e) {
      final err = BatchGenerateResult(
        ok: false,
        model: _settings.ollamaModel,
        errorMessage: '생성 실패: Ollama(${_settings.ollamaModel})가 실행 중인지 확인하세요. ($e)',
      );
      _lastBatchResult = err;
      return err;
    } finally {
      _generatingBatch = false;
      notifyListeners();
    }
  }

  // Wrong notes
  Future<void> loadWrongNotes({String? subjectCode}) async {
    _loadingWrongNotes = true;
    notifyListeners();
    try {
      _wrongNotes = await api.getWrongNotes(subjectCode: subjectCode);
      _online = true;
    } catch (_) {
      _online = false;
    } finally {
      _loadingWrongNotes = false;
      notifyListeners();
    }
  }

  // Stats
  Future<void> loadStats() async {
    _loadingStats = true;
    notifyListeners();
    try {
      _stats = await api.getStatsSummary();
      _online = true;
    } catch (_) {
      _online = false;
    } finally {
      _loadingStats = false;
      notifyListeners();
    }
  }

  // Settings & Sync
  Future<void> loadSettings() async {
    try {
      _settings = await api.getSettings();
      if (_settings.homeWifiSsid.isNotEmpty) {
        await store.setHomeWifiSsid(_settings.homeWifiSsid);
      }
      _online = true;
    } catch (_) {
      final cachedSsid = store.getHomeWifiSsid();
      if (cachedSsid.isNotEmpty) {
        _settings = AppSettingsModel(homeWifiSsid: cachedSsid);
      }
    }
    notifyListeners();
  }

  Future<bool> saveBackendUrl(String url) async {
    final cleaned = url.trim();
    if (cleaned.isEmpty) return false;
    api.baseUrl = cleaned;
    await store.setBackendUrl(cleaned);
    await checkHealth();
    if (_online) {
      await Future.wait([loadStats(), loadSettings(), loadMaterials(), loadWrongNotes()]);
    }
    return _online;
  }

  Future<bool> saveSettings(AppSettingsModel updated) async {
    await store.setHomeWifiSsid(updated.homeWifiSsid);
    _settings = updated;
    notifyListeners();
    try {
      _settings = await api.updateSettings(updated);
      _online = true;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String> downloadOfflinePack({int limit = 150}) async {
    _syncing = true;
    notifyListeners();
    try {
      final pack = await api.downloadSyncPack(limit: limit);
      await store.saveQuizPack(pack);
      _refreshLocalPackMeta();
      final kb = (_packBytes / 1024).toStringAsFixed(1);
      return '오프라인 문제 팩 ${pack.length}개 저장 완료 ($kb KB)';
    } catch (e) {
      return '동기화 실패: PC 백엔드(${api.baseUrl})와 연결할 수 없습니다.';
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<String> uploadPendingSync() async {
    final attempts = store.loadQueuedAttempts();
    final skips = store.loadQueuedSkips();
    if (attempts.isEmpty && skips.isEmpty) {
      return '업로드할 오프라인 기록이 없습니다.';
    }
    _syncing = true;
    notifyListeners();
    try {
      await api.uploadSyncQueue(attempts: attempts, skips: skips);
      await store.clearQueuedAttempts();
      await store.clearQueuedSkips();
      _refreshLocalPackMeta();
      await loadStats();
      return '오프라인 기록 업로드 완료 (풀이 ${attempts.length}건, 스킵 ${skips.length}건)';
    } catch (e) {
      return '업로드 실패: 백엔드 연결을 확인하세요.';
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<void> refreshAndroidGateStatus() async {
    _gateStatus = await gateBridge.getStatus();
    notifyListeners();
  }

  Future<bool> toggleAndroidWatcher(bool enable) async {
    if (!enable) {
      final ok = await gateBridge.stopWatcher();
      await refreshAndroidGateStatus();
      return ok;
    }
    final ok = await gateBridge.startWatcher(
      homeWifiSsid: _settings.homeWifiSsid,
      blockedPackages: _settings.blockedAndroidPackages,
    );
    await refreshAndroidGateStatus();
    return ok;
  }
}
