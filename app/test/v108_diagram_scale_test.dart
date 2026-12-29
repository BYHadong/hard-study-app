import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/models/api_models.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:hard_study_app/widgets/quiz_player_card.dart';
import 'package:hard_study_app/widgets/subject_visuals.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('B+Tree CS and Physics diagrams occupy ~half-screen height across viewports', (tester) async {
    const btreeQ = QuizQuestion(
      id: 801,
      subjectCode: 'CS',
      subjectName: '컴퓨터공학',
      questionType: 'mcq',
      prompt: 'SQLite나 MySQL InnoDB에서 기본 인덱스로 B+Tree를 널리 사용하는 가장 큰 이유는?',
      choices: ['범위 검색 최적화', '무작위 쓰기 최소화'],
    );
    const physicsQ = QuizQuestion(
      id: 802,
      subjectCode: 'Physics',
      subjectName: '물리학',
      questionType: 'self_grade',
      prompt: 'Bell 상태 |Φ⁺⟩를 생성하는 양자 회로를 유도하세요.',
    );

    final expectations = [
      (size: const Size(1520, 920), minCs: 400.0),
      (size: const Size(1920, 1080), minCs: 470.0),
      (size: const Size(430, 860), minCs: 280.0),
    ];

    for (final exp in expectations) {
      tester.view.physicalSize = exp.size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: exp.size.width >= 960
                ? SizedBox(
                    width: exp.size.width,
                    height: exp.size.height,
                    child: QuizPlayerCard(
                      question: btreeQ,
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
                      question: btreeQ,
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
      final csBox = tester.getSize(find.byKey(const Key('cs_architecture_diagram')));
      expect(csBox.height, greaterThanOrEqualTo(exp.minCs), reason: 'CS height on ${exp.size}');
      expect(tester.takeException(), isNull);
    }

    // Physics on 1520x920
    tester.view.physicalSize = const Size(1520, 920);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 1520,
            height: 920,
            child: QuizPlayerCard(
              question: physicsQ,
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
    final physBox = tester.getSize(find.byKey(const Key('physics_quantum_diagram')));
    expect(physBox.height, greaterThanOrEqualTo(400.0));
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('all 12 CS and 7 Physics diagrams render with zero exceptions and zero spoilers across 3 viewports', (tester) async {
    const viewports = [Size(1520, 920), Size(430, 860), Size(800, 600)];

    // Spoiler title checks
    expect(csDiagramTitle(CsDiagramTopic.btreeHierarchy), isNot(contains('Range Scan')));
    expect(csDiagramTitle(CsDiagramTopic.arraySlotProbing), isNot(contains('해시')));
    expect(csDiagramTitle(CsDiagramTopic.divideAndConquerTree), isNot(contains('병합')));

    final physicsPrompts = [
      'Bell 상태 |Φ⁺⟩ 얽힘 회로',
      'Bloch 구 중첩 상태 |ψ⟩',
      '패러데이 전자기 유도 법칙',
      '단진자 조화 진동 주기',
      '원판 관성모멘트 유도',
      '특수상대성이론 시간 지연',
      '두 물체의 탄성 충돌 운동량 보존',
    ];

    for (final size in viewports) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      for (final topic in CsDiagramTopic.values) {
        if (topic == CsDiagramTopic.none) continue;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: CsArchitectureStrip(explicitTopic: topic),
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('cs_architecture_diagram')), findsOneWidget);
        if (topic == CsDiagramTopic.httpInspectorCard) {
          expect(find.textContaining('400'), findsNothing);
        }
        if (topic == CsDiagramTopic.dbTransactionLedger) {
          expect(find.textContaining('원자성'), findsNothing);
        }
        expect(tester.takeException(), isNull, reason: 'CS $topic failed at $size');
      }

      for (final prompt in physicsPrompts) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: QuantumCircuitCard(prompt: prompt),
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('physics_quantum_diagram')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Physics "$prompt" failed at $size');
      }
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
