import 'package:material_ui/material_ui.dart';
import 'screens/home_shell.dart';
import 'services/android_gate_bridge.dart';
import 'services/api_client.dart';
import 'services/app_controller.dart';
import 'services/offline_store.dart';
import 'services/stt_service.dart';
import 'services/tts_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await OfflineStore.create();
  final initialUrl = store.getBackendUrl() ?? AppController.defaultBackendUrl();
  final api = ApiClient(baseUrl: initialUrl);
  final controller = AppController(
    store: store,
    api: api,
    tts: PlatformTtsService(api: api),
    stt: PlatformSttService(api: api),
    gateBridge: AndroidGateBridge(),
  );
  runApp(HardStudyApp(controller: controller));
  controller.init();
}

class HardStudyApp extends StatelessWidget {
  final AppController controller;

  const HardStudyApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Hard Study Gate',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: HomeShell(controller: controller),
        );
      },
    );
  }
}
