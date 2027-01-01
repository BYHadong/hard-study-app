import 'presets.dart';

class HealthStatus {
  final String status;
  final bool ollamaInstalled;
  final bool ollamaAvailable;
  final String ollamaModel;
  final List<String> installedModels;
  final bool ollamaModelPulled;
  final int questionCount;

  const HealthStatus({
    required this.status,
    this.ollamaInstalled = false,
    required this.ollamaAvailable,
    required this.ollamaModel,
    this.installedModels = const [],
    this.ollamaModelPulled = false,
    required this.questionCount,
  });

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    final ollama = OllamaStatus.fromJson(json);
    return HealthStatus(
      status: json['status'] as String? ?? 'unknown',
      ollamaInstalled: ollama.ollamaInstalled,
      ollamaAvailable: ollama.ollamaAvailable,
      ollamaModel: ollama.ollamaModel,
      installedModels: ollama.installedModels,
      ollamaModelPulled: ollama.ollamaModelPulled,
      questionCount: (json['question_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class SourceReference {
  final String provider;
  final String title;
  final String url;
  final String snippet;

  const SourceReference({
    required this.provider,
    required this.title,
    required this.url,
    required this.snippet,
  });

  factory SourceReference.fromJson(Map<String, dynamic> json) => SourceReference(
        provider: json['provider'] as String? ?? 'Source',
        title: json['title'] as String? ?? '',
        url: json['url'] as String? ?? '',
        snippet: json['snippet'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'provider': provider,
        'title': title,
        'url': url,
        'snippet': snippet,
      };
}

class BatchRejectedItem {
  final String topic;
  final String reason;

  const BatchRejectedItem({
    required this.topic,
    required this.reason,
  });

  factory BatchRejectedItem.fromJson(Map<String, dynamic> json) => BatchRejectedItem(
        topic: json['topic'] as String? ?? '',
        reason: json['reason'] as String? ?? '',
      );
}

class BatchGenerateResult {
  final bool ok;
  final String model;
  final int candidatesChecked;
  final int inserted;
  final int rejectedCount;
  final List<BatchRejectedItem> rejectedItems;
  final String? errorMessage;

  const BatchGenerateResult({
    required this.ok,
    this.model = '',
    this.candidatesChecked = 0,
    this.inserted = 0,
    this.rejectedCount = 0,
    this.rejectedItems = const [],
    this.errorMessage,
  });

  factory BatchGenerateResult.fromJson(Map<String, dynamic> json) {
    final rawRejected = json['rejected_items'];
    return BatchGenerateResult(
      ok: json['ok'] as bool? ?? true,
      model: json['model'] as String? ?? '',
      candidatesChecked: (json['candidates_checked'] as num?)?.toInt() ?? 0,
      inserted: (json['inserted'] as num?)?.toInt() ??
          (json['generated_count'] as num?)?.toInt() ??
          (json['count'] as num?)?.toInt() ??
          0,
      rejectedCount: (json['rejected_count'] as num?)?.toInt() ?? 0,
      rejectedItems: rawRejected is List
          ? rawRejected
              .whereType<Map<String, dynamic>>()
              .map(BatchRejectedItem.fromJson)
              .toList()
          : const [],
    );
  }
}

class QuizQuestion {
  final int id;
  final String subjectCode;
  final String subjectName;
  final String questionType;
  final String prompt;
  final String? furiganaPrompt;
  final String? ttsText;
  final String? ttsLang;
  final List<String>? choices;
  final List<String>? wordBlocks;
  final int difficulty;
  final List<String> tags;
  final bool isSelfGraded;
  final String? selfGradeSolution;
  final String? hint;
  final String? languagePart;
  final Map<String, String>? wordBlockReadings;
  final String verificationStatus;
  final int sourceCount;
  final int independentSourceCount;
  final List<String> sourceProviders;

  // Offline-only fields (only present inside /api/sync/pack payloads, never /api/quiz/next)
  final String? offlineAnswer;
  final String? offlineExplanation;
  final List<SourceReference> offlineReferences;
  final String? offlineConsensusNote;

  const QuizQuestion({
    required this.id,
    required this.subjectCode,
    required this.subjectName,
    required this.questionType,
    required this.prompt,
    this.furiganaPrompt,
    this.ttsText,
    this.ttsLang,
    this.choices,
    this.wordBlocks,
    this.difficulty = 1,
    this.tags = const [],
    this.isSelfGraded = false,
    this.selfGradeSolution,
    this.hint,
    this.languagePart,
    this.wordBlockReadings,
    this.verificationStatus = 'verified',
    this.sourceCount = 0,
    int? independentSourceCount,
    this.sourceProviders = const [],
    this.offlineAnswer,
    this.offlineExplanation,
    this.offlineReferences = const [],
    this.offlineConsensusNote,
  }) : independentSourceCount = independentSourceCount ?? sourceCount;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final rawChoices = json['choices'];
    final rawBlocks = json['word_blocks'];
    final rawTags = json['tags'];
    final rawReadings = json['word_block_readings'];
    final rawRefs = json['references'];
    final refs = rawRefs is List
        ? rawRefs.whereType<Map<String, dynamic>>().map(SourceReference.fromJson).toList()
        : const <SourceReference>[];
    final rawProviders = json['source_providers'];
    final providers = rawProviders is List
        ? rawProviders.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : refs.map((r) => r.provider).toList();
    final sourceCount = (json['source_count'] as num?)?.toInt() ??
        (providers.isNotEmpty ? providers.length : refs.length);
    final independentSourceCount =
        (json['independent_source_count'] as num?)?.toInt() ?? sourceCount;

    Map<String, String>? readings;
    if (rawReadings is Map) {
      readings = {};
      rawReadings.forEach((k, v) {
        if (k != null && v != null) {
          final key = k.toString();
          final val = v.toString().trim();
          if (key.isNotEmpty && val.isNotEmpty) {
            readings![key] = val;
          }
        }
      });
      if (readings.isEmpty) readings = null;
    }
    return QuizQuestion(
      id: (json['id'] as num?)?.toInt() ?? (json['question_id'] as num?)?.toInt() ?? 0,
      subjectCode: json['subject_code'] as String? ?? 'Japanese',
      subjectName: json['subject_name'] as String? ?? json['subject_code'] as String? ?? '일본어',
      questionType: json['question_type'] as String? ?? 'mcq',
      prompt: json['prompt'] as String? ?? '',
      furiganaPrompt: json['furigana_prompt'] as String?,
      ttsText: json['tts_text'] as String?,
      ttsLang: json['tts_lang'] as String?,
      choices: rawChoices is List ? rawChoices.map((e) => e.toString()).toList() : null,
      wordBlocks: rawBlocks is List ? rawBlocks.map((e) => e.toString()).toList() : null,
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      tags: rawTags is List ? rawTags.map((e) => e.toString()).toList() : const [],
      isSelfGraded: json['is_self_graded'] as bool? ?? (json['question_type'] == 'self_grade'),
      selfGradeSolution: json['self_grade_solution'] as String?,
      hint: json['hint'] as String?,
      languagePart: (json['language_part'] as String?)?.trim().isEmpty ?? true
          ? null
          : (json['language_part'] as String).trim(),
      wordBlockReadings: readings,
      verificationStatus: json['verification_status'] as String? ?? 'verified',
      sourceCount: sourceCount,
      independentSourceCount: independentSourceCount,
      sourceProviders: providers,
      offlineAnswer: json['answer'] as String?,
      offlineExplanation: json['explanation'] as String?,
      offlineReferences: refs,
      offlineConsensusNote: json['consensus_note'] as String?,
    );
  }

  Map<String, dynamic> toPackJson() => {
        'id': id,
        'subject_code': subjectCode,
        'subject_name': subjectName,
        'question_type': questionType,
        'prompt': prompt,
        'furigana_prompt': furiganaPrompt,
        'tts_text': ttsText,
        'tts_lang': ttsLang,
        'choices': choices,
        'word_blocks': wordBlocks,
        'difficulty': difficulty,
        'tags': tags,
        'is_self_graded': isSelfGraded,
        'self_grade_solution': selfGradeSolution,
        if (hint != null) 'hint': hint,
        if (languagePart != null) 'language_part': languagePart,
        if (wordBlockReadings != null) 'word_block_readings': wordBlockReadings,
        'verification_status': verificationStatus,
        'source_count': sourceCount,
        'independent_source_count': independentSourceCount,
        'source_providers': sourceProviders,
        if (offlineAnswer != null) 'answer': offlineAnswer,
        if (offlineExplanation != null) 'explanation': offlineExplanation,
        if (offlineReferences.isNotEmpty)
          'references': offlineReferences.map((e) => e.toJson()).toList(),
        if (offlineConsensusNote != null) 'consensus_note': offlineConsensusNote,
      };
}

class HistoryReminder {
  final int previousAttempts;
  final int previousWrongCount;
  final int previousDontKnowCount;
  final String? lastAttemptedAt;
  final int? daysSinceLast;
  final String message;

  const HistoryReminder({
    required this.previousAttempts,
    required this.previousWrongCount,
    this.previousDontKnowCount = 0,
    this.lastAttemptedAt,
    this.daysSinceLast,
    required this.message,
  });

  factory HistoryReminder.fromJson(Map<String, dynamic> json) => HistoryReminder(
        previousAttempts: (json['previous_attempts'] as num?)?.toInt() ?? 0,
        previousWrongCount: (json['previous_wrong_count'] as num?)?.toInt() ?? 0,
        previousDontKnowCount: (json['previous_dont_know_count'] as num?)?.toInt() ?? 0,
        lastAttemptedAt: json['last_attempted_at'] as String?,
        daysSinceLast: (json['days_since_last'] as num?)?.toInt(),
        message: json['message'] as String? ?? '처음 풀어본 문제입니다.',
      );
}

class QuizSubmitResult {
  final int questionId;
  final bool isCorrect;
  final bool isDontKnow;
  final double similarityScore;
  final String correctAnswer;
  final String explanation;
  final HistoryReminder historyReminder;
  final String nextReviewAt;
  final bool gradedOffline;
  final List<SourceReference> references;
  final String? consensusNote;

  const QuizSubmitResult({
    required this.questionId,
    required this.isCorrect,
    this.isDontKnow = false,
    required this.similarityScore,
    required this.correctAnswer,
    required this.explanation,
    required this.historyReminder,
    required this.nextReviewAt,
    this.gradedOffline = false,
    this.references = const [],
    this.consensusNote,
  });

  factory QuizSubmitResult.fromJson(Map<String, dynamic> json) {
    final rawRefs = json['references'];
    return QuizSubmitResult(
      questionId: (json['question_id'] as num?)?.toInt() ?? 0,
      isCorrect: json['is_correct'] as bool? ?? false,
      isDontKnow: json['is_dont_know'] as bool? ?? false,
      similarityScore: (json['similarity_score'] as num?)?.toDouble() ?? 0.0,
      correctAnswer: json['correct_answer'] as String? ?? '',
      explanation: json['explanation'] as String? ?? '',
      historyReminder: HistoryReminder.fromJson(
        (json['history_reminder'] as Map<String, dynamic>?) ?? const {},
      ),
      nextReviewAt: json['next_review_at'] as String? ?? '',
      references: rawRefs is List
          ? rawRefs.whereType<Map<String, dynamic>>().map(SourceReference.fromJson).toList()
          : const [],
      consensusNote: json['consensus_note'] as String?,
    );
  }
}

class SkipResult {
  final String target;
  final bool unlocked;
  final String unlockedUntil;
  final int remainingSeconds;
  final int todaySkipCount;
  final int weekSkipCount;
  final String roastMessage;

  const SkipResult({
    required this.target,
    required this.unlocked,
    required this.unlockedUntil,
    required this.remainingSeconds,
    required this.todaySkipCount,
    required this.weekSkipCount,
    required this.roastMessage,
  });

  factory SkipResult.fromJson(Map<String, dynamic> json) => SkipResult(
        target: json['target'] as String? ?? 'app',
        unlocked: json['unlocked'] as bool? ?? true,
        unlockedUntil: json['unlocked_until'] as String? ?? '',
        remainingSeconds: (json['remaining_seconds'] as num?)?.toInt() ?? 900,
        todaySkipCount: (json['today_skip_count'] as num?)?.toInt() ?? 0,
        weekSkipCount: (json['week_skip_count'] as num?)?.toInt() ?? 0,
        roastMessage: json['roast_message'] as String? ?? '오늘 한 번은 봐주지만, 내일 오답으로 다 돌아옵니다.',
      );
}

class StudyMaterial {
  final int id;
  final String subjectCode;
  final String title;
  final String sourceType;
  final String content;
  final String? createdAt;

  const StudyMaterial({
    required this.id,
    required this.subjectCode,
    required this.title,
    required this.sourceType,
    required this.content,
    this.createdAt,
  });

  factory StudyMaterial.fromJson(Map<String, dynamic> json) => StudyMaterial(
        id: (json['id'] as num?)?.toInt() ?? 0,
        subjectCode: json['subject_code'] as String? ?? 'CS',
        title: json['title'] as String? ?? '',
        sourceType: json['source_type'] as String? ?? 'note',
        content: json['content'] as String? ?? '',
        createdAt: json['created_at'] as String?,
      );
}

class WrongNoteItem {
  final int questionId;
  final String subjectCode;
  final String subjectName;
  final String questionType;
  final String prompt;
  final String? furiganaPrompt;
  final String? hint;
  final String? ttsText;
  final String? ttsLang;
  final List<String>? choices;
  final List<String>? wordBlocks;
  final String? languagePart;
  final Map<String, String>? wordBlockReadings;
  final bool isSelfGraded;
  final String? selfGradeSolution;
  final String correctAnswer;
  final String explanation;
  final int wrongCount;
  final int dontKnowCount;
  final String? lastAttemptedAt;
  final String? nextReviewAt;
  final List<SourceReference> references;
  final String? consensusNote;

  const WrongNoteItem({
    required this.questionId,
    required this.subjectCode,
    required this.subjectName,
    required this.questionType,
    required this.prompt,
    this.furiganaPrompt,
    this.hint,
    this.ttsText,
    this.ttsLang,
    this.choices,
    this.wordBlocks,
    this.languagePart,
    this.wordBlockReadings,
    this.isSelfGraded = false,
    this.selfGradeSolution,
    required this.correctAnswer,
    required this.explanation,
    required this.wrongCount,
    this.dontKnowCount = 0,
    this.lastAttemptedAt,
    this.nextReviewAt,
    this.references = const [],
    this.consensusNote,
  });

  factory WrongNoteItem.fromJson(Map<String, dynamic> json) {
    final rawRefs = json['references'];
    final rawChoices = json['choices'];
    final rawBlocks = json['word_blocks'];
    final rawReadings = json['word_block_readings'];
    Map<String, String>? readings;
    if (rawReadings is Map) {
      readings = {};
      rawReadings.forEach((k, v) {
        if (k != null && v != null && k.toString().isNotEmpty && v.toString().trim().isNotEmpty) {
          readings![k.toString()] = v.toString().trim();
        }
      });
      if (readings.isEmpty) readings = null;
    }
    return WrongNoteItem(
      questionId: (json['question_id'] as num?)?.toInt() ?? 0,
      subjectCode: json['subject_code'] as String? ?? 'Japanese',
      subjectName: json['subject_name'] as String? ?? json['subject_code'] as String? ?? '',
      questionType: json['question_type'] as String? ?? 'mcq',
      prompt: json['prompt'] as String? ?? '',
      furiganaPrompt: json['furigana_prompt'] as String?,
      hint: json['hint'] as String?,
      ttsText: json['tts_text'] as String?,
      ttsLang: json['tts_lang'] as String?,
      choices: rawChoices is List ? rawChoices.map((e) => e.toString()).toList() : null,
      wordBlocks: rawBlocks is List ? rawBlocks.map((e) => e.toString()).toList() : null,
      languagePart: (json['language_part'] as String?)?.trim().isEmpty ?? true
          ? null
          : (json['language_part'] as String).trim(),
      wordBlockReadings: readings,
      isSelfGraded: json['is_self_graded'] as bool? ?? (json['question_type'] == 'self_grade'),
      selfGradeSolution: json['self_grade_solution'] as String?,
      correctAnswer: json['correct_answer'] as String? ?? '',
      explanation: json['explanation'] as String? ?? '',
      wrongCount: (json['wrong_count'] as num?)?.toInt() ?? 0,
      dontKnowCount: (json['dont_know_count'] as num?)?.toInt() ?? 0,
      lastAttemptedAt: json['last_attempted_at'] as String?,
      nextReviewAt: json['next_review_at'] as String?,
      references: rawRefs is List
          ? rawRefs.whereType<Map<String, dynamic>>().map(SourceReference.fromJson).toList()
          : const [],
      consensusNote: json['consensus_note'] as String?,
    );
  }

  QuizQuestion toReplayQuestion() => QuizQuestion(
        id: questionId,
        subjectCode: subjectCode,
        subjectName: subjectName.isEmpty ? subjectLabel(subjectCode) : subjectName,
        questionType: questionType,
        prompt: prompt,
        furiganaPrompt: furiganaPrompt,
        hint: hint,
        ttsText: ttsText,
        ttsLang: ttsLang,
        choices: choices,
        wordBlocks: wordBlocks,
        wordBlockReadings: wordBlockReadings,
        isSelfGraded: isSelfGraded || questionType == 'self_grade',
        selfGradeSolution: selfGradeSolution ??
            (questionType == 'self_grade' ? '$correctAnswer\n\n$explanation' : null),
        offlineAnswer: correctAnswer,
        offlineExplanation: explanation,
        offlineReferences: references,
        offlineConsensusNote: consensusNote,
        sourceCount: references.length,
        sourceProviders: references.map((r) => r.provider).toList(),
      );
}

class SubjectStat {
  final int solved;
  final int correct;
  final int wrong;
  final int dontKnow;
  final double accuracy;

  const SubjectStat({
    required this.solved,
    required this.correct,
    this.wrong = 0,
    this.dontKnow = 0,
    required this.accuracy,
  });

  factory SubjectStat.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      final solved = (json['solved'] as num?)?.toInt() ?? (json['total'] as num?)?.toInt() ?? 0;
      final correct = (json['correct'] as num?)?.toInt() ?? 0;
      final wrong = (json['wrong'] as num?)?.toInt() ?? (solved - correct).clamp(0, solved);
      final dontKnow = (json['dont_know'] as num?)?.toInt() ?? 0;
      final accRaw = (json['accuracy'] as num?)?.toDouble();
      final accuracy = accRaw ?? (solved > 0 ? correct / solved : 0.0);
      return SubjectStat(
        solved: solved,
        correct: correct,
        wrong: wrong,
        dontKnow: dontKnow,
        accuracy: accuracy,
      );
    }
    return const SubjectStat(solved: 0, correct: 0, accuracy: 0.0);
  }
}

class DailyStat {
  final String date;
  final String dayLabel;
  final int solved;
  final int skipped;
  final int dontKnow;

