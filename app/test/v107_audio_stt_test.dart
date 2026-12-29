import 'dart:convert';
import 'dart:io' show Directory, File, HttpOverrides;
import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/models/api_models.dart';
import 'package:hard_study_app/screens/settings_tab.dart';
import 'package:hard_study_app/services/android_gate_bridge.dart';
import 'package:hard_study_app/services/api_client.dart';
import 'package:hard_study_app/services/app_controller.dart';
import 'package:hard_study_app/services/embedded_local_server.dart';
import 'package:hard_study_app/services/offline_store.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/services/windows_native_stt.dart';
import 'package:hard_study_app/services/windows_system_bridge.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:hard_study_app/widgets/quiz_player_card.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('WindowsNativeWhisperStt.stripWhisperArtifacts removes noise tags cleanly', () {
    expect(
      WindowsNativeWhisperStt.stripWhisperArtifacts('[BLANK_AUDIO] Hello world (music)'),
      'Hello world',
    );
    expect(
      WindowsNativeWhisperStt.stripWhisperArtifacts('[침묵] [무음] こんにちは [MUSIC] ♪'),
      'こんにちは',
    );
  });

  test('PlatformTtsService supports unlimited multi-click replay via WindowsSystemBridge', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    var playCalls = 0;
    var stopCalls = 0;
    final bridge = WindowsSystemBridge(
      onPlayAudioFile: (path) async {
        playCalls++;
        return (ok: true, durationMs: 600, errorCode: 0);
      },
      onStopAudioFile: () async {
        stopCalls++;
        return true;
      },
    );
    final tts = PlatformTtsService(windowsBridge: bridge);

    // 1st play -> natural end
    expect(await tts.speak('切り抜き', lang: 'ja-JP', rate: 1.0), isTrue);
    expect(playCalls, 1);
    await Future<void>.delayed(const Duration(milliseconds: 780));
    expect(tts.playbackState.value.isPlaying, isFalse);

    // 2nd play -> mid-play manual stop
    expect(await tts.speak('切り抜き', lang: 'ja-JP', rate: 1.0), isTrue);
    expect(playCalls, 2);
    await tts.stop();
    expect(stopCalls, greaterThanOrEqualTo(2));
    expect(tts.playbackState.value.isActive, isFalse);

    // 3rd play -> works identically
    expect(await tts.speak('切り抜き', lang: 'ja-JP', rate: 1.0), isTrue);
    expect(playCalls, 3);
    await tts.stop();
  });

  testWidgets('QuizPlayerCard mic stops active TTS, handles auto-stop, and shows SnackBar on failure', (tester) async {
    final tts = NoopTtsService();
    final sttOk = NoopSttService(shouldStartSucceed: true);
    const speakQ = QuizQuestion(
      id: 701,
      subjectCode: 'English',
      subjectName: '영어',
      questionType: 'speaking',
      prompt: 'Speak: Ship it cleanly',
      ttsText: 'Ship it cleanly',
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
              ttsService: tts,
              sttService: sttOk,
              onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {},
              onNext: () async {},
              onSkip: () {},
            ),
          ),
        ),
      ),
    );

    // Start TTS playback, then tap mic -> must stop TTS first
    await tts.speak('Ship it cleanly', lang: 'en-US');
    final stopsBefore = tts.stopCount;
    await tester.tap(find.text('마이크로 말하기'));
    await tester.pump();
    expect(tts.stopCount, greaterThan(stopsBefore));
    expect(find.text('듣는 중... (2초 무음 시 자동 완료)'), findsOneWidget);

    sttOk.triggerAutoStop(const SttStopResult(transcript: 'Ship it cleanly', engine: 'whisper-cpp-base-q5_1'));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Ship it cleanly');

    // Now test failure SnackBar
    final sttFail = NoopSttService(
      shouldStartSucceed: false,
      failureMessage: '연결된 마이크 입력 장치가 없습니다.',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuizPlayerCard(
              question: const QuizQuestion(
                id: 702,
                subjectCode: 'English',
                subjectName: '영어',
                questionType: 'speaking',
                prompt: 'Speak again',
              ),
              position: 1,
              total: 1,
              result: null,
              submitting: false,
              isOfflineMode: false,
              ttsService: tts,
              sttService: sttFail,
              onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {},
              onNext: () async {},
              onSkip: () {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('마이크로 말하기'));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text('연결된 마이크 입력 장치가 없습니다.'),
      ),
      findsOneWidget,
    );
  });

  test('EmbeddedLocalServer exposes /api/stt/status and /api/stt/transcribe', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final prevOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final tmpDir = await Directory.systemTemp.createTemp('hard_study_v107_stt_');
    final storageFile = File('${tmpDir.path}${Directory.current.path.contains('\\') ? '\\' : '/'}state.json');
    final server = EmbeddedLocalServer(
      storagePath: storageFile.path,
      initialQuestions: const [],
      enableWhisperWarmup: false,
    );
    try {
      await server.start(preferredPort: 0);
      final stResp = await http.get(Uri.parse('${server.baseUrl}/api/stt/status'));
      expect(stResp.statusCode, 200);
      final stJson = jsonDecode(stResp.body) as Map<String, dynamic>;
      expect(stJson['ok'], isTrue);
      expect(stJson['engine'], 'whisper-cpp-base-q5_1');

      final trResp = await http.post(
        Uri.parse('${server.baseUrl}/api/stt/transcribe'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'audio_base64': '', 'lang': 'en-US'}),
      );
      expect(trResp.statusCode, 400);
    } finally {
      HttpOverrides.global = prevOverrides;
      await server.stop();
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    }
  });

  testWidgets('SettingsTab renders test_stt_mic_button without overflow at 390x844 and 1440x900', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:9'),
      tts: NoopTtsService(),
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
      expect(find.byKey(const Key('test_stt_mic_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
