import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/main.dart';
import 'package:hard_study_app/services/android_gate_bridge.dart';
import 'package:hard_study_app/services/api_client.dart';
import 'package:hard_study_app/services/app_controller.dart';
import 'package:hard_study_app/services/offline_store.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('mobile 430x860 renders high-contrast dark cobalt selected nav icon (never white)', (tester) async {
    tester.view.physicalSize = const Size(430, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:8765'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );

    await tester.pumpWidget(HardStudyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Hard Study'), findsOneWidget);
    expect(find.byKey(const Key('mobile_bottom_nav')), findsOneWidget);
    expect(find.text('홈 · 미션'), findsOneWidget);
    expect(find.text('교재 · AI'), findsOneWidget);
    expect(find.text('오답 복습장'), findsOneWidget);
    expect(find.text('팩폭 통계'), findsOneWidget);
    expect(find.text('설정 · Wi-Fi'), findsOneWidget);

    // Regression test: selected icon must be dark cobalt (#1D4ED8), NOT white
    final theme = AppTheme.light();
    final selectedIconTheme = theme.navigationBarTheme.iconTheme?.resolve({WidgetState.selected});
    expect(selectedIconTheme?.color, AppTheme.primary);
    expect(selectedIconTheme?.color, isNot(Colors.white));

    await tester.ensureVisible(find.byKey(const Key('silent_mode_switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('silent_mode_switch')));
    await tester.pumpAndSettle();
    expect(controller.silentMode, isTrue);
  });

  testWidgets('wide desktop viewport 1520x920 renders full-height sidebar + 2-column CommanderTab without overflow', (tester) async {
    tester.view.physicalSize = const Size(1520, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final store = await OfflineStore.create();
    final controller = AppController(
      store: store,
      api: ApiClient(baseUrl: 'http://127.0.0.1:8765'),
      tts: NoopTtsService(),
      stt: NoopSttService(),
      gateBridge: AndroidGateBridge(),
    );

    await tester.pumpWidget(HardStudyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Campus Physics Lab'), findsOneWidget);
    expect(find.text('오늘 학습 현황'), findsOneWidget);
    expect(find.text('전공 · 외국어 마스터리'), findsOneWidget);
    expect(find.text('다음 오답 복습 대기열'), findsOneWidget);
    expect(find.text('지금 당장 1세트 시작'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