  const DailyStat({
    required this.date,
    required this.dayLabel,
    required this.solved,
    required this.skipped,
    this.dontKnow = 0,
  });

  factory DailyStat.fromJson(Map<String, dynamic> json) => DailyStat(
        date: json['date'] as String? ?? '',
        dayLabel: json['day_label'] as String? ?? '',
        solved: (json['solved'] as num?)?.toInt() ?? 0,
        skipped: (json['skipped'] as num?)?.toInt() ?? 0,
        dontKnow: (json['dont_know'] as num?)?.toInt() ?? 0,
      );
}

class RecentActivityLog {
  final String time;
  final String target;
  final String kind;
  final String detail;

  const RecentActivityLog({
    required this.time,
    required this.target,
    required this.kind,
    required this.detail,
  });

  factory RecentActivityLog.fromJson(Map<String, dynamic> json) => RecentActivityLog(
        time: json['time'] as String? ?? '',
        target: json['target'] as String? ?? '',
        kind: json['kind'] as String? ?? 'solved',
        detail: json['detail'] as String? ?? '',
      );
}

class StatsSummary {
  final int todaySolved;
  final int todayCorrect;
  final int todayWrong;
  final int todayDontKnow;
  final int weekSolved;
  final int weekWrong;
  final int weekDontKnow;
  final int totalDontKnow;
  final double weekAccuracy;
  final int defendedCount;
  final int todaySkipCount;
  final int weekSkipCount;
  final int totalSkipCount;
  final int todayGameProceeded;
  final int todayGameCancelled;
  final Map<String, SubjectStat> bySubject;
  final int roastLevel;
  final String roastMessage;
  final List<DailyStat> weeklyDaily;
  final List<int> hourlyActivity;
  final List<RecentActivityLog> recentLogs;

