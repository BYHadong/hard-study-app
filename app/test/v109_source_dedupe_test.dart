import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/services/embedded_local_server.dart';
import 'package:http/http.dart' as http;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('canonicalSourceFamily unifies EN/KO/JA Wikipedia and Wikidata into wikipedia', () {
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('https://en.wikipedia.org/wiki/B%2B_tree', 'Wikipedia (EN)'),
      'wikipedia',
    );
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('https://ko.wikipedia.org/wiki/%EB%8D%B0%EB%93%9C%EB%9D%BD', 'Wikipedia (KO)'),
      'wikipedia',
    );
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('https://ja.wikipedia.org/wiki/%E5%8F%97%E6%B3%A8', 'Wikipedia (JA)'),
      'wikipedia',
    );
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('https://www.wikidata.org/wiki/Q12345', 'Wikidata'),
      'wikipedia',
    );
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('https://wikidata.org/wiki/Q42'),
      'wikipedia',
    );
    expect(EmbeddedLocalServer.canonicalSourceFamily('', 'Wikidata'), 'wikipedia');
    expect(EmbeddedLocalServer.canonicalSourceFamily('', 'Wikipedia (EN)'), 'wikipedia');
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('https://ja.wiktionary.org/wiki/foo', 'Wiktionary (JA)'),
      'wiktionary',
    );
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('https://doi.org/10.1145/12345', 'Crossref'),
      'crossref.org',
    );
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('https://datatracker.ietf.org/doc/html/rfc9110', 'IETF'),
      'ietf.org',
    );
    expect(
      EmbeddedLocalServer.canonicalSourceFamily('local://material/1', '내 등록 교재'),
      'user_material',
    );
  });

  test('dedupeReferencesByFamily collapses Wikidata + Wikipedia to 1 and prefers Wikipedia', () {
    final result = EmbeddedLocalServer.dedupeReferencesByFamily([
      {
        'provider': 'Wikidata',
        'title': 'Q11857',
        'url': 'https://www.wikidata.org/wiki/Q11857',
        'snippet': 'structured entry',
      },
      {
        'provider': 'Wikipedia (EN)',
        'title': 'B+ tree',
        'url': 'https://en.wikipedia.org/wiki/B%2B_tree',
        'snippet': 'human-readable article',
      },
      {
        'provider': 'SQLite Docs',
        'title': 'B-Tree Overview',
        'url': 'https://www.sqlite.org/btree.html',
        'snippet': 'official docs',
      },
    ]);

    expect(result.families, ['wikipedia', 'sqlite.org']);
    expect(result.references.length, 2);
    expect(result.references.first['provider'], 'Wikipedia (EN)');
    expect(result.references.first['url'], contains('en.wikipedia.org'));
    expect(result.references.last['provider'], 'SQLite Docs');
  });

  test('all 58 questions in assets/seed_pack.json have >= 3 distinct families and zero wikidata.org', () async {
    final raw = await rootBundle.loadString('assets/seed_pack.json');
    expect(raw.toLowerCase(), isNot(contains('wikidata.org')));

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final questions = (decoded['questions'] as List).cast<Map<String, dynamic>>();
    expect(questions.length, 58);

    for (final q in questions) {
      final refs = (q['references'] as List)
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
      final deduped = EmbeddedLocalServer.dedupeReferencesByFamily(refs);
      expect(
        deduped.families.length,
        greaterThanOrEqualTo(3),
        reason: 'Question ${q['id']} has < 3 independent families: ${deduped.families}',
      );
      expect(q['independent_source_count'], deduped.families.length);
      expect(q['source_count'], refs.length);
      expect((q['source_providers'] as List).length, refs.length);
    }
  });

  test('in-place migration preserves attempts, upgrades B+Tree seed to 3 independent sources, and excludes 2-family AI question', () async {
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final tempDir = await Directory.systemTemp.createTemp('hs_v109_mig_');
    final stateFile = File('${tempDir.path}${Platform.pathSeparator}local_study_state_v1.json');

    try {
      final legacyState = {
        'version': '1.0.8',
        'questions': [
          {
            'id': 32,
            'subject_code': 'CS',
            'subject_name': '컴퓨터공학',
            'question_type': 'mcq',
            'prompt': 'SQLite나 MySQL InnoDB에서 기본 인덱스로 B+Tree를 널리 사용하는 가장 큰 이유는?',
            'choices': ['범위 검색 최적화', '무작위 쓰기 최소화'],
            'answer': '범위 검색 최적화',
            'explanation': 'legacy explanation',
            'tags': ['cs', 'database'],
            'verification_status': 'verified',
            'references': [
              {'provider': 'Wikipedia (EN)', 'title': 'B+ tree', 'url': 'https://en.wikipedia.org/wiki/B%2B_tree'},
              {'provider': 'Wikidata', 'title': 'Q11857', 'url': 'https://www.wikidata.org/wiki/Q11857'},
              {'provider': 'SQLite Docs', 'title': 'B-Tree', 'url': 'https://www.sqlite.org/btree.html'},
            ],
          },
          {
            'id': 999,
            'subject_code': 'CS',
            'subject_name': '컴퓨터공학',
            'question_type': 'mcq',
            'prompt': 'AI 생성 중복 출처 테스트 문항',
            'choices': ['A', 'B'],
            'answer': 'A',
            'explanation': 'ai test',
            'tags': ['cs', 'ai_verified'],
            'verification_status': 'verified',
            'references': [
              {'provider': 'Wikipedia (EN)', 'title': 'Test', 'url': 'https://en.wikipedia.org/wiki/Test'},
              {'provider': 'Wikidata', 'title': 'Q1', 'url': 'https://www.wikidata.org/wiki/Q1'},
              {'provider': 'OpenAlex', 'title': 'Paper', 'url': 'https://openalex.org/W1'},
            ],
          },
        ],
        'attempts': [
          {
            'question_id': 32,
            'subject_code': 'CS',
            'is_correct': true,
            'created_at': '2026-12-28T10:00:00Z',
          },
        ],
        'skips': <Map<String, dynamic>>[],
        'game_events': <Map<String, dynamic>>[],
        'materials': <Map<String, dynamic>>[],
        'unlocks': <String, dynamic>{},
        'sm2': <String, dynamic>{},
      };
      await stateFile.writeAsString(jsonEncode(legacyState), encoding: utf8);

      final server = EmbeddedLocalServer(
        storagePath: stateFile.path,
        enableWhisperWarmup: false,
      );
      await server.start(preferredPort: 0);
      try {
        final health = await http.get(Uri.parse('${server.baseUrl}/api/health'));
        expect(health.statusCode, 200);
        expect((jsonDecode(health.body) as Map)['version'], '1.0.10');

        final nextRes = await http.get(Uri.parse('${server.baseUrl}/api/quiz/next?count=10'));
        expect(nextRes.statusCode, 200);
        final nextList = ((jsonDecode(nextRes.body) as Map)['questions'] as List)
            .cast<Map<String, dynamic>>();
        expect(nextList.length, 1);
        expect(nextList.first['id'], 32);
        expect(nextList.first['independent_source_count'], 3);
        expect(nextList.first['source_providers'], contains('MySQL Reference Manual'));
        expect(nextList.first['source_providers'], isNot(contains('Wikidata')));

        final persisted = jsonDecode(await stateFile.readAsString()) as Map<String, dynamic>;
        expect(persisted['version'], '1.0.10');
        expect((persisted['attempts'] as List).length, 1);
        final storedQs = (persisted['questions'] as List).cast<Map<String, dynamic>>();
        final aiQ = storedQs.firstWhere((q) => q['id'] == 999);
        expect(aiQ['independent_source_count'], 2);
        expect(aiQ['verification_status'], 'rejected_insufficient_sources');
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
