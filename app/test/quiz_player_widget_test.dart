import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/models/api_models.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:hard_study_app/widgets/quiz_player_card.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  testWidgets('hides history_reminder before submit and shows it after submit', (tester) async {
    const question = QuizQuestion(
      id: 1,
      subjectCode: 'Japanese',
      subjectName: '일본어',
      questionType: 'mcq',
      prompt: '「推し」의 가장 알맞은 뜻은?',
      choices: ['최애', '배송', '수주', '정각'],
    );

    const submitResult = QuizSubmitResult(
      questionId: 1,
      isCorrect: true,
      similarityScore: 1.0,
      correctAnswer: '최애',
      explanation: '응원하는 최애 멤버를 뜻합니다.',
      historyReminder: HistoryReminder(
        previousAttempts: 2,
        previousWrongCount: 2,
        message: '이전에 총 2번 틀렸던 문제입니다!',
      ),
      nextReviewAt: '2026-12-30T00:00:00Z',
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
          position: 1,
          total: 3,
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
    );

    expect(find.byKey(const Key('history_reminder_card')), findsNothing);
    expect(find.textContaining('2번 틀렸던 문제'), findsNothing);

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
          position: 1,
          total: 3,
          result: submitResult,
          submitting: false,
          isOfflineMode: false,
          ttsService: NoopTtsService(),
          sttService: NoopSttService(),
          onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {},
          onNext: () async {},
          onSkip: () {},
        ),
      ),
    );

    expect(find.byKey(const Key('history_reminder_card')), findsOneWidget);
    expect(find.text('이전에 총 2번 틀렸던 문제입니다!'), findsOneWidget);
  });

  testWidgets('word_blocks assembles tapped chips and submits joined answer', (tester) async {
    String? submitted;
    const question = QuizQuestion(
      id: 2,
      subjectCode: 'English',
      subjectName: '영어',
      questionType: 'word_blocks',
      prompt: 'Reorder the sentence: 방송이 곧 시작됩니다.',
      wordBlocks: ['stream', 'starts', 'soon'],
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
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
    );

    await tester.tap(find.text('stream'));
    await tester.pump();
    await tester.tap(find.text('starts'));
    await tester.pump();
    await tester.tap(find.text('soon'));
    await tester.pump();
    await tester.tap(find.text('제출하기'));
    await tester.pump();

    expect(submitted, 'stream starts soon');
  });

  testWidgets('listening hides prompt transcript until answered and invokes TTS', (tester) async {
    final tts = NoopTtsService();
    const question = QuizQuestion(
      id: 3,
      subjectCode: 'Japanese',
      subjectName: '일본어',
      questionType: 'listening',
      prompt: '秘密のテキスト',
      ttsText: '秘密のテキスト',
      ttsLang: 'ja-JP',
      choices: ['비밀 텍스트', '배송 안내'],
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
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
    );

    expect(find.text('秘密のテキスト'), findsNothing);
    await tester.tap(find.text('음성 재생 / 다시 듣기'));
    await tester.pump();
    expect(tts.spoken.length, 1);
    expect(tts.spoken.first.text, '秘密のテキスト');
  });

  testWidgets('self_grade reveals solution then submits selected rating', (tester) async {
    String? grade;
    const question = QuizQuestion(
      id: 4,
      subjectCode: 'Physics',
      subjectName: '물리학',
      questionType: 'self_grade',
      prompt: '단진자의 주기를 유도하시오.',
      isSelfGraded: true,
      selfGradeSolution: 'T = 2π√(L/g)',
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
          position: 1,
          total: 1,
          result: null,
          submitting: false,
          isOfflineMode: false,
          ttsService: NoopTtsService(),
          sttService: NoopSttService(),
          onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {
            grade = selfGrade;
          },
          onNext: () async {},
          onSkip: () {},
        ),
      ),
    );

    expect(find.text('T = 2π√(L/g)'), findsNothing);
    await tester.tap(find.text('정답 및 해설 보기'));
    await tester.pump();
    expect(find.text('T = 2π√(L/g)'), findsOneWidget);

    await tester.tap(find.text('맞음'));
    await tester.pump();
    expect(grade, 'good');
  });

  testWidgets('hint button reveals non-spoiler hint on CS question without showing answer', (tester) async {
    const question = QuizQuestion(
      id: 5,
      subjectCode: 'CS',
      subjectName: '컴퓨터공학',
      questionType: 'mcq',
      prompt: '이진 탐색(Binary Search)의 시간 복잡도는?',
      choices: ['O(1)', 'O(log n)', 'O(n)', 'O(n^2)'],
      hint: '매 비교마다 탐색 범위를 절반으로 줄여 나갑니다.',
      offlineAnswer: 'O(log n)',
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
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
    );

    expect(find.byKey(const Key('quiz_hint_box')), findsNothing);
    expect(find.byKey(const Key('toggle_hint_button')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('toggle_hint_button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('toggle_hint_button')));
    await tester.pump();
    expect(find.byKey(const Key('quiz_hint_box')), findsOneWidget);
    expect(find.text('매 비교마다 탐색 범위를 절반으로 줄여 나갑니다.'), findsOneWidget);
  });

  testWidgets('word_blocks renders per-block kanji furigana and ignores full-sentence furiganaPrompt spoiler', (tester) async {
    const question = QuizQuestion(
      id: 6,
      subjectCode: 'Japanese',
      subjectName: '일본어',
      questionType: 'word_blocks',
      prompt: '방금 올라온 키리누키 정말 웃겼어',
      furiganaPrompt: 'さっきあがったきりぬきめっちゃわらった',
      wordBlocks: ['さっき', '上がった', '切り抜き', '笑った'],
      wordBlockReadings: {
        '上がった': 'あがった',
        '切り抜き': 'きりぬき',
        '笑った': 'わらった',
      },
      hint: '첫 블록은 방금을 뜻하는 부사입니다.',
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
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
    );

    // Full-sentence furigana_prompt must NEVER be shown on word_blocks
    expect(find.text('さっきあがったきりぬきめっちゃわらった'), findsNothing);
    // Per-block furigana readings default ON for Japanese
    expect(find.text('あがった'), findsOneWidget);
    expect(find.text('きりぬき'), findsOneWidget);
    expect(find.text('わらった'), findsOneWidget);

    // Toggle OFF hides readings
    await tester.tap(find.byKey(const Key('toggle_block_furigana_button')));
    await tester.pump();
    expect(find.text('きりぬき'), findsNothing);
  });

  testWidgets('hides reference titles/snippets before submit and shows verified_references_card after submit', (tester) async {
    const question = QuizQuestion(
      id: 10,
      subjectCode: 'CS',
      subjectName: '컴퓨터공학',
      questionType: 'mcq',
      prompt: 'TCP 3-way handshake 순서는?',
      choices: ['SYN -> SYN-ACK -> ACK', 'ACK -> SYN -> FIN'],
      verificationStatus: 'verified',
      sourceCount: 2,
      sourceProviders: ['Wikipedia (EN)', 'MDN Web Docs'],
    );

    const submitResult = QuizSubmitResult(
      questionId: 10,
      isCorrect: true,
      similarityScore: 1.0,
      correctAnswer: 'SYN -> SYN-ACK -> ACK',
      explanation: '연결 수립 시 세 단계를 거칩니다.',
      historyReminder: HistoryReminder(
        previousAttempts: 0,
        previousWrongCount: 0,
        message: '처음 풀어본 문제입니다.',
      ),
      nextReviewAt: '2026-12-30T00:00:00Z',
      consensusNote: '두 출처 모두 SYN, SYN-ACK, ACK 순서를 일치하게 설명합니다.',
      references: [
        SourceReference(
          provider: 'Wikipedia (EN)',
          title: 'Transmission Control Protocol',
          url: 'https://en.wikipedia.org/wiki/Transmission_Control_Protocol',
          snippet: 'TCP uses a three-way handshake: SYN, SYN-ACK, ACK.',
        ),
        SourceReference(
          provider: 'MDN Web Docs',
          title: 'TCP',
          url: 'https://developer.mozilla.org/en-US/docs/Glossary/TCP',
          snippet: 'A connection is established via a three-way handshake.',
        ),
      ],
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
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
    );

    // While solving: trust badge visible, titles/snippets hidden
    expect(find.byKey(const Key('verification_trust_badge')), findsOneWidget);
    expect(find.textContaining('출처 2곳'), findsOneWidget);
    expect(find.byKey(const Key('verified_references_card')), findsNothing);
    expect(find.textContaining('Transmission Control Protocol'), findsNothing);

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: question,
          position: 1,
          total: 1,
          result: submitResult,
          submitting: false,
          isOfflineMode: false,
          ttsService: NoopTtsService(),
          sttService: NoopSttService(),
          onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {},
          onNext: () async {},
          onSkip: () {},
        ),
      ),
    );

    // After submit: full consensus note & references visible
    expect(find.byKey(const Key('verified_references_card')), findsOneWidget);
    expect(find.textContaining('두 출처 모두 SYN'), findsOneWidget);
    expect(find.textContaining('Transmission Control Protocol'), findsOneWidget);
    expect(find.text('원문 열기'), findsNWidgets(2));
  });

  testWidgets('renders CS code viewer, Physics quantum circuit & symbol palette, and 3-source badge', (tester) async {
    const csQ = QuizQuestion(
      id: 20,
      subjectCode: 'CS',
      subjectName: '컴퓨터공학',
      questionType: 'mcq',
      prompt: '다음 이진 탐색 코드의 시간 복잡도는?\n```python\nfor i in range(n):\n    print(i)\n```',
      choices: ['O(1)', 'O(n)'],
      sourceCount: 3,
      independentSourceCount: 3,
      sourceProviders: ['Wikipedia (EN)', 'MDN Web Docs', 'OpenAlex'],
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: csQ,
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
    );

    expect(find.byKey(const Key('cs_architecture_diagram')), findsOneWidget);
    expect(find.textContaining('독립 출처 3곳'), findsOneWidget);
    expect(find.textContaining('for i in range(n):'), findsOneWidget);

    const quantumQ = QuizQuestion(
      id: 21,
      subjectCode: 'Physics',
      subjectName: '물리학',
      questionType: 'self_grade',
      prompt: '하다마드 + CNOT으로 생성되는 Bell 상태 |Φ⁺⟩를 구하시오.',
      isSelfGraded: true,
      selfGradeSolution: '|Φ⁺⟩ = (|00⟩ + |11⟩) / √2',
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: quantumQ,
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
    );

    expect(find.byKey(const Key('physics_quantum_diagram')), findsOneWidget);
    expect(find.byKey(const Key('math_symbol_palette')), findsOneWidget);
  });

  testWidgets('ImeSafeTextField avoids maxLines: 1 singleLineFormatter and preserves Japanese Hiragana IME composition', (tester) async {
    var submitCount = 0;
    const jpShort = QuizQuestion(
      id: 30,
      subjectCode: 'Japanese',
      subjectName: '일본어',
      questionType: 'short_answer',
      prompt: '일본어로 입력하세요: 이 굿즈',
    );

    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: jpShort,
          position: 1,
          total: 1,
          result: null,
          submitting: false,
          isOfflineMode: false,
          ttsService: NoopTtsService(),
          sttService: NoopSttService(),
          onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {
            submitCount++;
          },
          onNext: () async {},
          onSkip: () {},
        ),
      ),
    );

    final fieldFinder = find.byType(TextField);
    expect(fieldFinder, findsOneWidget);
    final field = tester.widget<TextField>(fieldFinder);
    expect(field.maxLines, isNot(1));
    expect(field.maxLines, greaterThanOrEqualTo(2));
    expect(field.inputFormatters, isEmpty);

    // Simulate progressive MS-IME Hiragana composition without duplication or premature submit
    final controller = field.controller!;
    controller.value = const TextEditingValue(
      text: 'こ',
      selection: TextSelection.collapsed(offset: 1),
      composing: TextRange(start: 0, end: 1),
    );
    await tester.pump();
    expect(controller.text, 'こ');
    expect(submitCount, 0);

    controller.value = const TextEditingValue(
      text: 'この',
      selection: TextSelection.collapsed(offset: 2),
      composing: TextRange(start: 0, end: 2),
    );
    await tester.pump();
    expect(controller.text, 'この');
    expect(submitCount, 0);

    controller.value = const TextEditingValue(
      text: 'このぐっず',
      selection: TextSelection.collapsed(offset: 5),
      composing: TextRange(start: 0, end: 5),
    );
    await tester.pump();
    expect(controller.text, 'このぐっず');
    expect(submitCount, 0);

    // Verify speaking TextField also avoids maxLines: 1
    const jpSpeaking = QuizQuestion(
      id: 31,
      subjectCode: 'Japanese',
      subjectName: '일본어',
      questionType: 'speaking',
      prompt: '말해보세요: このグッズ',
      ttsText: 'このグッズ',
      ttsLang: 'ja-JP',
    );
    await tester.pumpWidget(
      _wrap(
        QuizPlayerCard(
          question: jpSpeaking,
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
    );
    final speakingField = tester.widget<TextField>(find.byType(TextField));
    expect(speakingField.maxLines, isNot(1));
    expect(speakingField.inputFormatters, isEmpty);
  });
}