  const StatsSummary({
    required this.todaySolved,
    required this.todayCorrect,
    this.todayWrong = 0,
    this.todayDontKnow = 0,
    required this.weekSolved,
    this.weekWrong = 0,
    this.weekDontKnow = 0,
    this.totalDontKnow = 0,
    required this.weekAccuracy,
    required this.defendedCount,
    required this.todaySkipCount,
    required this.weekSkipCount,
    required this.totalSkipCount,
    required this.todayGameProceeded,
    required this.todayGameCancelled,
    required this.bySubject,
    required this.roastLevel,
    required this.roastMessage,
    this.weeklyDaily = const [],
    this.hourlyActivity = const [],
    this.recentLogs = const [],
  });

  factory StatsSummary.fromJson(Map<String, dynamic> json) {
    final rawBySub = json['by_subject'];
    final map = <String, SubjectStat>{};
    if (rawBySub is Map) {
      rawBySub.forEach((k, v) {
        map[k.toString()] = SubjectStat.fromJson(v);
      });
    }
    final rawDaily = json['weekly_daily'];
    final daily = rawDaily is List
        ? rawDaily.whereType<Map<String, dynamic>>().map(DailyStat.fromJson).toList()
        : const <DailyStat>[];
    final rawHourly = json['hourly_activity'];
    final hourly = rawHourly is List
        ? rawHourly.map((e) => (e as num?)?.toInt() ?? 0).toList()
        : const <int>[];
    final rawLogs = json['recent_logs'];
    final logs = rawLogs is List
        ? rawLogs.whereType<Map<String, dynamic>>().map(RecentActivityLog.fromJson).toList()
        : const <RecentActivityLog>[];
    return StatsSummary(
      todaySolved: (json['today_solved'] as num?)?.toInt() ?? 0,
      todayCorrect: (json['today_correct'] as num?)?.toInt() ?? 0,
      todayWrong: (json['today_wrong'] as num?)?.toInt() ?? 0,
      todayDontKnow: (json['today_dont_know'] as num?)?.toInt() ?? 0,
      weekSolved: (json['week_solved'] as num?)?.toInt() ?? 0,
      weekWrong: (json['week_wrong'] as num?)?.toInt() ?? 0,
      weekDontKnow: (json['week_dont_know'] as num?)?.toInt() ?? 0,
      totalDontKnow: (json['total_dont_know'] as num?)?.toInt() ?? 0,
      weekAccuracy: (json['week_accuracy'] as num?)?.toDouble() ?? 0.0,
      defendedCount: (json['defended_count'] as num?)?.toInt() ?? 0,
      todaySkipCount: (json['today_skip_count'] as num?)?.toInt() ?? 0,
      weekSkipCount: (json['week_skip_count'] as num?)?.toInt() ?? 0,
      totalSkipCount: (json['total_skip_count'] as num?)?.toInt() ?? 0,
      todayGameProceeded: (json['today_game_proceeded'] as num?)?.toInt() ?? 0,
      todayGameCancelled: (json['today_game_cancelled'] as num?)?.toInt() ?? 0,
      bySubject: map,
      roastLevel: (json['roast_level'] as num?)?.toInt() ?? 0,
      roastMessage: json['roast_message'] as String? ?? '아직 오늘 데이터가 없습니다. 지금 1세트 시작하세요!',
      weeklyDaily: daily,
      hourlyActivity: hourly,
      recentLogs: logs,
    );
  }
}

class AppSettingsModel {
  final String homeWifiSsid;
  final List<String> blockedDomains;
  final List<String> blockedAndroidPackages;
  final List<String> watchedGameExes;
  final int unlockMinutes;
  final String ollamaModel;
  final List<String> interestTags;

