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
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('assembleWordBlocks joins Korean/English with spaces and Japanese without spaces', () {
    expect(assembleWordBlocks([]), '');
    expect(
      assembleWordBlocks(['수고하셨습니다,', '내일', '또', '봐요']),
      '수고하셨습니다, 내일 또 봐요',
    );
    expect(
      assembleWordBlocks(['Thanks', 'for', 'tuning', 'in']),
      'Thanks for tuning in',
    );
    expect(
      assembleWordBlocks(['さっき', '上がった', '切り抜き']),
      'さっき上がった切り抜き',
    );
  });

  test('seed_pack.json has 58 verified seeds, 0 wikidata.org, 0 JA/EN typing, and 114 bundled MP3s', () async {
    final raw = await rootBundle.loadString('assets/seed_pack.json');
    expect(raw.toLowerCase(), isNot(contains('wikidata.org')));

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final questions = (decoded['questions'] as List).cast<Map<String, dynamic>>();
    expect(questions.length, 58);

    final ja = questions.where((q) => q['subject_code'] == 'Japanese').toList();
    final en = questions.where((q) => q['subject_code'] == 'English').toList();
    expect(ja.length, 20);
    expect(en.length, 18);

    for (final q in [...ja, ...en]) {
      final qType = q['question_type'] as String;
      expect(qType, isNot('short_answer'), reason: 'No typing allowed for ${q['id']}');
      if (qType == 'listening') {
        final hasChoices = q['choices'] is List && (q['choices'] as List).isNotEmpty;
        final hasBlocks = q['word_blocks'] is List && (q['word_blocks'] as List).isNotEmpty;
        expect(hasChoices || hasBlocks, isTrue, reason: 'Open listening disallowed for ${q['id']}');
      }
    }

    final idxRaw = await File('assets/tts_pack/index.json').readAsString();
    final idxMap = jsonDecode(idxRaw) as Map<String, dynamic>;
    expect(idxMap.length, 114);
    for (final key in idxMap.keys) {
      final f = File('assets/tts_pack/$key.mp3');
      expect(await f.exists(), isTrue, reason: 'Missing MP3 for $key');
      expect(await f.length(), greaterThanOrEqualTo(2500), reason: 'Too small MP3 for $key');
    }
  });

  testWidgets('JA listening with Korean word_blocks supports tap and drag-and-drop without TextField', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;

    String? submittedAnswer;
    const question = QuizQuestion(
      id: 201,
      subjectCode: 'Japanese',
      subjectName: '일본어',
      questionType: 'listening',
      prompt: '일본어 음성을 듣고, 알맞은 한국어 뜻이 되도록 보기 블록을 끌어다 조합하세요.',
      ttsText: 'お疲れ様でした、また明日',
      wordBlocks: ['수고하셨습니다,', '내일', '또', '봐요', '어제', '굿즈를'],
      offlineAnswer: '수고하셨습니다, 내일 또 봐요',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 1280,
            height: 900,
            child: QuizPlayerCard(
              question: question,
              position: 1,
              total: 1,
              result: null,
              submitting: false,
              isOfflineMode: false,
              ttsService: NoopTtsService(),
              sttService: NoopSttService(),
              onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {
                submittedAnswer = userAnswer;
              },
              onNext: () async {},
              onSkip: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(TextField), findsNothing);
    expect(find.text('일본어 음성을 듣고, 알맞은 한국어 뜻이 되도록 보기 블록을 끌어다 조합하세요.'), findsOneWidget);
    expect(find.byKey(const Key('word_block_assembly_zone')), findsOneWidget);

    // Drag first token into assembly zone
    final firstChip = find.descendant(
      of: find.byKey(const Key('word_block_bank')),
      matching: find.text('수고하셨습니다,'),
    );
    final dropZone = find.byKey(const Key('word_block_assembly_zone'));
    await tester.drag(firstChip, tester.getCenter(dropZone) - tester.getCenter(firstChip));
    await tester.pumpAndSettle();

    // Tap remaining tokens in order
    for (final token in ['내일', '또', '봐요']) {
      final chip = find.descendant(
        of: find.byKey(const Key('word_block_bank')),
        matching: find.text(token),
      );
      await tester.tap(chip);
      await tester.pump();
    }

    await tester.tap(find.text('제출하기'));
    await tester.pump();
    expect(submittedAnswer, '수고하셨습니다, 내일 또 봐요');

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  test('EmbeddedLocalServer migrates 46-question v1.0.9 state to 58-question v1.0.10 preserving attempts', () async {
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final tempDir = await Directory.systemTemp.createTemp('hs_v110_mig_');
    final stateFile = File('${tempDir.path}${Platform.pathSeparator}local_study_state_v1.json');

    try {
      final rawSeed = await rootBundle.loadString('assets/seed_pack.json');
      final allSeeds = ((jsonDecode(rawSeed) as Map<String, dynamic>)['questions'] as List)
          .cast<Map<String, dynamic>>();
      final legacy46 = allSeeds.take(46).map((q) => Map<String, dynamic>.from(q)).toList();

      // Simulate pre-v1.0.10 short_answer row matching 同時視聴
      final douji = legacy46.firstWhere((q) => q['tts_text'] == '同時視聴');
      douji['question_type'] = 'short_answer';
      douji['prompt'] = '구버전 주관식 문제';
      douji.remove('word_blocks');

      await stateFile.writeAsString(
        jsonEncode({
          'version': '1.0.9',
          'questions': legacy46,
          'attempts': [
            {'question_id': douji['id'], 'subject_code': 'Japanese', 'is_correct': true, 'created_at': '2026-12-29T00:00:00Z'},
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
        expect(health.statusCode, 200);
        expect((jsonDecode(health.body) as Map)['version'], '1.0.10');

        final persisted = jsonDecode(await stateFile.readAsString()) as Map<String, dynamic>;
        expect(persisted['version'], '1.0.10');
        final qs = (persisted['questions'] as List).cast<Map<String, dynamic>>();
        expect(qs.length, 58);
        expect((persisted['attempts'] as List).length, 1);

        final upgradedDouji = qs.firstWhere((q) => q['tts_text'] == '同時視聴');
        expect(upgradedDouji['question_type'], 'word_blocks');
        expect(upgradedDouji['id'], douji['id']);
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
