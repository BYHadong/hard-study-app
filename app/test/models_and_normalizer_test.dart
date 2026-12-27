import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/models/api_models.dart';
import 'package:hard_study_app/services/offline_store.dart';
import 'package:hard_study_app/services/text_normalizer.dart';
import 'package:hard_study_app/widgets/subject_visuals.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TextNormalizer', () {
    test('converts katakana to hiragana and strips punctuation', () {
      expect(TextNormalizer.katakanaToHiragana('ホロライブ'), 'ほろらいぶ');
      expect(TextNormalizer.normalize('  ホロライブ！ '), 'ほろらいぶ');
    });

    test('passes speaking similarity via furigana_prompt for kanji/kana STT mismatch', () {
      final res = TextNormalizer.gradeOffline(
        questionType: 'speaking',
        answer: '配信お疲れ様でした',
        furiganaPrompt: 'はいしんおつかれさまでした',
        userInput: 'ハイシン オツカレサマデシタ！',
      );
      expect(res.isCorrect, isTrue);
      expect(res.score, greaterThanOrEqualTo(0.82));
    });

    test('grades mcq strictly and self_grade by rating', () {
      final mcqPass = TextNormalizer.gradeOffline(
        questionType: 'mcq',
        answer: 'Deadlock',
        userInput: 'deadlock',
      );
      expect(mcqPass.isCorrect, isTrue);

      final mcqFail = TextNormalizer.gradeOffline(
        questionType: 'mcq',
        answer: 'Deadlock',
        userInput: 'Livelock',
      );
      expect(mcqFail.isCorrect, isFalse);

      final selfGood = TextNormalizer.gradeOffline(
        questionType: 'self_grade',
        answer: 'F = ma',
        userInput: '',
        selfGrade: 'good',
      );
      expect(selfGood.isCorrect, isTrue);

      final selfAgain = TextNormalizer.gradeOffline(
        questionType: 'self_grade',
        answer: 'F = ma',
        userInput: '',
        selfGrade: 'again',
      );
      expect(selfAgain.isCorrect, isFalse);
    });
  });

  group('API models', () {
    test('parses QuizSubmitResult with history_reminder', () {
      final res = QuizSubmitResult.fromJson({
        'question_id': 7,
        'is_correct': false,
        'similarity_score': 0.45,
        'correct_answer': '受注生産',
        'explanation': '수주생산은 주문을 받은 뒤 생산하는 방식입니다.',
        'history_reminder': {
          'previous_attempts': 3,
          'previous_wrong_count': 2,
          'last_attempted_at': '2026-12-24T10:00:00Z',
          'days_since_last': 3,
          'message': '3일 전(2026-12-24)에도 풀었고, 이전에 총 2번 틀렸던 문제입니다!',
        },
        'next_review_at': '2026-12-28T10:00:00Z',
      });

      expect(res.questionId, 7);
      expect(res.isCorrect, isFalse);
      expect(res.historyReminder.previousWrongCount, 2);
      expect(res.historyReminder.message, contains('2번 틀렸던 문제'));
    });

    test('parses StatsSummary with by_subject and roast_message', () {
      final stats = StatsSummary.fromJson({
        'today_solved': 12,
        'today_correct': 9,
        'week_solved': 40,
        'week_accuracy': 0.75,
        'defended_count': 5,
        'today_skip_count': 1,
        'week_skip_count': 3,
        'total_skip_count': 7,
        'today_game_proceeded': 1,
        'today_game_cancelled': 2,
        'by_subject': {
          'Japanese': {'solved': 10, 'correct': 8, 'accuracy': 0.8},
        },
        'roast_level': 2,
        'roast_message': '도망친 기록은 다 남아 있습니다!',
      });

      expect(stats.todaySolved, 12);
      expect(stats.bySubject['Japanese']?.accuracy, 0.8);
      expect(stats.roastLevel, 2);
    });

    test('parses citation fields on QuizQuestion, QuizSubmitResult, and BatchGenerateResult', () {
      final q = QuizQuestion.fromJson({
        'id': 9,
        'subject_code': 'CS',
        'question_type': 'mcq',
        'prompt': 'HTTP 429의 의미는?',
        'verification_status': 'verified',
        'source_count': 2,
        'source_providers': ['MDN Web Docs', 'Wikipedia (EN)'],
      });
      expect(q.sourceCount, 2);
      expect(q.sourceProviders, ['MDN Web Docs', 'Wikipedia (EN)']);
      expect(q.offlineReferences, isEmpty);

      final sub = QuizSubmitResult.fromJson({
        'question_id': 9,
        'is_correct': true,
        'similarity_score': 1.0,
        'correct_answer': 'Too Many Requests',
        'explanation': '요청 제한 초과 응답 코드입니다.',
        'consensus_note': 'MDN과 Wikipedia 모두 요청 횟수 제한 초과 상태로 정의합니다.',
        'references': [
          {
            'provider': 'MDN Web Docs',
            'title': '429 Too Many Requests',
            'url': 'https://developer.mozilla.org/en-US/docs/Web/HTTP/Status/429',
            'snippet': 'The HTTP 429 response status code indicates too many requests.',
          },
          {
            'provider': 'Wikipedia (EN)',
            'title': 'List of HTTP status codes',
            'url': 'https://en.wikipedia.org/wiki/List_of_HTTP_status_codes',
            'snippet': '429 Too Many Requests: The user has sent too many requests.',
          },
        ],
        'history_reminder': {'previous_attempts': 0, 'previous_wrong_count': 0, 'message': '처음 풀어본 문제입니다.'},
        'next_review_at': '2026-12-30T00:00:00Z',
      });
      expect(sub.references.length, 2);
      expect(sub.consensusNote, contains('MDN'));

      final batch = BatchGenerateResult.fromJson({
        'ok': true,
        'model': 'gemma4:e4b',
        'candidates_checked': 5,
        'inserted': 3,
        'rejected_count': 2,
        'rejected_items': [
          {'topic': '가상 개념 XYZ', 'reason': '신뢰할 수 있는 복수 출처(2곳 이상)를 찾지 못해 출제에서 제외됨'},
        ],
      });
      expect(batch.candidatesChecked, 5);
      expect(batch.inserted, 3);
      expect(batch.rejectedCount, 2);
      expect(batch.rejectedItems.first.topic, '가상 개념 XYZ');
    });
  });

  group('OfflineStore', () {
    test('saves and loads quiz pack and computes local history reminder', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await OfflineStore.create();

      const q = QuizQuestion(
        id: 42,
        subjectCode: 'Japanese',
        subjectName: '일본어',
        questionType: 'mcq',
        prompt: '切り抜き의 뜻은?',
        choices: ['클립 편집본', '배송 지연', '수주생산', '알람'],
        offlineAnswer: '클립 편집본',
        offlineExplanation: '버튜버 방송 하이라이트 편집본을 의미합니다.',
      );

      await store.saveQuizPack([q]);
      expect(store.loadQuizPack().length, 1);
      expect(store.getQuizPackBytes(), greaterThan(0));

      final before = store.getLocalHistoryReminder(42);
      expect(before.previousAttempts, 0);

      await store.addQueuedAttempt(
        const QueuedAttempt(
          questionId: 42,
          userAnswer: '배송 지연',
          elapsedMs: 1200,
          isCorrect: false,
          attemptedAt: '2026-12-27T01:00:00Z',
        ),
      );
      final after = store.getLocalHistoryReminder(42);
      expect(after.previousAttempts, 1);
      expect(after.previousWrongCount, 1);
      expect(after.message, contains('1번 틀렸습니다'));
    });
  });

  group('Neural STT sanitization and diagram classifiers', () {
    test('sanitizeTranscriptForLanguage strips kana/kanji in en-US and keeps Japanese in ja-JP', () {
      expect(
        TextNormalizer.sanitizeTranscriptForLanguage('Hello こんにちは world 世界!', 'en-US'),
        'Hello world !',
      );
      expect(
        TextNormalizer.sanitizeTranscriptForLanguage('このグッズ、予約しました', 'ja-JP'),
        'このグッズ、予約しました',
      );
    });

    test('classifyCsTopic maps all 10 seeded CS prompts to 10 distinct topics and unmatched to none', () {
      final topics = {
        classifyCsTopic('운영체제에서 데드락(Deadlock)이 발생하기 위한 4가지 필요조건에 속하지 않는 것은?'),
        classifyCsTopic('프로세스와 스레드의 차이로 가장 올바른 설명은?'),
        classifyCsTopic('TCP 3-way handshake의 올바른 패킷 순서는?'),
        classifyCsTopic("HTTP 상태 코드 중 '클라이언트 요청이 문법적으로 잘못되었음'을 나타내는 코드는?"),
        classifyCsTopic("관계형 DB 트랜잭션의 ACID 속성 중 '트랜잭션이 전부 반영되거나 전혀 반영되지 않아야 함'을 뜻하는 것은?"),
        classifyCsTopic('SQLite나 MySQL InnoDB에서 기본 인덱스로 B+Tree를 널리 사용하는 가장 큰 이유는?'),
        classifyCsTopic('다음 평균 O(1) 탐색·삽입을 구현한 의사코드를 보고...\n```c\nint idx = hash(key) % capacity;\n```'),
        classifyCsTopic('다음 분할 정복 정렬 코드처럼...\n```python\nreturn merge(sort(a), sort(b))\n```'),
        classifyCsTopic('가상 메모리에서 페이지 폴트가 지나치게 많이 발생해 CPU가 실제 작업보다 페이지 교체에 시간을 다 쓰는 현상을 무엇이라 하나요?'),
        classifyCsTopic('[자가 채점] 가상 메모리에서 TLB(Translation Lookaside Buffer) 히트율이 높을 때 평균 메모리 접근 시간(EMAT)이 빨라지는 이유를 설명해 보세요.'),
      };
      expect(topics.contains(CsDiagramTopic.none), isFalse);
      expect(topics.length, 10);

      // Extra topics
      expect(classifyCsTopic('이진 탐색 시간 복잡도'), CsDiagramTopic.binarySearchArray);
      expect(classifyCsTopic('라운드 로빈 CPU 스케줄링'), CsDiagramTopic.cpuGanttSchedule);

      // Unmatched generic CS prompt must NEVER default to TLB
      expect(
        classifyCsTopic('컴파일러 어휘 분석기(Lexer)의 역할로 올바른 것은?', const ['computer_science', 'os']),
        CsDiagramTopic.none,
      );
    });

    test('classifyPhysicsTopic maps 7 distinct Physics/Quantum topics', () {
      final topics = {
        classifyPhysicsTopic('Bell 상태 |Φ⁺⟩ 얽힘 회로'),
        classifyPhysicsTopic('블로흐 구 중첩 상태'),
        classifyPhysicsTopic('패러데이 전자기 유도 법칙'),
        classifyPhysicsTopic('단진자 주기 유도'),
        classifyPhysicsTopic('두 물체 충돌 운동량 보존'),
        classifyPhysicsTopic('균일한 원판의 관성모멘트 유도'),
        classifyPhysicsTopic('특수상대성이론 시간 지연 광시계'),
      };
      expect(topics.length, 7);
    });
  });
}