  const AppSettingsModel({
    this.homeWifiSsid = '',
    this.blockedDomains = kDefaultBlockedDomains,
    this.blockedAndroidPackages = const [
      'com.google.android.youtube',
      'net.laftel.android',
    ],
    this.watchedGameExes = kDefaultWatchedGameExes,
    this.unlockMinutes = 15,
    this.ollamaModel = 'gemma4:e4b',
    this.interestTags = const ['hololive', 'vtuber', 'subculture_goods'],
  });

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) {
    List<String> toStrList(dynamic v, List<String> fallback) {
      if (v is List) return v.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
      return fallback;
    }

    return AppSettingsModel(
      homeWifiSsid: json['home_wifi_ssid'] as String? ?? '',
      blockedDomains: toStrList(json['blocked_domains'], kDefaultBlockedDomains),
      blockedAndroidPackages: toStrList(
        json['blocked_android_packages'],
        const ['com.google.android.youtube', 'net.laftel.android'],
      ),
      watchedGameExes: toStrList(json['watched_game_exes'], kDefaultWatchedGameExes),
      unlockMinutes: (json['unlock_minutes'] as num?)?.toInt() ?? 15,
      ollamaModel: json['ollama_model'] as String? ?? 'gemma4:e4b',
      interestTags: toStrList(json['interest_tags'], const ['hololive', 'vtuber', 'subculture_goods']),
    );
  }

