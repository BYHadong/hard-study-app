import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/main.dart';
import 'package:hard_study_app/screens/settings_tab.dart';
import 'package:hard_study_app/services/android_gate_bridge.dart';
import 'package:hard_study_app/services/api_client.dart';
import 'package:hard_study_app/services/app_controller.dart';
import 'package:hard_study_app/services/offline_store.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/services/windows_system_bridge.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('preview_game_alert_button triggers preview alert and zero overflow at 390x844 and 1440x900', (tester) async {
    bool? seenPreview;
    final fakeBridge = WindowsSystemBridge(
      onGetStatus: () async => const WindowsSystemStatus(supported: true, startupRegistered: true, trayActive: true),
      onShowGameAlert: ({
        required displayName,
        required exeName,
        required todaySolved,
        required todaySkipped,
        required defendedCount,
        required todayProceeded,
        required nudgeMessage,
        required isPreview,
      }) async {
        seenPreview = isPreview;
        return 'proceeded';
      },
    );

    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:9'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
      windowsSystem: fakeBridge,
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
      expect(find.byKey(const Key('preview_game_alert_button')), findsOneWidget);
      expect(find.textContaining('최상위 고정(Always On Top) 커스텀 경고창 활성'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await tester.ensureVisible(find.byKey(const Key('preview_game_alert_button')));
    await tester.tap(find.byKey(const Key('preview_game_alert_button')));
    await tester.pumpAndSettle();
    expect(seenPreview, isTrue);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('HomeShell auto-switches from SettingsTab (4) to CommanderTab (0) on cancelled preview alert', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final fakeBridge = WindowsSystemBridge(
      onGetStatus: () async => const WindowsSystemStatus(supported: true, startupRegistered: true, trayActive: true),
      onShowFromTray: () async => true,
      onShowGameAlert: ({
        required displayName,
        required exeName,
        required todaySolved,
        required todaySkipped,
        required defendedCount,
        required todayProceeded,
        required nudgeMessage,
        required isPreview,
      }) async =>
          'cancelled',
    );

    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:9'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
      windowsSystem: fakeBridge,
    );

    await tester.pumpWidget(HardStudyApp(controller: controller));
    await tester.pumpAndSettle();

    // Navigate to SettingsTab (index 4)
    await tester.tap(find.text('설정 · Wi-Fi'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('preview_game_alert_button')), findsOneWidget);

    // Trigger preview alert returning 'cancelled' -> should jump straight back to CommanderTab (index 0)
    await tester.ensureVisible(find.byKey(const Key('preview_game_alert_button')));
    await tester.tap(find.byKey(const Key('preview_game_alert_button')));
    await tester.pumpAndSettle();

    expect(find.text('지금 당장 1세트 시작'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
