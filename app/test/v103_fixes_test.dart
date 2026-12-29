import 'dart:convert';
import 'dart:io' show Directory, File, HttpOverrides;
import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/screens/materials_tab.dart';
import 'package:hard_study_app/screens/stats_tab.dart';
import 'package:hard_study_app/screens/wrong_notes_tab.dart';
import 'package:hard_study_app/services/android_gate_bridge.dart';
import 'package:hard_study_app/services/api_client.dart';
import 'package:hard_study_app/services/app_controller.dart';
import 'package:hard_study_app/services/embedded_local_server.dart';
import 'package:hard_study_app/services/offline_store.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MaterialsTab pipeline_step_0..3 are clickable and switch inspector cleanly', (tester) async {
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

    for (var i = 0; i < 4; i++) {
      expect(find.byKey(Key('pipeline_step_$i')), findsOneWidget);
    }

    await tester.tap(find.byKey(const Key('pipeline_step_1')));
    await tester.pump();
    expect(find.textContaining('활성 모델:'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pipeline_step_2')));
    await tester.pump();
    expect(find.textContaining('독립 출처 교차 검증 API'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pipeline_step_3')));
    await tester.pump();
    expect(find.textContaining('할루시네이션 차단 · 자동 폐기 게이트'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('WrongNotesTab and StatsTab render zero Border/borderRadius assertions', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final mockClient = MockClient((req) async {
      if (req.url.path == '/api/wrong-notes') {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'question_id': 1,
                'subject_code': 'CS',
                'subject_name': '컴퓨터공학',
                'question_type': 'mcq',
                'prompt': '데드락 4대 조건이 아닌 것은?',
                'choices': ['상호 배제', '선점'],
                'correct_answer': '선점',
                'explanation': '비선점이 조건입니다.',
                'wrong_count': 2,
                'dont_know_count': 0,
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (req.url.path == '/api/stats/summary') {
        return http.Response(
          jsonEncode({
            'today_solved': 3,
            'today_correct': 2,
            'today_wrong': 1,
            'week_solved': 10,
            'week_accuracy': 70.0,
            'defended_count': 2,
            'today_skip_count': 0,
            'week_skip_count': 1,
            'total_skip_count': 1,
            'today_game_proceeded': 0,
            'today_game_cancelled': 1,
            'by_subject': {
              'CS': {'solved': 3, 'correct': 2, 'wrong': 1, 'accuracy': 0.67}
            },
            'roast_level': 0,
            'roast_message': '테스트 팩폭 메시지',
            'weekly_daily': List.generate(
              7,
              (i) => {'date': '2026-12-2${i + 1}', 'day_label': '월', 'solved': i, 'skipped': 0, 'dont_know': 0},
            ),
            'hourly_activity': List.filled(24, 1),
            'recent_logs': [
              {'time': '12:00', 'target': '컴퓨터공학', 'kind': 'solved', 'detail': '정답 통과'}
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{}', 200, headers: {'content-type': 'application/json'});
    });

    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://mock.local', client: mockClient),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );

    // Empty WrongNotesTab with top-aligned CTA
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: WrongNotesTab(controller: controller, onJumpToCommander: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('홈 · 미션 풀러 가기'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await controller.loadWrongNotes();
    await controller.loadStats();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: WrongNotesTab(controller: controller, onJumpToCommander: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('오답 주의 포인트'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: StatsTab(controller: controller)),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('EmbeddedLocalServer v1.0.3 supports full gate/check, silent_mode, game event, and stats logs', () async {
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final tmpDir = await Directory.systemTemp.createTemp('hard_study_v103_srv_');
    final storageFile = File('${tmpDir.path}${Directory.current.path.contains('\\') ? '\\' : '/'}state.json');
    final server = EmbeddedLocalServer(
      storagePath: storageFile.path,
      initialQuestions: [
        {
          'id': 1,
          'subject_code': 'English',
          'subject_name': '영어',
          'question_type': 'speaking',
          'prompt': 'Say hello',
          'answer': 'hello',
        },
        {
          'id': 2,
          'subject_code': 'English',
          'subject_name': '영어',
          'question_type': 'listening',
          'prompt': 'Listen hello',
          'answer': 'hello',
        },
        {
          'id': 3,
          'subject_code': 'CS',
          'subject_name': '컴퓨터공학',
          'question_type': 'mcq',
          'prompt': 'CS Q',
          'choices': ['A', 'B'],
          'answer': 'A',
        },
      ],
    );

    try {
      await server.start(preferredPort: 0);
      final gateResp = await http.get(Uri.parse('${server.baseUrl}/api/gate/check?target=youtube.com'));
      expect(gateResp.statusCode, 200);
      final gateJson = jsonDecode(gateResp.body) as Map<String, dynamic>;
      expect(gateJson['is_blocked_target'], isTrue);
      expect(gateJson['escalation_level'], 1);
      expect(gateJson['unlock_duration_minutes'], 15);
      expect(gateJson['today_summary'], isA<Map<String, dynamic>>());

      final api = ApiClient(baseUrl: server.baseUrl);
      final health = await http.get(Uri.parse('${server.baseUrl}/api/health'));
      expect((jsonDecode(health.body) as Map)['version'], '1.0.10');

      final silentQs = await api.getNextQuiz(count: 10, silentMode: true);
      expect(silentQs.map((q) => q.questionType), everyElement(isNot(anyOf('speaking', 'listening'))));

      await api.submitQuiz(questionId: 3, userAnswer: 'A');
      await api.recordGameEvent(exe: 'fczf.exe', action: 'cancelled');
      final stats = await api.getStatsSummary();
      expect(stats.weeklyDaily.length, 7);
      expect(stats.hourlyActivity.length, 24);
      expect(stats.recentLogs, isNotEmpty);
      expect(stats.todayGameCancelled, 1);
    } finally {
      HttpOverrides.global = prevOverrides;
      await server.stop();
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    }
  });
}