  Map<String, dynamic> toJson() => {
        'home_wifi_ssid': homeWifiSsid,
        'blocked_domains': blockedDomains,
        'blocked_android_packages': blockedAndroidPackages,
        'watched_game_exes': watchedGameExes,
        'unlock_minutes': unlockMinutes,
        'ollama_model': ollamaModel,
        'interest_tags': interestTags,
      };
}

class QueuedAttempt {
  final int questionId;
  final String? userAnswer;
  final String? selfGrade;
  final String? spokenTranscript;
  final int elapsedMs;
  final bool isCorrect;
  final bool isDontKnow;
  final String attemptedAt;

  const QueuedAttempt({
    required this.questionId,
    this.userAnswer,
    this.selfGrade,
    this.spokenTranscript,
    required this.elapsedMs,
    required this.isCorrect,
    this.isDontKnow = false,
    required this.attemptedAt,
  });

  Map<String, dynamic> toJson() => {
        'question_id': questionId,
        'user_answer': userAnswer,
        'self_grade': selfGrade,
        'spoken_transcript': spokenTranscript,
        'elapsed_ms': elapsedMs,
        'is_correct': isCorrect,
        'is_dont_know': isDontKnow,
        'attempted_at': attemptedAt,
      };

  factory QueuedAttempt.fromJson(Map<String, dynamic> json) => QueuedAttempt(
        questionId: (json['question_id'] as num?)?.toInt() ?? 0,
        userAnswer: json['user_answer'] as String?,
        selfGrade: json['self_grade'] as String?,
        spokenTranscript: json['spoken_transcript'] as String?,
        elapsedMs: (json['elapsed_ms'] as num?)?.toInt() ?? 0,
        isCorrect: json['is_correct'] as bool? ?? false,
        isDontKnow: json['is_dont_know'] as bool? ?? false,
        attemptedAt: json['attempted_at'] as String? ?? '',
      );
}

