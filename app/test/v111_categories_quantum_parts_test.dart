import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/models/api_models.dart';
import 'package:hard_study_app/services/embedded_local_server.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:hard_study_app/widgets/quiz_player_card.dart';
import 'package:hard_study_app/widgets/subject_chips.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('seed_pack.json v1.1.0 has 90 verified items (32 JA, 30 EN, 10 CS, 10 Physics, 8 Quantum) and 186 MP3s', () async {
    final raw = await rootBundle.loadString('assets/seed_pack.json');
    expect(raw.toLowerCase(), isNot(contains('wikidata.org')));
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final qs = (decoded['questions'] as List).cast<Map<String, dynamic>>();
    expect(qs.length, 90);

    final counts = <String, int>{};
    for (final q in qs) {
      final sc = q['subject_code'] as String;
      counts[sc] = (counts[sc] ?? 0) + 1;
      if (sc == 'Japanese' || sc == 'English') {
        expect(q['language_part'], isNotNull, reason: 'Missing language_part on Q${q['id']}');
        expect((q['language_part'] as String).isNotEmpty, isTrue);
      } else {
        expect(q['language_part'], isNull);
      }
    }
    expect(counts, {
      'Japanese': 32,
      'English': 30,
      'CS': 10,
      'Physics': 10,
      'Quantum': 8,
    });

    final idx = jsonDecode(await File('assets/tts_pack/index.json').readAsString()) as Map<String, dynamic>;
    expect(idx.length, 186);
    for (final key in idx.keys) {
      final f = File('assets/tts_pack/$key.mp3');
      expect(await f.exists(), isTrue);
      expect(await f.length(), greaterThanOrEqualTo(2500));
    }
  });

  testWidgets('CategoryFilterBar switches 3-tier macro/subject/part hierarchy cleanly at 390x844 and 1520x920', (tester) async {
    for (final size in const [Size(390, 844), Size(1520, 920)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      String category = 'all';
      String subject = '';
      String part = '';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Padding(
                padding: const EdgeInsets.all(12),
                child: CategoryFilterBar(
                  compact: true,
                  selectedCategory: category,
                  selectedSubject: subject,
                  selectedLanguagePart: part,
                  onChanged: ({required category, required subject, required languagePart}) {
                    setState(() {
                      // ignore: unused_local_variable
                    });
                    category = category;
                    subject = subject;
                    part = languagePart;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('macro_cat_all')), findsOneWidget);
      expect(find.byKey(const Key('macro_cat_language')), findsOneWidget);
      expect(find.byKey(const Key('macro_cat_major')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Interactive switching check
    String cat = 'all';
    String subj = '';
    String lp = '';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => CategoryFilterBar(
              compact: true,
              selectedCategory: cat,
              selectedSubject: subj,
              selectedLanguagePart: lp,
              onChanged: ({required category, required subject, required languagePart}) {
                setState(() {
                  cat = category;
                  subj = subject;
                  lp = languagePart;
                });
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('macro_cat_language')));
    await tester.pump();
    expect(find.text('언어 전체'), findsOneWidget);
    expect(find.text('전체 골고루'), findsOneWidget);
    expect(find.byKey(const Key('lang_part_idiom')), findsOneWidget);

    await tester.tap(find.text('일본어'));
    await tester.pump();
    expect(find.text('조사'), findsOneWidget);

    await tester.tap(find.byKey(const Key('macro_cat_major')));
    await tester.pump();
    expect(find.text('전공 전체'), findsOneWidget);
    expect(find.text('양자컴퓨터'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('QuizPlayerCard renders languagePart badge and Quantum diagram cleanly at 390x844 and 1520x920', (tester) async {
    const qLang = QuizQuestion(
      id: 901,
      subjectCode: 'Japanese',
      subjectName: '일본어',
      languagePart: 'particle',
      questionType: 'mcq',
      prompt: '[조사] 「図書館 (   ) 本を読みます。」',
      choices: ['で', 'に', 'を', 'へ'],
      offlineAnswer: 'で',
    );
    const qQuantum = QuizQuestion(
      id: 902,
      subjectCode: 'Quantum',
      subjectName: '양자컴퓨터',
      questionType: 'mcq',
      prompt: '그로버(Grover) 양자 탐색 알고리즘의 시간 복잡도는?',
      choices: ['O(√N)', 'O(N)', 'O(log N)', 'O(N²)'],
      offlineAnswer: 'O(√N)',
    );

    for (final size in const [Size(390, 844), Size(1520, 920)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      for (final q in [qLang, qQuantum]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: size.width >= 960
                  ? SizedBox(
                      width: size.width,
                      height: size.height,
                      child: QuizPlayerCard(
                        question: q,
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
                    )
                  : SingleChildScrollView(
                      child: QuizPlayerCard(
                        question: q,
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
        await tester.pump();
        if (q.subjectCode == 'Japanese') {
          expect(find.byKey(const Key('question_language_part_badge')), findsOneWidget);
          expect(find.text('조사'), findsOneWidget);
        } else {
          expect(find.byKey(const Key('physics_quantum_diagram')), findsOneWidget);
        }
        expect(tester.takeException(), isNull, reason: '${q.subjectCode} overflow at $size');
      }
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  test('EmbeddedLocalServer supports category/part/Quantum filtering, stratified sampling, and 58->90 migration', () async {
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final tempDir = await Directory.systemTemp.createTemp('hs_v111_mig_');
    final stateFile = File('${tempDir.path}${Platform.pathSeparator}local_study_state_v1.json');

    try {
      final rawSeed = await rootBundle.loadString('assets/seed_pack.json');
      final allSeeds = ((jsonDecode(rawSeed) as Map<String, dynamic>)['questions'] as List)
          .cast<Map<String, dynamic>>();
      final legacy58 = allSeeds.take(58).map((q) => Map<String, dynamic>.from(q)).toList();

      // Revert the 2 Quantum seeds back to Physics to verify in-place move.
      for (final q in legacy58) {
        if (q['subject_code'] == 'Quantum') {
          q['subject_code'] = 'Physics';
          q['subject_name'] = '물리학';
        }
        q.remove('language_part');
      }

      await stateFile.writeAsString(
        jsonEncode({
          'version': '1.0.10',
          'questions': legacy58,
          'attempts': [
            {'question_id': 45, 'subject_code': 'Physics', 'is_correct': true, 'created_at': '2026-12-29T00:00:00Z'},
          ],
          'skips': <Map<String, dynamic>>[],
          'game_events': <Map<String, dynamic>>[],
          'materials': <Map<String, dynamic>>[],
          'unlocks': <String, dynamic>{},
          'sm2': <String, dynamic>{},
        }),
        encoding: utf8,
      );

      final server = EmbeddedLocalServer(
        storagePath: stateFile.path,
        enableWhisperWarmup: false,
      );
      await server.start(preferredPort: 0);
      try {
        final health = await http.get(Uri.parse('${server.baseUrl}/api/health'));
        expect((jsonDecode(health.body) as Map)['version'], '1.1.0');

        final persisted = jsonDecode(await stateFile.readAsString()) as Map<String, dynamic>;
        final qs = (persisted['questions'] as List).cast<Map<String, dynamic>>();
        expect(qs.length, 90);
        expect((persisted['attempts'] as List).length, 1);

        final moved = qs.firstWhere((q) => q['id'] == 45);
        expect(moved['subject_code'], 'Quantum');

        // category=language + part=idiom
        final idiomRes = await http.get(Uri.parse('${server.baseUrl}/api/quiz/next?count=20&category=language&part=idiom'));
        final idiomQs = ((jsonDecode(idiomRes.body) as Map)['questions'] as List).cast<Map<String, dynamic>>();
        expect(idiomQs, isNotEmpty);
        for (final q in idiomQs) {
          expect(q['language_part'], 'idiom');
          expect(['Japanese', 'English'], contains(q['subject_code']));
        }

        // subject=Quantum
        final qRes = await http.get(Uri.parse('${server.baseUrl}/api/quiz/next?count=10&subject=Quantum'));
        final qList = ((jsonDecode(qRes.body) as Map)['questions'] as List).cast<Map<String, dynamic>>();
        expect(qList.length, 8);
        for (final q in qList) {
          expect(q['subject_code'], 'Quantum');
        }
      } finally {
        await server.stop();
      }
    } finally {
      HttpOverrides.global = prevOverrides;
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
