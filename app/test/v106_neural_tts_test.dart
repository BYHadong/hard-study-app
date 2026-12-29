import 'dart:convert';
import 'dart:io' show Directory, File, HttpOverrides;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/screens/settings_tab.dart';
import 'package:hard_study_app/services/android_gate_bridge.dart';
import 'package:hard_study_app/services/api_client.dart';
import 'package:hard_study_app/services/app_controller.dart';
import 'package:hard_study_app/services/edge_neural_tts.dart';
import 'package:hard_study_app/services/embedded_local_server.dart';
import 'package:hard_study_app/services/offline_store.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('generateSecMsGecV2 matches Python edge_tts.drm golden vectors bit-for-bit', () {
    expect(
      generateSecMsGecV2(unixTimestamp: 1700000000.0),
      '2CD23A2CA0B2595A-F3C846C370E05F9CC83ACC5F995C5F5D87A4D0F14CE8936A0F902E64099E38A2',
    );
    expect(
      generateSecMsGecV2(unixTimestamp: 1798537373.0),
      'D9D125DB14522D35-32E32C1D4DCDAFC5343371A46FA9DC3D1FCC164FB982E5D21670AE2D76E654B9',
    );
  });

  test('sanitizeTtsTextForLang strips Hangul and duplicate inline furigana cleanly', () {
    expect(sanitizeTtsTextForLang('切り抜き', 'ja-JP'), '切り抜き');
    expect(sanitizeTtsTextForLang('受注生産(じゅちゅうせいさん)', 'ja-JP'), '受注生産');
    expect(sanitizeTtsTextForLang("뜻은 '切り抜き' 입니다", 'ja-JP'), '切り抜き');
    expect(sanitizeTtsTextForLang('예문: "Could you drop the repro steps?" 참고', 'en-US'), 'Could you drop the repro steps?');
    expect(ttsRateToEdgeStr(0.8), '-20%');
    expect(ttsRateToEdgeStr(1.0), '+0%');
    expect(ttsRateToEdgeStr(1.2), '+20%');
    expect(ttsSha256KeyHex('切り抜き', 'ja-JP', 1.0).length, 64);
  });

  test('all 78 bundled neural MP3 assets exist and are >= 3000 bytes', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final raw = await rootBundle.loadString('assets/tts_pack/index.json');
    final index = jsonDecode(raw) as Map<String, dynamic>;
    expect(index.length, greaterThanOrEqualTo(78));

    for (final key in index.keys) {
      final data = await rootBundle.load('assets/tts_pack/$key.mp3');
      expect(data.lengthInBytes, greaterThanOrEqualTo(3000), reason: 'Asset $key.mp3 too small');
    }
  });

  test('EmbeddedLocalServer serves bundled ja-JP neural MP3 on GET /api/tts', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final tmpDir = await Directory.systemTemp.createTemp('hard_study_v106_tts_');
    final storageFile = File('${tmpDir.path}${Directory.current.path.contains('\\') ? '\\' : '/'}state.json');
    final server = EmbeddedLocalServer(storagePath: storageFile.path, initialQuestions: const []);
    try {
      await server.start(preferredPort: 0);
      final uri = Uri.parse('${server.baseUrl}/api/tts').replace(queryParameters: {
        'text': '切り抜き',
        'lang': 'ja-JP',
        'rate': '1.00',
        'format': 'mp3',
      });
      final resp = await http.get(uri);
      expect(resp.statusCode, 200);
      expect(resp.headers['content-type'], contains('audio/mpeg'));
      expect(resp.bodyBytes.length, greaterThanOrEqualTo(3000));
    } finally {
      HttpOverrides.global = prevOverrides;
      await server.stop();
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    }
  });

  testWidgets('SettingsTab renders JA and EN TTS test buttons without overflow at 390x844 and 1440x900', (tester) async {
    final tts = NoopTtsService();
    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:9'),
      tts: tts,
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );

    for (final size in [const Size(390, 844), const Size(1440, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: SettingsTab(controller: controller)),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('test_ja_tts_button')), findsOneWidget);
      expect(find.byKey(const Key('test_en_tts_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.ensureVisible(find.byKey(const Key('test_ja_tts_button')));
    await tester.tap(find.byKey(const Key('test_ja_tts_button')));
    await tester.pump();
    expect(tts.spoken.last.text, '切り抜き');
    expect(tts.spoken.last.lang, 'ja-JP');

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