class QueuedSkip {
  final String target;
  final String targetType;
  final String reason;
  final String skippedAt;

  const QueuedSkip({
    required this.target,
    required this.targetType,
    required this.reason,
    required this.skippedAt,
  });

  Map<String, dynamic> toJson() => {
        'target': target,
        'target_type': targetType,
        'reason': reason,
        'skipped_at': skippedAt,
      };

  factory QueuedSkip.fromJson(Map<String, dynamic> json) => QueuedSkip(
        target: json['target'] as String? ?? 'app',
        targetType: json['target_type'] as String? ?? 'app',
        reason: json['reason'] as String? ?? 'offline_skip',
        skippedAt: json['skipped_at'] as String? ?? '',
      );
}

class SubjectMeta {
  final String code;
  final String label;
  const SubjectMeta(this.code, this.label);
}

const List<SubjectMeta> kMacroCategories = [
  SubjectMeta('all', '전체'),
  SubjectMeta('language', '언어'),
  SubjectMeta('major', '전공'),
];

const List<SubjectMeta> kLanguageParts = [
  SubjectMeta('', '전체 골고루'),
  SubjectMeta('vocab', '단어·어휘'),
  SubjectMeta('idiom', '관용어·숙어'),
  SubjectMeta('proverb', '속담·격언'),
  SubjectMeta('grammar', '문법·구문'),
  SubjectMeta('particle', '조사·전치사'),
  SubjectMeta('conversation', '실전 회화·취미'),
];

