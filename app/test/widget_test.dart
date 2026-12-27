import 'dart:io' show Directory, File, HttpOverrides;
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/main.dart';
import 'package:hard_study_app/models/api_models.dart';
import 'package:hard_study_app/models/presets.dart';
import 'package:hard_study_app/screens/materials_tab.dart';
import 'package:hard_study_app/screens/settings_tab.dart';
import 'package:hard_study_app/screens/wrong_notes_tab.dart';
import 'package:hard_study_app/services/android_gate_bridge.dart';
import 'package:hard_study_app/services/api_client.dart';
import 'package:hard_study_app/services/app_controller.dart';
import 'package:hard_study_app/services/embedded_local_server.dart';
import 'package:hard_study_app/services/offline_store.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:hard_study_app/widgets/quiz_player_card.dart';
import 'package:hard_study_app/widgets/subject_visuals.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('mobile 430x860 renders high-contrast dark cobalt selected nav icon (never white)', (tester) async {
    tester.view.physicalSize = const Size(430, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:8765'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );

    await tester.pumpWidget(HardStudyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Hard Study'), findsOneWidget);
    expect(find.byKey(const Key('mobile_bottom_nav')), findsOneWidget);
    expect(find.text('홈 · 미션'), findsOneWidget);
    expect(find.text('교재 · AI'), findsOneWidget);
    expect(find.text('오답 복습장'), findsOneWidget);
    expect(find.text('팩폭 통계'), findsOneWidget);
    expect(find.text('설정 · Wi-Fi'), findsOneWidget);

    // Regression test: selected icon must be dark cobalt (#1D4ED8), NOT white
    final theme = AppTheme.light();
    final selectedIconTheme = theme.navigationBarTheme.iconTheme?.resolve({WidgetState.selected});
    expect(selectedIconTheme?.color, AppTheme.primary);
    expect(selectedIconTheme?.color, isNot(Colors.white));

    await tester.ensureVisible(find.byKey(const Key('silent_mode_switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('silent_mode_switch')));
    await tester.pumpAndSettle();
    expect(controller.silentMode, isTrue);
  });

  testWidgets('wide desktop viewport 1520x920 renders full-height sidebar + 2-column CommanderTab without overflow', (tester) async {
    tester.view.physicalSize = const Size(1520, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:8765'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );

    await tester.pumpWidget(HardStudyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Campus Physics Lab'), findsOneWidget);
    expect(find.text('오늘 학습 현황'), findsOneWidget);
    expect(find.text('전공 · 외국어 마스터리'), findsOneWidget);
    expect(find.text('다음 오답 복습 대기열'), findsOneWidget);
    expect(find.text('지금 당장 1세트 시작'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('computeWavDuration reads RIFF header byteRate and clamps cleanly', () {
    // 48000 bytes/sec * 2s + 44 header = 96044 bytes
    final bytes = Uint8List(96044);
    bytes[0] = 0x52; // R
    bytes[1] = 0x49; // I
    bytes[2] = 0x46; // F
    bytes[3] = 0x46; // F
    ByteData.sublistView(bytes).setUint32(28, 48000, Endian.little);
    expect(computeWavDuration(bytes.length, wavBytes: bytes), const Duration(milliseconds: 2000));

    // Clamp low
    expect(computeWavDuration(100), const Duration(milliseconds: 500));
    // Clamp high
    expect(computeWavDuration(5000000), const Duration(milliseconds: 30000));
  });

  testWidgets('AudioWaveformPlayer shows loading, playing, and idle labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AudioWaveformPlayer(
            speed: 1.0,
            isLoading: true,
            isPlaying: false,
            onSpeedChanged: (_) {},
            onPlay: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('음성 준비 중... 잠시만 기다려 주세요'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AudioWaveformPlayer(
            speed: 1.0,
            isLoading: false,
            isPlaying: true,
            duration: const Duration(milliseconds: 2400),
            onSpeedChanged: (_) {},
            onPlay: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('음성 재생 중... (탭하여 중지)'), findsOneWidget);
    expect(find.text('2.4s'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AudioWaveformPlayer(
            speed: 1.0,
            isLoading: false,
            isPlaying: false,
            onSpeedChanged: (_) {},
            onPlay: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('음성 준비 완료 · 버튼을 누르면 즉시 재생'), findsOneWidget);
  });

  testWidgets('QuizPlayerCard prefetches TTS on load and toggles play/stop', (tester) async {
    final tts = NoopTtsService();
    const enQ = QuizQuestion(
      id: 99,
      subjectCode: 'English',
      subjectName: '영어',
      questionType: 'listening',
      prompt: 'Could you drop the repro steps?',
      ttsText: 'Could you drop the repro steps?',
      ttsLang: 'en-US',
      choices: ['재현 단계 공유', '배송 조회'],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: QuizPlayerCard(
            question: enQ,
            position: 1,
            total: 1,
            result: null,
            submitting: false,
            isOfflineMode: false,
            ttsService: tts,
            sttService: NoopSttService(),
            onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {},
            onNext: () async {},
            onSkip: () {},
          ),
        ),
      ),
    );

    expect(tts.prefetched.length, 1);
    expect(tts.prefetched.first.text, 'Could you drop the repro steps?');

    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tts.spoken.length, 1);
    expect(find.text('음성 재생 중... (탭하여 중지)'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump();
    expect(tts.stopCount, greaterThanOrEqualTo(1));
    expect(find.text('음성 준비 완료 · 버튼을 누르면 즉시 재생'), findsOneWidget);
  });

  test('buildShuffledIndices produces valid non-identity permutations across 50 seeds', () {
    for (var seed = 0; seed < 50; seed++) {
      final perm = buildShuffledIndices(8, random: Random(seed));
      expect(perm.length, 8);
      expect(perm.toSet().length, 8);
      expect(perm, isNot([0, 1, 2, 3, 4, 5, 6, 7]));
      expect(perm, isNot([7, 6, 5, 4, 3, 2, 1, 0]));
    }
  });

  testWidgets('QuizPlayerCard shuffles word_blocks stably and submits assembled sentence', (tester) async {
    const blocks = ['Can', 'you', 'reproduce', 'this', 'bug?', 'delete', 'deploy', 'feature?'];
    String? submitted;
    const wbQ = QuizQuestion(
      id: 101,
      subjectCode: 'English',
      subjectName: '영어',
      questionType: 'word_blocks',
      prompt: 'Reorder the sentence: 이 버그를 재현할 수 있나요?',
      wordBlocks: blocks,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuizPlayerCard(
              question: wbQ,
              position: 1,
              total: 1,
              result: null,
              submitting: false,
              isOfflineMode: false,
              ttsService: NoopTtsService(),
              sttService: NoopSttService(),
              onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {
                submitted = userAnswer;
              },
              onNext: () async {},
              onSkip: () {},
            ),
          ),
        ),
      ),
    );

    List<String> readBankLabels() {
      final bank = find.byKey(const Key('word_block_bank'));
      final texts = tester.widgetList<Text>(find.descendant(of: bank, matching: find.byType(Text)));
      return texts.map((t) => t.data ?? '').toList();
    }

    final initialOrder = readBankLabels();
    expect(initialOrder.length, blocks.length);
    expect(initialOrder, isNot(equals(blocks)));
    expect(find.textContaining('함정 블록 포함'), findsOneWidget);

    await tester.tap(find.descendant(of: find.byKey(const Key('word_block_bank')), matching: find.text('Can')));
    await tester.pump();
    // Bank order must remain stable after tapping a chip
    expect(readBankLabels(), equals(initialOrder));

    for (final word in ['you', 'reproduce', 'this', 'bug?']) {
      await tester.tap(find.descendant(of: find.byKey(const Key('word_block_bank')), matching: find.text(word)));
      await tester.pump();
    }

    await tester.tap(find.text('제출하기'));
    await tester.pump();
    expect(submitted, 'Can you reproduce this bug?');
  });

  testWidgets('unmatched CS prompt renders no diagram and CS diagrams have zero spoilers or overflows', (tester) async {
    const unmatchedCs = QuizQuestion(
      id: 201,
      subjectCode: 'CS',
      subjectName: '컴퓨터공학',
      questionType: 'mcq',
      prompt: '컴파일러 어휘 분석기(Lexer)의 역할로 올바른 것은?',
      choices: ['토큰화', '링킹'],
      tags: ['computer_science', 'os'],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuizPlayerCard(
              question: unmatchedCs,
              position: 1,
              total: 1,
              result: null,
              submitting: false,
              isOfflineMode: false,
              ttsService: NoopTtsService(),
              sttService: NoopSttService(),
              onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {},
              onNext: () async {},
              onSkip: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('cs_architecture_diagram')), findsNothing);

    // Spoiler checks
    expect(csDiagramTitle(CsDiagramTopic.arraySlotProbing), isNot(contains('해시')));
    expect(csDiagramTitle(CsDiagramTopic.divideAndConquerTree), isNot(contains('병합')));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: CsArchitectureStrip(explicitTopic: CsDiagramTopic.httpInspectorCard),
        ),
      ),
    );
    expect(find.textContaining('400'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: CsArchitectureStrip(explicitTopic: CsDiagramTopic.dbTransactionLedger),
        ),
      ),
    );
    expect(find.textContaining('원자성'), findsNothing);

    // Pump every CsDiagramTopic at both desktop and 430x860 mobile widths
    for (final size in [const Size(1200, 800), const Size(430, 860)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      for (final topic in CsDiagramTopic.values) {
        if (topic == CsDiagramTopic.none) continue;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(12),
                child: CsArchitectureStrip(explicitTopic: topic),
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('cs_architecture_diagram')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('dont_know_button submits dontKnow: true, renders Indigo banner, and WrongNotesTab displays 모르겠음 + replays battle', (tester) async {
    bool? receivedDontKnow;
    const sampleQ = QuizQuestion(
      id: 301,
      subjectCode: 'CS',
      subjectName: '컴퓨터공학',
      questionType: 'mcq',
      prompt: '데드락의 4가지 필요조건 중 아닌 것은?',
      choices: ['상호 배제', '선점'],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuizPlayerCard(
              question: sampleQ,
              position: 1,
              total: 1,
              result: null,
              submitting: false,
              isOfflineMode: false,
              ttsService: NoopTtsService(),
              sttService: NoopSttService(),
              onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {
                receivedDontKnow = dontKnow;
              },
              onNext: () async {},
              onSkip: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('dont_know_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('dont_know_button')));
    await tester.pump();
    expect(receivedDontKnow, isTrue);

    const dkResult = QuizSubmitResult(
      questionId: 301,
      isCorrect: false,
      isDontKnow: true,
      similarityScore: 0.0,
      correctAnswer: '선점',
      explanation: '비선점(No Preemption)이 필요조건입니다.',
      historyReminder: HistoryReminder(
        previousAttempts: 1,
        previousWrongCount: 0,
        previousDontKnowCount: 1,
        message: "오늘에 '모르겠음'(1회)으로 복습장에 등록했던 문제입니다!",
      ),
      nextReviewAt: '2026-12-28T00:00:00Z',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuizPlayerCard(
              question: sampleQ,
              position: 1,
              total: 1,
              result: dkResult,
              submitting: false,
              isOfflineMode: false,
              ttsService: NoopTtsService(),
              sttService: NoopSttService(),
              onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {},
              onNext: () async {},
              onSkip: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('모르겠음 · 정답 확인 및 복습장 등록'), findsOneWidget);
    expect(find.textContaining('오답 통계에는 잡히지 않으며'), findsOneWidget);

    // WrongNotesTab shows 모르겠음 복습 tile and replays battle items
    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:8765'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );
    final dkItem = WrongNoteItem.fromJson({
      'question_id': 301,
      'subject_code': 'CS',
      'subject_name': '컴퓨터공학',
      'question_type': 'mcq',
      'prompt': '데드락의 4가지 필요조건 중 아닌 것은?',
      'choices': ['상호 배제', '선점'],
      'correct_answer': '선점',
      'explanation': '비선점이 필요조건입니다.',
      'wrong_count': 0,
      'dont_know_count': 1,
    });
    var jumped = false;
    controller.launchWrongNotesBattle([dkItem]);
    expect(controller.sessionTotal, 1);
    expect(controller.currentQuestion?.questionType, 'mcq');
    expect(controller.currentQuestion?.choices, ['상호 배제', '선점']);

    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: WrongNotesTab(
            controller: controller,
            onJumpToCommander: () => jumped = true,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('모르겠음 복습'), findsOneWidget);
    expect(jumped, isFalse);
  });

  testWidgets('speaking mic auto-stops after 2s silence and populates transcript hands-free', (tester) async {
    final stt = NoopSttService(shouldStartSucceed: true);
    const speakQ = QuizQuestion(
      id: 401,
      subjectCode: 'English',
      subjectName: '영어',
      questionType: 'speaking',
      prompt: 'Speak: Let us ship it',
      ttsText: 'Let us ship it',
      ttsLang: 'en-US',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuizPlayerCard(
              question: speakQ,
              position: 1,
              total: 1,
              result: null,
              submitting: false,
              isOfflineMode: false,
              ttsService: NoopTtsService(),
              sttService: stt,
              onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {},
              onNext: () async {},
              onSkip: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('마이크로 말하기'), findsOneWidget);
    await tester.tap(find.text('마이크로 말하기'));
    await tester.pump();
    expect(find.text('듣는 중... (2초 무음 시 자동 완료)'), findsOneWidget);

    stt.triggerPhase('speech_detected');
    await tester.pump();
    expect(find.textContaining('음성 감지됨'), findsOneWidget);

    stt.triggerAutoStop(
      const SttStopResult(
        transcript: 'Let us ship it',
        engine: 'faster-whisper-small',
        stopReason: 'silence_timeout',
      ),
    );
    await tester.pump();

    expect(find.text('마이크로 말하기'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Let us ship it');
  });

  test('fresh install with offline backend automatically loads bundled 46-question seed pack', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:9'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );

    await controller.init();

    expect(controller.packCount, greaterThanOrEqualTo(46));
    expect(controller.currentQuestion, isNotNull);
    expect(controller.sessionError, isNull);
  });

  test('default AppSettingsModel includes v1.0.1 game, OTT, and kone.gg presets', () {
    const s = AppSettingsModel();
    expect(s.watchedGameExes, containsAll([
      'fczf.exe',
      'LeagueClient.exe',
      'League of Legends.exe',
      'LOSTARK.exe',
      'steam.exe',
      'Lethal Company.exe',
    ]));
    expect(s.blockedDomains, containsAll([
      'kone.gg',
      'laftel.net',
      'netflix.com',
      'youtube.com',
    ]));
    expect(gameDisplayName('fczf.exe'), contains('FC 온라인'));
  });

  test('EmbeddedLocalServer handles full local CRUD lifecycle on ephemeral port', () async {
    final tmpDir = await Directory.systemTemp.createTemp('hard_study_srv_test_');
    final storageFile = File('${tmpDir.path}${Directory.current.path.contains('\\') ? '\\' : '/'}state.json');
    final server = EmbeddedLocalServer(
      storagePath: storageFile.path,
      initialQuestions: [
        {
          'id': 1,
          'subject_code': 'CS',
          'subject_name': '컴퓨터공학',
          'question_type': 'mcq',
          'prompt': '데드락 4대 조건이 아닌 것은?',
          'choices': ['상호 배제', '선점'],
          'answer': '선점',
          'explanation': '비선점이 조건입니다.',
        },
      ],
    );
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    try {
      final started = await server.start(preferredPort: 0);
      expect(started, isTrue);
      final client = ApiClient(baseUrl: server.baseUrl);

      final health = await client.getHealth();
      expect(health.status, 'ok');
      expect(health.questionCount, 1);

      final qs = await client.getNextQuiz(count: 1);
      expect(qs.length, 1);
      expect(qs.first.id, 1);

      final dk = await client.submitQuiz(questionId: 1, dontKnow: true);
      expect(dk.isDontKnow, isTrue);
      expect(dk.correctAnswer, '선점');

      final matsBefore = await client.getMaterials();
      expect(matsBefore, isNotEmpty);
      final addedMat = await client.createMaterial(
        subjectCode: 'Physics',
        title: '테스트 노트',
        content: 'E = mc^2',
      );
      expect(addedMat.title, '테스트 노트');

      final wrong = await client.getWrongNotes();
      expect(wrong.length, 1);
      expect(wrong.first.dontKnowCount, 1);

      final stats = await client.getStatsSummary();
      expect(stats.todayDontKnow, 1);
      expect(stats.todaySolved, 0);

      final settings = await client.getSettings();
      expect(settings.blockedDomains, contains('kone.gg'));
    } finally {
      HttpOverrides.global = prevOverrides;
      await server.stop();
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    }
  });

  testWidgets('MaterialsTab and SettingsTab show Ollama install guide and hide VRAM badge when Ollama is not running', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:9'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: MaterialsTab(controller: controller)),
      ),
    );
    await tester.pump();
    expect(find.text('Ollama 공식 설치'), findsOneWidget);
    expect(find.text('VRAM 즉시 반환 활성'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: SettingsTab(controller: controller)),
      ),
    );
    await tester.pump();
    expect(find.text('Ollama 공식 설치'), findsOneWidget);
    expect(find.text('VRAM 즉시 반환 활성'), findsNothing);
    expect(find.text('코네 (kone.gg)'), findsOneWidget);
  });
}
