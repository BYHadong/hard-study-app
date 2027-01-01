import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../models/api_models.dart';
import '../models/presets.dart';
import 'edge_neural_tts.dart';
import 'gpu_model_recommender.dart';
import 'text_normalizer.dart';
import 'windows_native_stt.dart';
import 'windows_system_bridge.dart';

class EmbeddedLocalServer {
  final String? storagePath;
  final List<Map<String, dynamic>>? initialQuestions;
  final bool enableWhisperWarmup;
  HttpServer? _server;
  int _port = 0;

  Map<String, dynamic> _state = {};
  final Random _rng = Random();

  // STT session state (memoized per session so concurrent polls never transcribe twice)
  final WindowsSystemBridge _windowsBridge = const WindowsSystemBridge();
  int _sttSessionId = 0;
  String _sttLang = 'ja-JP';
  bool _sttTranscribing = false;
  Map<String, dynamic>? _sttFinalizedResult;
  int _sttFinalizedSessionId = -1;

  EmbeddedLocalServer({
    this.storagePath,
    this.initialQuestions,
    this.enableWhisperWarmup = true,
  });

  bool get isRunning => _server != null;
  int get port => _port;
  String get baseUrl => 'http://127.0.0.1:$_port';

  String _resolveStoragePath() {
    if (storagePath != null && storagePath!.isNotEmpty) return storagePath!;
    final localAppData = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    return '$localAppData${Platform.pathSeparator}HardStudyApp${Platform.pathSeparator}local_study_state_v1.json';
  }