String languagePartLabel(String? part, {String subjectCode = ''}) {
  switch (part) {
    case 'vocab':
      return '단어·어휘';
    case 'idiom':
      return '관용어·숙어';
    case 'proverb':
      return '속담·격언';
    case 'grammar':
      return '문법·구문';
    case 'particle':
      if (subjectCode == 'Japanese') return '조사';
      if (subjectCode == 'English') return '전치사·접속사';
      return '조사·전치사';
    case 'conversation':
      return '실전 회화·취미';
    default:
      return '';
  }
}

const List<SubjectMeta> kSubjectFilters = [
  SubjectMeta('', '전체'),
  SubjectMeta('Japanese', '일본어'),
  SubjectMeta('English', '영어'),
  SubjectMeta('CS', '컴퓨터공학'),
  SubjectMeta('Physics', '물리학'),
  SubjectMeta('Quantum', '양자컴퓨터'),
];

String subjectLabel(String code) {
  switch (code) {
    case 'Japanese':
      return '일본어';
    case 'English':
      return '영어';
    case 'CS':
      return '컴퓨터공학';
    case 'Physics':
      return '물리학';
    case 'Quantum':
      return '양자컴퓨터';
    default:
      return code;
  }
}

String questionTypeLabel(String type) {
  switch (type) {
    case 'mcq':
      return '객관식';
    case 'word_blocks':
      return '단어 블록';
    case 'short_answer':
      return '단답형';
    case 'listening':
      return '듣기 (TTS)';
    case 'speaking':
      return '말하기 (STT)';
    case 'self_grade':
      return '손풀이 자가채점';
    default:
      return type;
  }
}
