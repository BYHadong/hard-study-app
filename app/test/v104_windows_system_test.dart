import 'package:flutter_test/flutter_test.dart';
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
  testWidgets('SettingsTab renders locked mandatory startup switch, policy snackbar, and hide_to_tray_button without overflow', (tester) async {
    var hideCalled = 0;
    final fakeBridge = WindowsSystemBridge(
      onGetStatus: () async => const WindowsSystemStatus(
        supported: true,
        startupRegistered: true,
        startupLocked: true,
        startupCommand: r'"C:\Apps\HardStudyApp\hard_study_app.exe" --background',
        trayActive: true,
        closeToTray: true,
      ),
      onHideToTray: () async {
        hideCalled++;
        return true;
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

      expect(find.byKey(const Key('windows_startup_tray_card')), findsOneWidget);
      final sw = tester.widget<Switch>(find.byKey(const Key('mandatory_startup_switch')));
      expect(sw.value, isTrue);
      expect(sw.onChanged, isNull);
      expect(find.byKey(const Key('hide_to_tray_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    // Verify tapping locked row shows mandatory policy SnackBar
    await tester.tap(find.text('Windows 부팅 시 자동 실행'));
    await tester.pump();
    expect(find.textContaining('해제할 수 없도록 잠겨 있습니다'), findsOneWidget);

    // Verify hide_to_tray_button calls bridge
    await tester.tap(find.byKey(const Key('hide_to_tray_button')));
    await tester.pump();
    expect(hideCalled, 1);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