  Future<bool> start({int preferredPort = 8765}) async {
    if (_server != null) return true;
    await _loadOrSeedState();

    // Try 0.0.0.0:preferredPort first (so Chrome extension & LAN Android can connect too),
    // then fall back to 127.0.0.1:0 if occupied.
    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, preferredPort, shared: false);
    } catch (_) {
      try {
        _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0, shared: false);
      } catch (_) {
        return false;
      }
    }
    _port = _server!.port;
    _server!.listen(_handleRequest, onError: (_) {});
    if (enableWhisperWarmup && Platform.isWindows) {
      unawaited(WindowsNativeWhisperStt.instance.warmupInBackground());
    }
    return true;
  }

  Future<void> stop() async {
    final s = _server;
    _server = null;
    _port = 0;
    if (s != null) {
      await s.close(force: true);
    }
  }

  Future<void> _loadOrSeedState() async {
    Map<String, Map<String, dynamic>> seedByPrompt = const {};
    Map<String, Map<String, dynamic>> seedByTts = const {};
    List<Map<String, dynamic>> seedQuestions = const [];
    try {
      final rawSeed = await rootBundle.loadString('assets/seed_pack.json');
      final decodedSeed = jsonDecode(rawSeed) as Map<String, dynamic>;
      final list = decodedSeed['questions'] as List? ?? const [];
      seedQuestions = list.whereType<Map<String, dynamic>>().toList();
      final byPrompt = <String, Map<String, dynamic>>{};
      final byTts = <String, Map<String, dynamic>>{};
      for (final sq in seedQuestions) {
        final p = (sq['prompt'] as String? ?? '').trim();
        if (p.isNotEmpty) byPrompt[p] = sq;
        final t = (sq['tts_text'] as String? ?? '').trim();
        final subj = (sq['subject_code'] as String? ?? '').trim();
        if (t.isNotEmpty) {
          byTts[t] = sq;
          if (subj.isNotEmpty) byTts['$subj::$t'] = sq;
        }
      }
      seedByPrompt = byPrompt;
      seedByTts = byTts;
    } catch (_) {}

    final file = File(_resolveStoragePath());
    if (await file.exists()) {
      try {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        if (decoded['questions'] is List && (decoded['questions'] as List).isNotEmpty) {
          _state = decoded;
          _ensureDefaultKeys();
          _state['version'] = '1.1.0';
          _migrateQuestionsInPlace(seedQuestions: seedQuestions, seedByPrompt: seedByPrompt, seedByTts: seedByTts);
          await _persist();
          return;
        }
      } catch (_) {}
    }

    var questions = initialQuestions != null
        ? initialQuestions!.map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];
    if (questions.isEmpty && seedQuestions.isNotEmpty) {
      questions = seedQuestions.map((e) => Map<String, dynamic>.from(e)).toList();
    }

    _state = {
      'version': '1.1.0',
      'questions': questions,
      'materials': _defaultMaterials(),
      'attempts': <Map<String, dynamic>>[],
      'skips': <Map<String, dynamic>>[],
      'game_events': <Map<String, dynamic>>[],
      'unlocks': <String, dynamic>{},
      'sm2': <String, dynamic>{},
      'settings': const AppSettingsModel().toJson(),
      'next_material_id': 5,
      'next_question_id': questions.isEmpty
          ? 100
          : (questions.map((q) => (q['id'] as num?)?.toInt() ?? 0).reduce(max) + 1),
    };
    _migrateQuestionsInPlace(seedQuestions: seedQuestions, seedByPrompt: seedByPrompt, seedByTts: seedByTts);
    await _persist();
  }

  void _migrateQuestionsInPlace({
    required List<Map<String, dynamic>> seedQuestions,
    required Map<String, Map<String, dynamic>> seedByPrompt,
    required Map<String, Map<String, dynamic>> seedByTts,
  }) {
    final questions = (_state['questions'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final matchedSeedPrompts = <String>{};
    final matchedSeedTts = <String>{};
    for (final q in questions) {
      final tags = (q['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [];
      final isAiVerified = tags.contains('ai_verified');
      if (!isAiVerified) {
        final promptKey = (q['prompt'] as String? ?? '').trim();
        final ttsKey = (q['tts_text'] as String? ?? '').trim();
        final subj = (q['subject_code'] as String? ?? '').trim();
        final seed = (ttsKey.isNotEmpty ? seedByTts['$subj::$ttsKey'] : null) ??
            (ttsKey.isNotEmpty ? seedByTts[ttsKey] : null) ??
            seedByPrompt[promptKey];
        if (seed != null) {
          final sp = (seed['prompt'] as String? ?? '').trim();
          final st = (seed['tts_text'] as String? ?? '').trim();
          if (sp.isNotEmpty) matchedSeedPrompts.add(sp);
          if (st.isNotEmpty) matchedSeedTts.add('$subj::$st');
          for (final field in const [
            'subject_code',
            'subject_name',
            'language_part',
            'tags',
            'question_type',
            'prompt',
            'furigana_prompt',
            'hint',
            'choices',
            'word_blocks',
            'word_block_readings',
            'answer',
            'explanation',
            'consensus_note',
          ]) {
            if (seed.containsKey(field)) {
              q[field] = seed[field];
            } else {
              q.remove(field);
            }
          }
          if (seed['references'] is List) {
            q['references'] = (seed['references'] as List)
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .toList();
            q['verification_status'] = 'verified';
          }
        }
      }

      final rawRefs = q['references'];
      if (rawRefs is List) {
        final refMaps = rawRefs
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();
        final deduped = dedupeReferencesByFamily(refMaps);
        q['references'] = deduped.references;
        q['source_providers'] = deduped.references
            .map((r) => (r['provider'] as String? ?? '').trim())
            .where((s) => s.isNotEmpty)
            .toList();
        q['source_count'] = deduped.references.length;
        q['independent_source_count'] = deduped.families.length;
        if (deduped.families.length < 3) {
          q['verification_status'] = 'rejected_insufficient_sources';
        } else {
          q['verification_status'] = 'verified';
        }
      }
    }

    if (questions.length >= 20) {
      var nextId = questions.isEmpty
          ? 100
          : (questions.map((q) => (q['id'] as num?)?.toInt() ?? 0).reduce(max) + 1);
      final usedIds = questions.map((q) => (q['id'] as num?)?.toInt() ?? -1).toSet();
      final allSeeds = seedQuestions;
      for (final sq in allSeeds) {
        final sp = (sq['prompt'] as String? ?? '').trim();
        final st = (sq['tts_text'] as String? ?? '').trim();
        final subj = (sq['subject_code'] as String? ?? '').trim();
        final alreadyPresent = st.isNotEmpty
            ? matchedSeedTts.contains('$subj::$st')
            : matchedSeedPrompts.contains(sp);
        if (alreadyPresent) continue;
        final copy = Map<String, dynamic>.from(sq);
        final preferredId = (copy['id'] as num?)?.toInt();
        if (preferredId == null || usedIds.contains(preferredId)) {
          copy['id'] = nextId++;
        }
        usedIds.add((copy['id'] as num).toInt());
        questions.add(copy);
        if (sp.isNotEmpty) matchedSeedPrompts.add(sp);
        if (st.isNotEmpty) matchedSeedTts.add('$subj::$st');
      }
      _state['next_question_id'] = nextId;
    }

    _state['questions'] = questions;
  }

  void _ensureDefaultKeys() {
    _state.putIfAbsent('questions', () => <Map<String, dynamic>>[]);
    _state.putIfAbsent('materials', () => _defaultMaterials());
    _state.putIfAbsent('attempts', () => <Map<String, dynamic>>[]);
    _state.putIfAbsent('skips', () => <Map<String, dynamic>>[]);
    _state.putIfAbsent('game_events', () => <Map<String, dynamic>>[]);
    _state.putIfAbsent('unlocks', () => <String, dynamic>{});
    _state.putIfAbsent('sm2', () => <String, dynamic>{});
    _state.putIfAbsent('settings', () => const AppSettingsModel().toJson());
  }

  List<Map<String, dynamic>> _defaultMaterials() => [
        {
          'id': 1,
          'subject_code': 'CS',
          'title': '운영체제 핵심 정리 — 프로세스·스레드·데드락',
          'source_type': 'note',
          'content': '교착상태 4대 조건: 상호배제, 점유대기, 비선점, 환형대기. 가상 메모리 페이지 교체 알고리즘과 TLB 히트율.',
          'created_at': DateTime.now().toIso8601String(),
        },
        {
          'id': 2,
          'subject_code': 'Physics',
          'title': '양자역학 & 양자컴퓨팅 기초 노트',
          'source_type': 'note',
          'content': '큐비트 중첩 |ψ⟩ = α|0⟩ + β|1⟩, Hadamard 게이트, CNOT과 벨 상태 얽힘, 하이젠베르크 불확정성 원리.',
          'created_at': DateTime.now().toIso8601String(),
        },
        {
          'id': 3,
          'subject_code': 'Japanese',
          'title': '버튜버 · 굿즈 통판 실전 표현 모음',
          'source_type': 'note',
          'content': '受注生産(수주생산), 再販(재판), 推し活(최애 활동), 配信お疲れ様(방송 수고했어), 切り抜き(클립).',
          'created_at': DateTime.now().toIso8601String(),
        },
        {
          'id': 4,
          'subject_code': 'English',
          'title': '글로벌 개발 협업 · 일상 스피킹 표현',
          'source_type': 'note',
          'content': 'Could you drop the repro steps? / I pushed a hotfix to main. / Let me double-check the edge case.',
          'created_at': DateTime.now().toIso8601String(),
        },
        {
          'id': 5,
          'subject_code': 'Quantum',
          'title': '양자컴퓨팅 핵심 노트 — 큐비트·양자 게이트·알고리즘',
          'source_type': 'note',
          'content': '큐비트 중첩 |ψ⟩ = α|0⟩ + β|1⟩, 파울리 X/Y/Z 및 Hadamard 게이트, 벨 상태 얽힘, 복제 불가능 정리, 그로버 탐색 O(√N), 쇼어 알고리즘(QFT), 결어긋남과 양자 오류 정정(QEC).',
          'created_at': DateTime.now().toIso8601String(),
        },
      ];

  Future<void> _persist() async {
    try {
      final file = File(_resolveStoragePath());
      if (!await file.parent.exists()) {
        await file.parent.create(recursive: true);
      }
      await file.writeAsString(jsonEncode(_state), flush: true);
    } catch (_) {}
  }

  void _setCors(HttpResponse res) {
    res.headers.set('Access-Control-Allow-Origin', '*');
    res.headers.set('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
    res.headers.set('Access-Control-Allow-Headers', 'Content-Type, Accept, Authorization');
  }

  Future<void> _sendJson(HttpResponse res, int statusCode, Object body) async {
    _setCors(res);
    res.statusCode = statusCode;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(body));
    await res.close();
  }

  Future<Map<String, dynamic>> _readJsonBody(HttpRequest req) async {
    final text = await utf8.decoder.bind(req).join();
    if (text.trim().isEmpty) return {};
    return jsonDecode(text) as Map<String, dynamic>;
  }

  Future<OllamaStatus> _probeOllama({bool refreshHardware = false}) async {
    final settings = _state['settings'] as Map<String, dynamic>? ?? const {};
    final model = settings['ollama_model'] as String? ?? 'gemma4:e4b';
    final gpu = await GpuModelRecommender.detectWindowsGpuHardware(forceRefresh: refreshHardware);
    var installed = false;
    try {
      final localAppData = Platform.environment['LOCALAPPDATA'] ?? '';
      if (localAppData.isNotEmpty) {
        final exe = File('$localAppData\\Programs\\Ollama\\ollama.exe');
        installed = await exe.exists();
      }
      if (!installed) {
        final res = await Process.run('where.exe', ['ollama']);
        installed = res.exitCode == 0;
      }
    } catch (_) {}

    var available = false;
    var models = <String>[];
    try {
      final resp = await http
          .get(Uri.parse('http://127.0.0.1:11434/api/tags'))
          .timeout(const Duration(seconds: 2));
      if (resp.statusCode == 200) {
        available = true;
        installed = true;
        final data = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
        final rawModels = data['models'] as List? ?? const [];
        models = rawModels
            .whereType<Map<String, dynamic>>()
            .map((m) => m['name'] as String? ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
      }
    } catch (_) {}

    final recs = GpuModelRecommender.classifyAndRecommend(
      gpu: gpu,
      installedModels: models,
      activeModel: model,
    );

    return OllamaStatus(
      ollamaInstalled: installed,
      ollamaAvailable: available,
      ollamaModel: model,
      installedModels: models,
      ollamaModelPulled: OllamaStatus.modelListContains(models, model),
      gpuInfo: gpu,
      recommendations: recs,
    );
  }

  static String stripThinkingBlocks(String raw) {
    var cleaned = raw.replaceAll(RegExp(r'<think>[\s\S]*?</think>', caseSensitive: false), '');
    final openIdx = cleaned.toLowerCase().indexOf('<think>');
    if (openIdx >= 0) {
      final afterBracket = cleaned.indexOf('[', openIdx);
      final afterBrace = cleaned.indexOf('{', openIdx);
      final jsonStart = (afterBracket >= 0 && afterBrace >= 0)
          ? min(afterBracket, afterBrace)
          : max(afterBracket, afterBrace);
      if (jsonStart >= 0) {
        cleaned = cleaned.substring(jsonStart);
      } else {
        cleaned = cleaned.substring(0, openIdx);
      }
    }
    return cleaned.trim();
  }

  static List<Map<String, dynamic>> _extractJsonCandidates(String raw) {
    final cleaned = stripThinkingBlocks(raw)
        .replaceAll(RegExp(r'^```(?:json)?\s*', multiLine: true), '')
        .replaceAll(RegExp(r'```\s*$', multiLine: true), '')
        .trim();
    try {
      final parsed = jsonDecode(cleaned);
      if (parsed is List) {
        return parsed.whereType<Map<String, dynamic>>().toList();
      }
      if (parsed is Map<String, dynamic>) {
        for (final key in ['questions', 'concepts', 'items', 'candidates']) {
          final v = parsed[key];
          if (v is List) return v.whereType<Map<String, dynamic>>().toList();
        }
        for (final v in parsed.values) {
          if (v is List) return v.whereType<Map<String, dynamic>>().toList();
        }
        return [parsed];
      }
    } catch (_) {
      final start = cleaned.indexOf('[');
      final end = cleaned.lastIndexOf(']');
      if (start >= 0 && end > start) {
        try {
          final parsed = jsonDecode(cleaned.substring(start, end + 1));
          if (parsed is List) return parsed.whereType<Map<String, dynamic>>().toList();
        } catch (_) {}
      }
    }
    return const [];
  }

  /// Collapses mirror / multi-language domains into one canonical source family.
  /// Both `*.wikipedia.org` and `*.wikidata.org` map to `'wikipedia'`.
  static String canonicalSourceFamily(String url, [String provider = '']) {
    final lowUrl = url.trim().toLowerCase();
    final lowProv = provider.trim().toLowerCase();
    if (lowUrl.startsWith('local://material') ||
        lowUrl.startsWith('material://') ||
        lowProv == '내 등록 교재') {
      return 'user_material';
    }
    var host = (Uri.tryParse(url.trim())?.host ?? '').toLowerCase();
    if (host.startsWith('www.')) {
      host = host.substring(4);
    }
    if (host.isEmpty) {
      if (lowProv.startsWith('wikipedia') || lowProv.startsWith('wikidata')) {
        return 'wikipedia';
      }
      if (lowProv.startsWith('wiktionary')) return 'wiktionary';
      if (lowProv.startsWith('crossref')) return 'crossref.org';
      if (lowProv.startsWith('ietf') || lowProv.startsWith('rfc')) return 'ietf.org';
      return lowProv.isNotEmpty ? lowProv : lowUrl;
    }
    if (host == 'wikipedia.org' || host.endsWith('.wikipedia.org')) return 'wikipedia';
    if (host == 'wikidata.org' || host.endsWith('.wikidata.org')) return 'wikipedia';
    if (host == 'wiktionary.org' || host.endsWith('.wiktionary.org')) return 'wiktionary';
    if (host == 'doi.org' ||
        host == 'dx.doi.org' ||
        host == 'crossref.org' ||
        host == 'api.crossref.org') {
      return 'crossref.org';
    }
    if (host == 'rfc-editor.org' || host == 'datatracker.ietf.org') return 'ietf.org';
    return host;
  }

  /// Deduplicates references so at most 1 entry per canonical family remains.
  /// When both `wikidata.org` and `wikipedia.org` appear, keeps human-readable `wikipedia.org`.
  static ({List<Map<String, dynamic>> references, List<String> families}) dedupeReferencesByFamily(
    List<Map<String, dynamic>> refs,
  ) {
    final deduped = <Map<String, dynamic>>[];
    final families = <String>[];
    final famToIndex = <String, int>{};
    for (final ref in refs) {
      final url = ref['url'] as String? ?? '';
      final prov = ref['provider'] as String? ?? '';
      final fam = canonicalSourceFamily(url, prov);
      if (fam.isEmpty) continue;
      final existingIdx = famToIndex[fam];
      if (existingIdx == null) {
        famToIndex[fam] = deduped.length;
        deduped.add(ref);
        families.add(fam);
      } else if (fam == 'wikipedia') {
        final existingUrl = (deduped[existingIdx]['url'] as String? ?? '').toLowerCase();
        final existingProv = (deduped[existingIdx]['provider'] as String? ?? '').toLowerCase();
        final existingIsWikidata = existingUrl.contains('wikidata.org') || existingProv.startsWith('wikidata');
        final candidateIsWikipedia = url.toLowerCase().contains('wikipedia.org') ||
            prov.toLowerCase().startsWith('wikipedia');
        if (existingIsWikidata && candidateIsWikipedia) {
          deduped[existingIdx] = ref;
        }
      }
    }
    return (references: deduped, families: families);
  }

  /// Excludes questions with fewer than 3 independent source families or non-verified status.
  /// Preserves backward compatibility for synthetic unit test fixtures where both `references`
  /// and `independent_source_count` are absent.
  static bool _isQuestionEligible(Map<String, dynamic> q) {
    final hasRefs = q['references'] != null;
    final hasCount = q['independent_source_count'] != null;
    if (!hasRefs && !hasCount) return true;
    final status = (q['verification_status'] as String? ?? 'verified').trim();
    if (status != 'verified') return false;
    final indep = (q['independent_source_count'] as num?)?.toInt() ??
        (q['references'] is List
            ? dedupeReferencesByFamily(
                (q['references'] as List)
                    .whereType<Map>()
                    .map((m) => Map<String, dynamic>.from(m))
                    .toList(),
              ).families.length
            : 0);
    if (indep < 3) return false;
    final subj = (q['subject_code'] as String? ?? '').trim();
    final qType = (q['question_type'] as String? ?? '').trim();
    if (subj == 'Japanese' || subj == 'English') {
      if (qType == 'short_answer') return false;
      if (qType == 'listening') {
        final choices = q['choices'];
        final blocks = q['word_blocks'];
        final hasChoices = choices is List && choices.isNotEmpty;
        final hasBlocks = blocks is List && blocks.isNotEmpty;
        if (!hasChoices && !hasBlocks) return false;
      }
    }
    return true;
  }

  Future<List<Map<String, dynamic>>> _verifyCandidateSources({
    required String subjectCode,
    required String query,
    Map<String, dynamic>? material,
  }) async {
    final refs = <Map<String, dynamic>>[];
    final trimmed = query.trim();
    if (trimmed.isEmpty) return refs;
    final encoded = Uri.encodeQueryComponent(trimmed);

    if (material != null) {
      refs.add({
        'provider': '내 등록 교재',
        'title': material['title'] as String? ?? '등록 교재',
        'url': 'local://material/${material['id']}',
        'snippet': ((material['content'] as String? ?? '').length > 140
            ? '${(material['content'] as String).substring(0, 140)}...'
            : (material['content'] as String? ?? '')),
      });
    }

    // 1. Wikipedia (all *.wikipedia.org collapsed into 1 family)
    try {
      final r = await http
          .get(Uri.parse('https://en.wikipedia.org/w/api.php?action=query&list=search&srsearch=$encoded&srlimit=1&format=json'))
          .timeout(const Duration(seconds: 4));
      if (r.statusCode == 200) {
        final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        final hits = ((data['query'] as Map?)?['search'] as List?) ?? const [];
        if (hits.isNotEmpty) {
          final h = hits.first as Map<String, dynamic>;
          final title = h['title'] as String? ?? trimmed;
          refs.add({
            'provider': 'Wikipedia',
            'title': title,
            'url': 'https://en.wikipedia.org/wiki/${Uri.encodeComponent(title.replaceAll(' ', '_'))}',
            'snippet': (h['snippet'] as String? ?? '').replaceAll(RegExp(r'<[^>]+>'), ''),
          });
        }
      }
    } catch (_) {}

    // 2. Subject-specific authoritative sources
    if (subjectCode == 'Japanese') {
      try {
        final r = await http
            .get(Uri.parse('https://jisho.org/api/v1/search/words?keyword=$encoded'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          final items = data['data'] as List? ?? const [];
          if (items.isNotEmpty) {
            final item = items.first as Map<String, dynamic>;
            final slug = item['slug'] as String? ?? trimmed;
            final senses = item['senses'] as List? ?? const [];
            final defs = senses.isNotEmpty
                ? (((senses.first as Map)['english_definitions'] as List?)?.join(', ') ?? '')
                : '';
            refs.add({
              'provider': 'Jisho (JMdict)',
              'title': '$slug - Jisho.org',
              'url': 'https://jisho.org/word/${Uri.encodeComponent(slug)}',
              'snippet': defs,
            });
          }
        }
      } catch (_) {}
      try {
        final r = await http
            .get(Uri.parse('https://ja.wiktionary.org/w/api.php?action=query&list=search&srsearch=$encoded&srlimit=1&format=json'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          final hits = ((data['query'] as Map?)?['search'] as List?) ?? const [];
          if (hits.isNotEmpty) {
            final h = hits.first as Map<String, dynamic>;
            final title = h['title'] as String? ?? trimmed;
            refs.add({
              'provider': 'Wiktionary (JA)',
              'title': title,
              'url': 'https://ja.wiktionary.org/wiki/${Uri.encodeComponent(title.replaceAll(' ', '_'))}',
              'snippet': (h['snippet'] as String? ?? '').replaceAll(RegExp(r'<[^>]+>'), ''),
            });
          }
        }
      } catch (_) {}
      try {
        final r = await http
            .get(Uri.parse('https://tatoeba.org/en/api_v0/search?from=jpn&query=$encoded'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          final items = data['results'] as List? ?? const [];
          if (items.isNotEmpty) {
            final item = items.first as Map<String, dynamic>;
            final id = item['id'];
            refs.add({
              'provider': 'Tatoeba',
              'title': item['text'] as String? ?? trimmed,
              'url': 'https://tatoeba.org/en/sentences/show/$id',
              'snippet': 'Example sentence verified via Tatoeba.',
            });
          }
        }
      } catch (_) {}
    } else if (subjectCode == 'English') {
      final firstWord = trimmed.split(' ').first;
      try {
        final r = await http
            .get(Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/${Uri.encodeComponent(firstWord)}'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final list = jsonDecode(utf8.decode(r.bodyBytes)) as List;
          if (list.isNotEmpty) {
            final entry = list.first as Map<String, dynamic>;
            refs.add({
              'provider': 'Free Dictionary API',
              'title': entry['word'] as String? ?? trimmed,
              'url': 'https://api.dictionaryapi.dev/api/v2/entries/en/${Uri.encodeComponent(firstWord)}',
              'snippet': 'Verified English lexical entry.',
            });
          }
        }
      } catch (_) {}
      try {
        final r = await http
            .get(Uri.parse('https://en.wiktionary.org/w/api.php?action=query&list=search&srsearch=$encoded&srlimit=1&format=json'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          final hits = ((data['query'] as Map?)?['search'] as List?) ?? const [];
          if (hits.isNotEmpty) {
            final h = hits.first as Map<String, dynamic>;
            final title = h['title'] as String? ?? trimmed;
            refs.add({
              'provider': 'Wiktionary (EN)',
              'title': title,
              'url': 'https://en.wiktionary.org/wiki/${Uri.encodeComponent(title.replaceAll(' ', '_'))}',
              'snippet': (h['snippet'] as String? ?? '').replaceAll(RegExp(r'<[^>]+>'), ''),
            });
          }
        }
      } catch (_) {}
      try {
        final r = await http
            .get(Uri.parse('https://api.datamuse.com/words?sp=$encoded&md=d&max=1'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final list = jsonDecode(utf8.decode(r.bodyBytes)) as List;
          if (list.isNotEmpty) {
            final entry = list.first as Map<String, dynamic>;
            final word = entry['word'] as String? ?? trimmed;
            final defs = (entry['defs'] as List?)?.join('; ') ?? 'Verified via Datamuse.';
            refs.add({
              'provider': 'Datamuse',
              'title': word,
              'url': 'https://api.datamuse.com/words?sp=${Uri.encodeQueryComponent(word)}',
              'snippet': defs,
            });
          }
        }
      } catch (_) {}
      try {
        final r = await http
            .get(Uri.parse('https://tatoeba.org/en/api_v0/search?from=eng&query=$encoded'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          final items = data['results'] as List? ?? const [];
          if (items.isNotEmpty) {
            final item = items.first as Map<String, dynamic>;
            final id = item['id'];
            refs.add({
              'provider': 'Tatoeba',
              'title': item['text'] as String? ?? trimmed,
              'url': 'https://tatoeba.org/en/sentences/show/$id',
              'snippet': 'Example sentence verified via Tatoeba.',
            });
          }
        }
      } catch (_) {}
    } else if (subjectCode == 'CS' || subjectCode == 'Physics' || subjectCode == 'Quantum') {
      if (subjectCode == 'CS') {
        try {
          final r = await http
              .get(Uri.parse('https://developer.mozilla.org/api/v1/search?q=$encoded&locale=en-US'))
              .timeout(const Duration(seconds: 4));
          if (r.statusCode == 200) {
            final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
            final docs = data['documents'] as List? ?? const [];
            if (docs.isNotEmpty) {
              final d = docs.first as Map<String, dynamic>;
              final mdnUrl = d['mdn_url'] as String? ?? '';
              refs.add({
                'provider': 'MDN Web Docs',
                'title': d['title'] as String? ?? trimmed,
                'url': mdnUrl.startsWith('http') ? mdnUrl : 'https://developer.mozilla.org$mdnUrl',
                'snippet': d['summary'] as String? ?? 'Verified via MDN Web Docs.',
              });
            }
          }
        } catch (_) {}
      }
      try {
        final r = await http
            .get(Uri.parse('https://api.openalex.org/works?search=$encoded&per-page=1'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          final items = data['results'] as List? ?? const [];
          if (items.isNotEmpty) {
            final item = items.first as Map<String, dynamic>;
            final id = item['id'] as String? ?? 'https://openalex.org/';
            refs.add({
              'provider': 'OpenAlex',
              'title': item['display_name'] as String? ?? trimmed,
              'url': id,
              'snippet': 'Scholarly work verified via OpenAlex.',
            });
          }
        }
      } catch (_) {}
      try {
        final r = await http
            .get(Uri.parse('https://openlibrary.org/search.json?q=$encoded&limit=1'))
            .timeout(const Duration(seconds: 4));
        if (r.statusCode == 200) {
          final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          final docs = data['docs'] as List? ?? const [];
          if (docs.isNotEmpty) {
            final doc = docs.first as Map<String, dynamic>;
            final key = doc['key'] as String? ?? '';
            refs.add({
              'provider': 'OpenLibrary',
              'title': doc['title'] as String? ?? trimmed,
              'url': key.isNotEmpty ? 'https://openlibrary.org$key' : 'https://openlibrary.org/',
              'snippet': 'Textbook/reference work verified via OpenLibrary.',
            });
          }
        }
      } catch (_) {}
    }

    // 3. Crossref Works
    try {
      final r = await http
          .get(Uri.parse('https://api.crossref.org/works?query=$encoded&rows=1'))
          .timeout(const Duration(seconds: 4));
      if (r.statusCode == 200) {
        final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        final items = ((data['message'] as Map?)?['items'] as List?) ?? const [];
        if (items.isNotEmpty) {
          final item = items.first as Map<String, dynamic>;
          final titles = item['title'] as List? ?? const [];
          final title = titles.isNotEmpty ? titles.first.toString() : trimmed;
          final doi = item['DOI'] as String? ?? '';
          refs.add({
            'provider': 'Crossref',
            'title': title,
            'url': doi.isNotEmpty ? 'https://doi.org/$doi' : 'https://api.crossref.org/works?query=$encoded',
            'snippet': 'Peer-reviewed bibliographic metadata via Crossref.',
          });
        }
      }
    } catch (_) {}

    // 4. arXiv API
    try {
      final r = await http
          .get(Uri.parse('https://export.arxiv.org/api/query?search_query=all:$encoded&max_results=1'))
          .timeout(const Duration(seconds: 4));
      if (r.statusCode == 200) {
        final xml = utf8.decode(r.bodyBytes);
        if (xml.contains('<entry>')) {
          final idMatch = RegExp(r'<id>(.*?)</id>').firstMatch(xml.substring(xml.indexOf('<entry>')));
          final titleMatch = RegExp(r'<title>([\s\S]*?)</title>').firstMatch(xml.substring(xml.indexOf('<entry>')));
          refs.add({
            'provider': 'arXiv',
            'title': (titleMatch?.group(1) ?? trimmed).replaceAll(RegExp(r'\s+'), ' ').trim(),
            'url': idMatch?.group(1) ?? 'https://arxiv.org/',
            'snippet': 'Preprint paper verified via arXiv API.',
          });
        }
      }
    } catch (_) {}

    return dedupeReferencesByFamily(refs).references;
  }

  Future<void> _handleRequest(HttpRequest req) async {
    _setCors(req.response);
    if (req.method == 'OPTIONS') {
      req.response.statusCode = HttpStatus.noContent;
      await req.response.close();
      return;
    }

    final path = req.uri.path;
    final method = req.method;

    try {
      if (path == '/api/health' && method == 'GET') {
        final ollama = await _probeOllama();
        final questions = (_state['questions'] as List? ?? const []);
        await _sendJson(req.response, 200, {
          'status': 'ok',
          'mode': 'embedded_dart',
          'version': '1.1.0',
          'ollama_installed': ollama.ollamaInstalled,
          'ollama_available': ollama.ollamaAvailable,
          'ollama_model': ollama.ollamaModel,
          'installed_models': ollama.installedModels,
          'ollama_model_pulled': ollama.ollamaModelPulled,
          'gpu_info': ollama.gpuInfo?.toJson(),
          'recommendations': ollama.recommendations.map((r) => r.toJson()).toList(),
          'question_count': questions.length,
        });
        return;
      }

      if (path == '/api/ollama/status' && method == 'GET') {
        final refresh = req.uri.queryParameters['refresh'] == 'true';
        final ollama = await _probeOllama(refreshHardware: refresh);
        await _sendJson(req.response, 200, {
          'ollama_installed': ollama.ollamaInstalled,
          'ollama_available': ollama.ollamaAvailable,
          'ollama_model': ollama.ollamaModel,
          'installed_models': ollama.installedModels,
          'ollama_model_pulled': ollama.ollamaModelPulled,
          'gpu_info': ollama.gpuInfo?.toJson(),
          'recommendations': ollama.recommendations.map((r) => r.toJson()).toList(),
        });
        return;
      }

      if (path == '/api/ollama/hardware' && method == 'GET') {
        final refresh = req.uri.queryParameters['refresh'] == 'true';
        final ollama = await _probeOllama(refreshHardware: refresh);
        await _sendJson(req.response, 200, {
          'gpu_info': ollama.gpuInfo?.toJson(),
          'recommendations': ollama.recommendations.map((r) => r.toJson()).toList(),
        });
        return;
      }

      if (path == '/api/subjects' && method == 'GET') {
        await _sendJson(req.response, 200, [
          {'code': 'Japanese', 'name': '일본어'},
          {'code': 'English', 'name': '영어'},
          {'code': 'CS', 'name': '컴퓨터공학'},
          {'code': 'Physics', 'name': '물리학'},
          {'code': 'Quantum', 'name': '양자컴퓨터'},
        ]);
        return;
      }

      if (path == '/api/settings' && method == 'GET') {
        await _sendJson(req.response, 200, _state['settings']);
        return;
      }

      if (path == '/api/settings' && method == 'PUT') {
        final body = await _readJsonBody(req);
        final current = Map<String, dynamic>.from(_state['settings'] as Map<String, dynamic>);
        current.addAll(body);
        _state['settings'] = current;
        await _persist();
        await _sendJson(req.response, 200, {'ok': true, 'settings': current});
        return;
      }

      if (path == '/api/gate/check' && method == 'GET') {
        final target = (req.uri.queryParameters['target'] ?? '').trim();
        final targetType = (req.uri.queryParameters['target_type'] ?? 'domain').trim();
        final targetLower = target.toLowerCase();
        final settings = _state['settings'] as Map<String, dynamic>? ?? const {};
        final blockedDomains = (settings['blocked_domains'] as List? ?? const []).map((e) => e.toString().toLowerCase()).toList();
        final blockedPkgs = (settings['blocked_android_packages'] as List? ?? const []).map((e) => e.toString().toLowerCase()).toList();
        final watchedExes = (settings['watched_game_exes'] as List? ?? const []).map((e) => e.toString().toLowerCase()).toList();

        bool isBlocked = false;
        if (targetType == 'android_app' || targetType == 'app') {
          isBlocked = blockedPkgs.contains(targetLower);
        } else if (targetType == 'game') {
          isBlocked = watchedExes.contains(targetLower);
        } else {
          isBlocked = blockedDomains.any((d) => targetLower == d || targetLower.endsWith('.$d'));
        }

        final unlocks = _state['unlocks'] as Map<String, dynamic>;
        final entry = unlocks[target] as String?;
        var unlocked = false;
        String? unlockedUntil;
        var remaining = 0;
        if (entry != null) {
          final until = DateTime.tryParse(entry);
          if (until != null && until.isAfter(DateTime.now())) {
            unlocked = true;
            unlockedUntil = until.toIso8601String();
            remaining = until.difference(DateTime.now()).inSeconds;
          }
        }
        final skips = (_state['skips'] as List).cast<Map<String, dynamic>>();
        final attempts = (_state['attempts'] as List).cast<Map<String, dynamic>>();
        final todaySkips = _filterToday(skips, 'skipped_at').length;
        final todaySolved = _filterToday(attempts, 'attempted_at').where((a) => a['is_dont_know'] != true).length;
        final escalationLevel = (todaySkips >= 2) ? 3 : (todaySkips >= 1 ? 2 : 1);
        final unlockMins = (settings['unlock_minutes'] as num?)?.toInt() ?? 15;

        await _sendJson(req.response, 200, {
          'target': target,
          'target_type': targetType,
          'is_blocked_target': isBlocked,
          'unlocked': unlocked,
          'unlocked_until': unlockedUntil,
          'remaining_seconds': remaining,
          'escalation_level': escalationLevel,
          'required_questions': escalationLevel,
          'unlock_duration_minutes': unlockMins,
          'today_summary': {
            'solved': todaySolved,
            'skips': todaySkips,
          },
        });
        return;
      }

      if (path == '/api/gate/unlock' && method == 'POST') {
        final body = await _readJsonBody(req);
        final target = body['target'] as String? ?? 'app';
        final mins = (body['duration_minutes'] as num?)?.toInt() ?? 15;
        final until = DateTime.now().add(Duration(minutes: mins));
        (_state['unlocks'] as Map<String, dynamic>)[target] = until.toIso8601String();
        await _persist();
        await _sendJson(req.response, 200, {
          'target': target,
          'unlocked': true,
          'unlocked_until': until.toIso8601String(),
          'remaining_seconds': mins * 60,
        });
        return;
      }

      if (path == '/api/gate/skip' && method == 'POST') {
        final body = await _readJsonBody(req);
        final target = body['target'] as String? ?? 'app';
        final skips = (_state['skips'] as List).cast<Map<String, dynamic>>();
        skips.add({
          'target': target,
          'target_type': body['target_type'] as String? ?? 'app',
          'reason': body['reason'] as String? ?? 'user_skip',
          'skipped_at': DateTime.now().toIso8601String(),
        });
        final until = DateTime.now().add(const Duration(minutes: 15));
        (_state['unlocks'] as Map<String, dynamic>)[target] = until.toIso8601String();
        await _persist();
        await _sendJson(req.response, 200, {
          'target': target,
          'unlocked': true,
          'unlocked_until': until.toIso8601String(),
          'remaining_seconds': 900,
          'today_skip_count': _countToday(skips, 'skipped_at'),
          'week_skip_count': _countDays(skips, 'skipped_at', 7),
          'roast_message': '오늘 한 번은 봐주지만, 도망친 횟수는 통계에 영구 박제됩니다.',
        });
        return;
      }

      if (path == '/api/game/event' && method == 'POST') {
        final body = await _readJsonBody(req);
        final exeName = (body['exe_name'] ?? body['exe'])?.toString() ?? '';
        final events = (_state['game_events'] as List).cast<Map<String, dynamic>>();
        events.add({
          'exe': exeName,
          'exe_name': exeName,
          'action': body['action'] as String? ?? 'cancelled',
          'created_at': DateTime.now().toIso8601String(),
        });
        await _persist();
        await _sendJson(req.response, 200, {'ok': true});
        return;
      }

      if (path == '/api/quiz/next' && method == 'GET') {
        final count = int.tryParse(req.uri.queryParameters['count'] ?? '1') ?? 1;
        final category = (req.uri.queryParameters['category'] ?? 'all').trim().toLowerCase();
        final subject = (req.uri.queryParameters['subject'] ?? '').trim();
        final part = (req.uri.queryParameters['part'] ?? '').trim();
        final silent = req.uri.queryParameters['silent_mode'] == 'true';
        final rawQuestions = (_state['questions'] as List).cast<Map<String, dynamic>>();
        final verifiedQuestions = rawQuestions.where(_isQuestionEligible).toList();
        var pool = verifiedQuestions.where((q) {
          final sc = (q['subject_code'] as String? ?? '').trim();
          final lp = (q['language_part'] as String? ?? '').trim();
          if (subject.isNotEmpty) {
            if (sc != subject) return false;
          } else if (category == 'language') {
            if (sc != 'Japanese' && sc != 'English') return false;
          } else if (category == 'major') {
            if (sc != 'CS' && sc != 'Physics' && sc != 'Quantum') return false;
          }
          if (part.isNotEmpty && lp != part) return false;
          if (silent && (q['question_type'] == 'speaking' || q['question_type'] == 'listening')) return false;
          return true;
        }).toList();
        if (pool.isEmpty) pool = List<Map<String, dynamic>>.from(verifiedQuestions);

        final sm2 = _state['sm2'] as Map<String, dynamic>;
        final now = DateTime.now();
        final dueList = <Map<String, dynamic>>[];
        final restList = <Map<String, dynamic>>[];
        for (final q in pool) {
          final sq = sm2['${q['id']}'] as Map<String, dynamic>?;
          final dq = sq?['next_review_at'] != null ? DateTime.tryParse(sq!['next_review_at'] as String) : null;
          if (dq != null && dq.isBefore(now)) {
            dueList.add(q);
          } else {
            restList.add(q);
          }
        }

        List<Map<String, dynamic>> roundRobinStratified(List<Map<String, dynamic>> items) {
          final buckets = <String, List<Map<String, dynamic>>>{};
          for (final item in items) {
            final key = '${item['subject_code']}::${item['language_part'] ?? 'core'}';
            buckets.putIfAbsent(key, () => []).add(item);
          }
          final keys = buckets.keys.toList()..shuffle(_rng);
          for (final list in buckets.values) {
            list.shuffle(_rng);
          }
          final out = <Map<String, dynamic>>[];
          var round = 0;
          while (true) {
            var added = false;
            for (final k in keys) {
              final list = buckets[k]!;
              if (round < list.length) {
                out.add(list[round]);
                added = true;
              }
            }
            if (!added) break;
            round++;
          }
          return out;
        }

        final ordered = [...roundRobinStratified(dueList), ...roundRobinStratified(restList)];

        final picked = ordered.take(count.clamp(1, 50)).map((q) {
          final copy = Map<String, dynamic>.from(q);
          if (q['references'] is List) {
            final refMaps = (q['references'] as List)
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .toList();
            final deduped = dedupeReferencesByFamily(refMaps);
            copy['source_providers'] = deduped.references
                .map((r) => (r['provider'] as String? ?? '').trim())
                .where((s) => s.isNotEmpty)
                .toList();
            copy['source_count'] = deduped.references.length;
            copy['independent_source_count'] = deduped.families.length;
          }
          copy.remove('answer');
          copy.remove('explanation');
          copy.remove('references');
          copy.remove('consensus_note');
          return copy;
        }).toList();

        await _sendJson(req.response, 200, {'questions': picked});
        return;
      }

      if (path == '/api/quiz/submit' && method == 'POST') {
        final body = await _readJsonBody(req);
        final qId = (body['question_id'] as num?)?.toInt() ?? 0;
        final userAnswer = body['user_answer'] as String?;
        final selfGrade = body['self_grade'] as String?;
        final spoken = body['spoken_transcript'] as String?;
        final dontKnow = body['dont_know'] as bool? ?? false;
        final elapsedMs = (body['elapsed_ms'] as num?)?.toInt() ?? 0;

        final rawQuestions = (_state['questions'] as List).cast<Map<String, dynamic>>();
        final qMap = rawQuestions.firstWhere(
          (q) => (q['id'] as num?)?.toInt() == qId,
          orElse: () => <String, dynamic>{},
        );
        if (qMap.isEmpty) {
          await _sendJson(req.response, 404, {'error': 'question_not_found'});
          return;
        }
        final q = QuizQuestion.fromJson(qMap);
        final effectiveInput = (q.questionType == 'speaking' && (spoken?.trim().isNotEmpty ?? false))
            ? spoken!.trim()
            : (userAnswer ?? spoken ?? '');
        final grade = dontKnow
            ? (isCorrect: false, score: 0.0)
            : TextNormalizer.gradeOffline(
                questionType: q.questionType,
                answer: qMap['answer'] as String? ?? '',
                userInput: effectiveInput,
                furiganaPrompt: q.furiganaPrompt,
                selfGrade: selfGrade,
              );

        final attempts = (_state['attempts'] as List).cast<Map<String, dynamic>>();
        final prev = attempts.where((a) => (a['question_id'] as num?)?.toInt() == qId).toList();
        final prevWrong = prev.where((a) => a['is_correct'] != true && a['is_dont_know'] != true).length;
        final prevDk = prev.where((a) => a['is_dont_know'] == true).length;

        final nowIso = DateTime.now().toIso8601String();
        attempts.add({
          'question_id': qId,
          'subject_code': q.subjectCode,
          'user_answer': userAnswer,
          'self_grade': selfGrade,
          'spoken_transcript': spoken,
          'elapsed_ms': elapsedMs,
          'is_correct': grade.isCorrect,
          'is_dont_know': dontKnow,
          'attempted_at': nowIso,
        });

        final nextReview = grade.isCorrect
            ? DateTime.now().add(const Duration(days: 3)).toIso8601String()
            : DateTime.now().add(const Duration(days: 1)).toIso8601String();
        (_state['sm2'] as Map<String, dynamic>)['$qId'] = {
          'next_review_at': nextReview,
          'last_attempted_at': nowIso,
        };
        await _persist();

        final reminderMsg = prev.isEmpty
            ? '처음 풀어본 문제입니다. (로컬 내장 서버)'
            : (dontKnow
                ? "이전에 '모르겠음'($prevDk회)으로 복습장에 등록했던 문제입니다!"
                : '이전에 $prevWrong회 틀렸던 문제입니다! (누적 ${prev.length}회)');

        await _sendJson(req.response, 200, {
          'question_id': qId,
          'is_correct': grade.isCorrect,
          'is_dont_know': dontKnow,
          'similarity_score': grade.score,
          'correct_answer': qMap['answer'] ?? '',
          'explanation': qMap['explanation'] ?? '',
          'history_reminder': {
            'previous_attempts': prev.length,
            'previous_wrong_count': prevWrong,
            'previous_dont_know_count': prevDk,
            'last_attempted_at': prev.isNotEmpty ? prev.last['attempted_at'] : null,
            'message': reminderMsg,
          },
          'next_review_at': nextReview,
          'references': qMap['references'] ?? const [],
          'consensus_note': qMap['consensus_note'],
        });
        return;
      }

      if (path == '/api/materials' && method == 'GET') {
        await _sendJson(req.response, 200, _state['materials']);
        return;
      }

      if (path == '/api/materials' && method == 'POST') {
        final body = await _readJsonBody(req);
        final materials = (_state['materials'] as List).cast<Map<String, dynamic>>();
        final id = (_state['next_material_id'] as num?)?.toInt() ?? (materials.length + 1);
        _state['next_material_id'] = id + 1;
        final item = {
          'id': id,
          'subject_code': body['subject_code'] as String? ?? 'CS',
          'title': body['title'] as String? ?? '새 교재',
          'source_type': body['source_type'] as String? ?? 'note',
          'content': body['content'] as String? ?? '',
          'created_at': DateTime.now().toIso8601String(),
        };
        materials.insert(0, item);
        await _persist();
        await _sendJson(req.response, 200, item);
        return;
      }

      if (path == '/api/generate/batch' && method == 'POST') {
        final body = await _readJsonBody(req);
        final ollama = await _probeOllama();
        if (!ollama.isReady) {
          await _sendJson(req.response, 503, {
            'ok': false,
            'error': ollama.ollamaAvailable
                ? '대상 모델(${ollama.ollamaModel})이 아직 다운로드되지 않았습니다.'
                : '로컬 Ollama 서버가 실행 중이 아닙니다. 설치/실행 가이드를 확인하세요.',
          });
          return;
        }

        final subjectCode = body['subject_code'] as String? ?? 'CS';
        final count = ((body['count'] as num?)?.toInt() ?? 4).clamp(1, 10);
        final matId = (body['material_id'] as num?)?.toInt();
        final materials = (_state['materials'] as List).cast<Map<String, dynamic>>();
        Map<String, dynamic>? material;
        if (matId != null) {
          material = materials.firstWhere(
            (m) => (m['id'] as num?)?.toInt() == matId,
            orElse: () => <String, dynamic>{},
          );
          if (material.isEmpty) material = null;
        }

        final matContext = material != null
            ? 'Material Title: ${material['title']}\nContent: ${material['content']}'
            : 'Subject: $subjectCode core university/practical concepts.';
        final prompt =
            'Generate $count factual multiple-choice quiz questions in Korean for subject "$subjectCode". '
            'Use strictly this JSON array schema (no markdown): '
            '[{"topic":"short English search term","prompt":"question","hint":"non-spoiler hint","choices":["A","B","C","D"],"answer":"exact matching choice","explanation":"concise Korean explanation"}]\n'
            '$matContext';

        final chatResp = await http
            .post(
              Uri.parse('http://127.0.0.1:11434/api/chat'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'model': ollama.ollamaModel,
                'stream': false,
                'think': false,
                'keep_alive': 0,
                'messages': [
                  {'role': 'system', 'content': 'Return ONLY a valid JSON array of quiz questions.'},
                  {'role': 'user', 'content': prompt},
                ],
              }),
            )
            .timeout(const Duration(seconds: 75));

        if (chatResp.statusCode != 200) {
          await _sendJson(req.response, 502, {
            'ok': false,
            'error': 'Ollama 응답 오류 (HTTP ${chatResp.statusCode})',
          });
          return;
        }

        final chatJson = jsonDecode(utf8.decode(chatResp.bodyBytes)) as Map<String, dynamic>;
        final rawContent = ((chatJson['message'] as Map?)?['content'] as String?) ?? '';
        final candidates = _extractJsonCandidates(rawContent);
        final questions = (_state['questions'] as List).cast<Map<String, dynamic>>();
        final rejectedItems = <Map<String, String>>[];
        var inserted = 0;

        for (final cand in candidates) {
          final topic = (cand['topic'] as String? ?? cand['prompt'] as String? ?? '').trim();
          final qPrompt = (cand['prompt'] as String? ?? '').trim();
          final answer = (cand['answer'] as String? ?? '').trim();
          final choicesRaw = cand['choices'];
          if (qPrompt.isEmpty || answer.isEmpty || choicesRaw is! List || choicesRaw.length < 2) {
            rejectedItems.add({'topic': topic.isEmpty ? '형식 오류' : topic, 'reason': '필수 문항 필드 누락'});
            continue;
          }

          final refs = await _verifyCandidateSources(
            subjectCode: subjectCode,
            query: topic,
            material: material,
          );
          if (refs.length < 3) {
            rejectedItems.add({
              'topic': topic,
              'reason': '독립 출처 ${refs.length}곳 확인 (최소 3곳 미달로 자동 폐기)',
            });
            continue;
          }

          final rawChoices = choicesRaw.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
          String? matchedChoice;
          final ansLower = answer.toLowerCase();
          for (final ch in rawChoices) {
            if (ch.toLowerCase() == ansLower) {
              matchedChoice = ch;
              break;
            }
          }
          if (matchedChoice == null) {
            rejectedItems.add({'topic': topic, 'reason': '정답이 선택지 목록에 존재하지 않음'});
            continue;
          }
          final choices = List<String>.from(rawChoices)..shuffle(_rng);
          final nextId = (_state['next_question_id'] as num?)?.toInt() ?? (questions.length + 100);
          _state['next_question_id'] = nextId + 1;
          questions.add({
            'id': nextId,
            'subject_code': subjectCode,
            'subject_name': subjectLabel(subjectCode),
            'question_type': 'mcq',
            'prompt': qPrompt,
            'hint': cand['hint'] as String?,
            'choices': choices,
            'answer': matchedChoice,
            'explanation': cand['explanation'] as String? ?? '',
            'difficulty': 2,
            'tags': [subjectCode.toLowerCase(), 'ai_verified'],
            'verification_status': 'verified',
            'source_count': refs.length,
            'independent_source_count': refs.length,
            'source_providers': refs.map((r) => r['provider']).toList(),
            'references': refs,
          });
          inserted++;
        }

        if (inserted > 0) await _persist();
        await _sendJson(req.response, 200, {
          'ok': true,
          'model': ollama.ollamaModel,
          'candidates_checked': candidates.length,
          'inserted': inserted,
          'rejected_count': rejectedItems.length,
          'rejected_items': rejectedItems,
        });
        return;
      }

      if (path == '/api/wrong-notes' && method == 'GET') {
        final subject = req.uri.queryParameters['subject'] ?? '';
        final attempts = (_state['attempts'] as List).cast<Map<String, dynamic>>();
        final questions = (_state['questions'] as List).cast<Map<String, dynamic>>();
        final sm2 = _state['sm2'] as Map<String, dynamic>;
        final wrongMap = <int, int>{};
        final dkMap = <int, int>{};
        final lastMap = <int, String>{};

        for (final a in attempts) {
          final qId = (a['question_id'] as num?)?.toInt() ?? 0;
          if (a['is_dont_know'] == true) {
            dkMap[qId] = (dkMap[qId] ?? 0) + 1;
            lastMap[qId] = a['attempted_at'] as String? ?? '';
          } else if (a['is_correct'] != true) {
            wrongMap[qId] = (wrongMap[qId] ?? 0) + 1;
            lastMap[qId] = a['attempted_at'] as String? ?? '';
          }
        }

        final items = <Map<String, dynamic>>[];
        final ids = {...wrongMap.keys, ...dkMap.keys};
        for (final qId in ids) {
          final qMap = questions.firstWhere(
            (q) => (q['id'] as num?)?.toInt() == qId,
            orElse: () => <String, dynamic>{},
          );
          if (qMap.isEmpty) continue;
          if (subject.isNotEmpty && qMap['subject_code'] != subject) continue;
          items.add({
            'question_id': qId,
            'subject_code': qMap['subject_code'],
            'subject_name': qMap['subject_name'],
            'question_type': qMap['question_type'],
            'prompt': qMap['prompt'],
            'furigana_prompt': qMap['furigana_prompt'],
            'hint': qMap['hint'],
            'tts_text': qMap['tts_text'],
            'tts_lang': qMap['tts_lang'],
            'choices': qMap['choices'],
            'word_blocks': qMap['word_blocks'],
            'word_block_readings': qMap['word_block_readings'],
            'is_self_graded': qMap['is_self_graded'],
            'self_grade_solution': qMap['self_grade_solution'],
            'correct_answer': qMap['answer'] ?? '',
            'explanation': qMap['explanation'] ?? '',
            'wrong_count': wrongMap[qId] ?? 0,
            'dont_know_count': dkMap[qId] ?? 0,
            'last_attempted_at': lastMap[qId],
            'next_review_at': (sm2['$qId'] as Map<String, dynamic>?)?['next_review_at'],
            'references': qMap['references'] ?? const [],
          });
        }
        await _sendJson(req.response, 200, {'items': items});
        return;
      }

      if (path == '/api/stats/summary' && method == 'GET') {
        final attempts = (_state['attempts'] as List).cast<Map<String, dynamic>>();
        final skips = (_state['skips'] as List).cast<Map<String, dynamic>>();
        final gameEvents = (_state['game_events'] as List).cast<Map<String, dynamic>>();

        final todayAtt = _filterToday(attempts, 'attempted_at');
        final todayNonDk = todayAtt.where((a) => a['is_dont_know'] != true).toList();
        final todayCorrect = todayNonDk.where((a) => a['is_correct'] == true).length;
        final todayWrong = todayNonDk.where((a) => a['is_correct'] != true).length;
        final todayDk = todayAtt.where((a) => a['is_dont_know'] == true).length;

        final weekAtt = _filterDays(attempts, 'attempted_at', 7);
        final weekNonDk = weekAtt.where((a) => a['is_dont_know'] != true).toList();
        final weekCorrect = weekNonDk.where((a) => a['is_correct'] == true).length;
        final weekWrong = weekNonDk.where((a) => a['is_correct'] != true).length;
        final weekDk = weekAtt.where((a) => a['is_dont_know'] == true).length;
        final weekAcc = weekNonDk.isEmpty ? 0.0 : (weekCorrect * 100.0 / weekNonDk.length);

        final bySub = <String, Map<String, dynamic>>{};
        for (final code in ['Japanese', 'English', 'CS', 'Physics', 'Quantum']) {
          final sub = weekAtt.where((a) => a['subject_code'] == code).toList();
          final subNonDk = sub.where((a) => a['is_dont_know'] != true).toList();
          final subOk = subNonDk.where((a) => a['is_correct'] == true).length;
          final subErr = subNonDk.where((a) => a['is_correct'] != true).length;
          final subDk = sub.where((a) => a['is_dont_know'] == true).length;
          bySub[code] = {
            'solved': subNonDk.length,
            'correct': subOk,
            'wrong': subErr,
            'dont_know': subDk,
            'accuracy': subNonDk.isEmpty ? 0.0 : subOk / subNonDk.length,
          };
        }

        final todayGames = _filterToday(gameEvents, 'created_at');
        final proceeded = todayGames.where((g) => g['action'] == 'proceeded').length;
        final cancelled = todayGames.where((g) => g['action'] == 'cancelled').length;

        const dayLabels = ['월', '화', '수', '목', '금', '토', '일'];
        final now = DateTime.now();
        final weeklyDaily = <Map<String, dynamic>>[];
        for (var i = 6; i >= 0; i--) {
          final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
          final dateStr =
              '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
          final dayAtt = attempts.where((a) {
            final dt = DateTime.tryParse(a['attempted_at'] as String? ?? '');
            return dt != null && dt.year == day.year && dt.month == day.month && dt.day == day.day;
          }).toList();
          final daySkip = skips.where((s) {
            final dt = DateTime.tryParse(s['skipped_at'] as String? ?? '');
            return dt != null && dt.year == day.year && dt.month == day.month && dt.day == day.day;
          }).length;
          weeklyDaily.add({
            'date': dateStr,
            'day_label': dayLabels[day.weekday - 1],
            'solved': dayAtt.where((a) => a['is_dont_know'] != true).length,
            'skipped': daySkip,
            'dont_know': dayAtt.where((a) => a['is_dont_know'] == true).length,
          });
        }

        final hourlyActivity = List<int>.filled(24, 0);
        for (final a in weekAtt) {
          final dt = DateTime.tryParse(a['attempted_at'] as String? ?? '');
          if (dt != null) hourlyActivity[dt.hour]++;
        }

        final rawLogs = <({DateTime ts, Map<String, dynamic> map})>[];
        for (final a in attempts) {
          final dt = DateTime.tryParse(a['attempted_at'] as String? ?? '') ?? now;
          final isDk = a['is_dont_know'] == true;
          final isOk = a['is_correct'] == true;
          rawLogs.add((
            ts: dt,
            map: {
              'time': '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
              'target': subjectLabel(a['subject_code'] as String? ?? 'CS'),
              'kind': isDk ? 'dont_know' : (isOk ? 'solved' : 'wrong'),
              'detail': isDk ? '모르겠음 복습 등록' : (isOk ? '정답 통과' : '오답 기록'),
            },
          ));
        }
        for (final s in skips) {
          final dt = DateTime.tryParse(s['skipped_at'] as String? ?? '') ?? now;
          rawLogs.add((
            ts: dt,
            map: {
              'time': '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
              'target': s['target'] as String? ?? 'gate',
              'kind': 'skip',
              'detail': '건너뛰기 (무시)',
            },
          ));
        }
        for (final g in gameEvents) {
          final dt = DateTime.tryParse(g['created_at'] as String? ?? '') ?? now;
          final action = g['action'] as String? ?? 'cancelled';
          rawLogs.add((
            ts: dt,
            map: {
              'time': '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
              'target': (g['exe_name'] ?? g['exe'] ?? 'game').toString(),
              'kind': action == 'cancelled' ? 'defended' : 'proceeded',
              'detail': action == 'cancelled' ? '게임 방어 성공' : '게임 진행 기록',
            },
          ));
        }
        rawLogs.sort((a, b) => b.ts.compareTo(a.ts));
        final recentLogs = rawLogs.take(12).map((e) => e.map).toList();

        await _sendJson(req.response, 200, {
          'today_solved': todayNonDk.length,
          'today_correct': todayCorrect,
          'today_wrong': todayWrong,
          'today_dont_know': todayDk,
          'week_solved': weekNonDk.length,
          'week_wrong': weekWrong,
          'week_dont_know': weekDk,
          'total_dont_know': attempts.where((a) => a['is_dont_know'] == true).length,
          'week_accuracy': weekAcc,
          'defended_count': cancelled,
          'today_skip_count': _countToday(skips, 'skipped_at'),
          'week_skip_count': _countDays(skips, 'skipped_at', 7),
          'total_skip_count': skips.length,
          'today_game_proceeded': proceeded,
          'today_game_cancelled': cancelled,
          'by_subject': bySub,
          'roast_level': todayNonDk.isEmpty ? 1 : 0,
          'roast_message': todayNonDk.isEmpty
              ? '로컬 단독 모드로 켜졌습니다. 핑계 대지 말고 지금 바로 1세트 시작하세요!'
              : '좋습니다! 오늘 $todayCorrect문제 정답, $todayWrong문제 오답입니다.',
          'weekly_daily': weeklyDaily,
          'hourly_activity': hourlyActivity,
          'recent_logs': recentLogs,
        });
        return;
      }

      if (path == '/api/sync/pack' && method == 'GET') {
        final limit = int.tryParse(req.uri.queryParameters['limit'] ?? '150') ?? 150;
        final questions = (_state['questions'] as List)
            .cast<Map<String, dynamic>>()
            .where(_isQuestionEligible)
            .toList();
        await _sendJson(req.response, 200, {
          'generated_at': DateTime.now().toIso8601String(),
          'count': questions.take(limit).length,
          'questions': questions.take(limit).toList(),
        });
        return;
      }

      if (path == '/api/sync/upload' && method == 'POST') {
        final body = await _readJsonBody(req);
        final attempts = (_state['attempts'] as List).cast<Map<String, dynamic>>();
        final skips = (_state['skips'] as List).cast<Map<String, dynamic>>();
        final inAtt = (body['attempts'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
        final inSkips = (body['skips'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
        attempts.addAll(inAtt);
        skips.addAll(inSkips);
        await _persist();
        await _sendJson(req.response, 200, {
          'ok': true,
          'attempts_inserted': inAtt.length,
          'skips_inserted': inSkips.length,
        });
        return;
      }

      if (path == '/api/tts' && method == 'GET') {
        final rawText = req.uri.queryParameters['text'] ?? '';
        final rawLang = req.uri.queryParameters['lang'] ?? 'ja-JP';
        final rate = (double.tryParse(req.uri.queryParameters['rate'] ?? '1.0') ?? 1.0).clamp(0.6, 1.5);
        final lang = rawLang.toLowerCase().startsWith('ja') ? 'ja-JP' : 'en-US';
        final text = sanitizeTtsTextForLang(rawText, lang);
        if (text.isEmpty) {
          await _sendJson(req.response, 400, {'error': 'empty_text'});
          return;
        }
        final keyHex = ttsSha256KeyHex(text, lang, rate);
        final bundled = await BundledTtsAssetLoader.loadBundledMp3(text: text, lang: lang, rate: rate);
        if (bundled != null) {
          _setCors(req.response);
          req.response.statusCode = 200;
          req.response.headers.set('Content-Type', 'audio/mpeg');
          req.response.headers.set('X-TTS-Cache', 'BUNDLED');
          req.response.add(bundled);
          await req.response.close();
          return;
        }
        final cachedFile = EdgeNeuralTtsClient.cacheFileForKey(keyHex);
        if (await cachedFile.exists() && await cachedFile.length() >= 1000) {
          final bytes = await cachedFile.readAsBytes();
          _setCors(req.response);
          req.response.statusCode = 200;
          req.response.headers.set('Content-Type', 'audio/mpeg');
          req.response.headers.set('X-TTS-Cache', 'HIT');
          req.response.add(bytes);
          await req.response.close();
          return;
        }
        final synth = await EdgeNeuralTtsClient.synthesizeMp3(text, lang: lang, rate: rate);
        if (synth != null) {
          _setCors(req.response);
          req.response.statusCode = 200;
          req.response.headers.set('Content-Type', 'audio/mpeg');
          req.response.headers.set('X-TTS-Cache', 'MISS');
          req.response.add(synth);
          await req.response.close();
          return;
        }
        await _sendJson(req.response, 503, {
          'error': 'tts_unavailable',
          'fallback': 'client_native_tts',
        });
        return;
      }

      if (path == '/api/tts/prefetch' && method == 'POST') {
        final body = await _readJsonBody(req);
        final items = (body['items'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
        var cached = 0;
        for (final item in items.take(20)) {
          final t = item['text'] as String? ?? '';
          final l = item['lang'] as String? ?? 'ja-JP';
          final r = (item['rate'] as num?)?.toDouble() ?? 1.0;
          final bytes = await EdgeNeuralTtsClient.synthesizeMp3(t, lang: l, rate: r);
          if (bytes != null) cached++;
        }
        await _sendJson(req.response, 200, {'ok': true, 'prefetched': cached});
        return;
      }

      if (path == '/api/stt/status' && method == 'GET') {
        final cli = await WindowsNativeWhisperStt.findWhisperCli();
        final modelReady = await WindowsNativeWhisperStt.instance.isModelReady();
        final devCount = await _windowsBridge.getNativeMicDeviceCount();
        await _sendJson(req.response, 200, {
          'ok': true,
          'engine': 'whisper-cpp-base-q5_1',
          'cli_found': cli != null,
          'model_ready': modelReady,
          'mic_device_count': devCount,
          'download_progress': WindowsNativeWhisperStt.instance.downloadProgress.value,
        });
        return;
      }

      if (path == '/api/stt/record/start' && method == 'POST') {
        final body = await _readJsonBody(req);
        _sttLang = body['lang'] as String? ?? 'ja-JP';
        final maxSec = (body['max_seconds'] as num?)?.toInt() ?? 15;
        final silenceSec = (body['silence_timeout_sec'] as num?)?.toDouble() ?? 2.0;
        final sid = ++_sttSessionId;
        _sttTranscribing = false;
        _sttFinalizedResult = null;
        _sttFinalizedSessionId = -1;

        final wavPath =
            '${Directory.systemTemp.path}${Platform.pathSeparator}hs_srv_mic_$sid.wav';
        final startRes = await _windowsBridge.startNativeMicRecording(
          outputPath: wavPath,
          maxSeconds: maxSec,
          silenceTimeoutSec: silenceSec,
        );
        if (startRes['ok'] == true) {
          await _sendJson(req.response, 200, {'ok': true, 'session_id': sid});
        } else {
          await _sendJson(req.response, 503, {
            'ok': false,
            'error': 'mic_open_failed',
            'error_code': startRes['error_code'],
            'device_count': startRes['device_count'],
          });
        }
        return;
      }

      if (path == '/api/stt/record/poll' && method == 'GET') {
        final sid = _sttSessionId;
        if (_sttFinalizedSessionId == sid && _sttFinalizedResult != null) {
          await _sendJson(req.response, 200, _sttFinalizedResult!);
          return;
        }
        final st = await _windowsBridge.pollNativeMicRecording();
        final completed = st['completed'] == true;
        if (!completed) {
          await _sendJson(req.response, 200, {
            'ok': true,
            'recording': st['recording'] == true,
            'completed': false,
            'speech_detected': st['speech_detected'] == true,
            'silence_elapsed_sec': st['silence_elapsed_sec'] ?? 0.0,
            'live_level': st['live_level'] ?? 0.0,
          });
          return;
        }

        if (_sttTranscribing) {
          await _sendJson(req.response, 200, {
            'ok': true,
            'recording': false,
            'completed': false,
            'speech_detected': st['speech_detected'] == true,
            'silence_elapsed_sec': st['silence_elapsed_sec'] ?? 0.0,
            'live_level': 0.0,
          });
          return;
        }

        _sttTranscribing = true;
        try {
          final wavPath = st['wav_path'] as String? ?? '';
          final transcript = await WindowsNativeWhisperStt.instance.transcribeWavFile(
            wavPath,
            lang: _sttLang,
          );
          final result = {
            'ok': true,
            'recording': false,
            'completed': true,
            'transcript': transcript ?? '',
            'engine': 'whisper-cpp-base-q5_1',
            'low_volume_warning': st['low_volume_warning'] == true,
            'mic_level': st['mic_level'] ?? 0.0,
            'stop_reason': st['stop_reason'] ?? 'silence_timeout',
          };
          _sttFinalizedSessionId = sid;
          _sttFinalizedResult = result;
          await _sendJson(req.response, 200, result);
        } finally {
          _sttTranscribing = false;
        }
        return;
      }

      if (path == '/api/stt/record/stop' && method == 'POST') {
        final sid = _sttSessionId;
        if (_sttFinalizedSessionId == sid && _sttFinalizedResult != null) {
          await _sendJson(req.response, 200, _sttFinalizedResult!);
          return;
        }
        final st = await _windowsBridge.stopNativeMicRecording();
        final wavPath = st['wav_path'] as String? ?? '';
        final transcript = await WindowsNativeWhisperStt.instance.transcribeWavFile(
          wavPath,
          lang: _sttLang,
        );
        final result = {
          'ok': true,
          'recording': false,
          'completed': true,
          'transcript': transcript ?? '',
          'engine': 'whisper-cpp-base-q5_1',
          'low_volume_warning': st['low_volume_warning'] == true,
          'mic_level': st['mic_level'] ?? 0.0,
          'stop_reason': st['stop_reason'] ?? 'manual_stop',
        };
        _sttFinalizedSessionId = sid;
        _sttFinalizedResult = result;
        await _sendJson(req.response, 200, result);
        return;
      }

      if (path == '/api/stt/transcribe' && method == 'POST') {
        final body = await _readJsonBody(req);
        final b64 = body['audio_base64'] as String? ?? '';
        final lang = body['lang'] as String? ?? 'ja-JP';
        if (b64.isEmpty) {
          await _sendJson(req.response, 400, {'ok': false, 'error': 'empty_audio'});
          return;
        }
        final tmpWav = File(
          '${Directory.systemTemp.path}${Platform.pathSeparator}hs_upload_${DateTime.now().millisecondsSinceEpoch}.wav',
        );
        try {
          await tmpWav.writeAsBytes(base64Decode(b64), flush: true);
          final transcript = await WindowsNativeWhisperStt.instance.transcribeWavFile(
            tmpWav.path,
            lang: lang,
          );
          if (transcript == null) {
            await _sendJson(req.response, 503, {'ok': false, 'error': 'whisper_unavailable'});
            return;
          }
          await _sendJson(req.response, 200, {
            'ok': true,
            'transcript': transcript,
            'engine': 'whisper-cpp-base-q5_1',
          });
        } finally {
          if (await tmpWav.exists()) {
            await tmpWav.delete();
          }
        }
        return;
      }

      await _sendJson(req.response, 404, {'error': 'not_found', 'path': path});
    } catch (e) {
      await _sendJson(req.response, 500, {'error': e.toString()});
    }
  }

  List<Map<String, dynamic>> _filterToday(List<Map<String, dynamic>> list, String key) {
    final now = DateTime.now();
    return list.where((e) {
      final dt = DateTime.tryParse(e[key] as String? ?? '');
      return dt != null && dt.year == now.year && dt.month == now.month && dt.day == now.day;
    }).toList();
  }

  List<Map<String, dynamic>> _filterDays(List<Map<String, dynamic>> list, String key, int days) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return list.where((e) {
      final dt = DateTime.tryParse(e[key] as String? ?? '');
      return dt != null && dt.isAfter(cutoff);
    }).toList();
  }

  int _countToday(List<Map<String, dynamic>> list, String key) => _filterToday(list, key).length;
  int _countDays(List<Map<String, dynamic>> list, String key, int days) => _filterDays(list, key, days).length;
}
