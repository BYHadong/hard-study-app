import 'package:flutter_test/flutter_test.dart';
import 'package:hard_study_app/models/presets.dart';
import 'package:hard_study_app/services/android_gate_bridge.dart';
import 'package:hard_study_app/services/api_client.dart';
import 'package:hard_study_app/services/app_controller.dart';
import 'package:hard_study_app/services/embedded_local_server.dart';
import 'package:hard_study_app/services/gpu_model_recommender.dart';
import 'package:hard_study_app/services/offline_store.dart';
import 'package:hard_study_app/services/stt_service.dart';
import 'package:hard_study_app/services/tts_service.dart';
import 'package:hard_study_app/theme/app_theme.dart';
import 'package:hard_study_app/widgets/ollama_setup_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('GpuModelRecommender classifies all 8 VRAM/RAM tiers accurately', () {
    expect(GpuModelRecommender.snapVramDisplayGb(8188), '8 GB');
    expect(GpuModelRecommender.snapVramDisplayGb(16376), '16 GB');
    expect(GpuModelRecommender.snapVramDisplayGb(24564), '24 GB');

    final cases = [
      (vram: 24576, discrete: true, ram: 32768, tier: 'vram_24gb_plus', firstModel: 'gemma4:26b'),
      (vram: 16384, discrete: true, ram: 32768, tier: 'vram_16gb', firstModel: 'qwen3:14b'),
      (vram: 12288, discrete: true, ram: 32768, tier: 'vram_12gb', firstModel: 'gemma3:12b'),
      (vram: 8188, discrete: true, ram: 16384, tier: 'vram_8gb', firstModel: 'qwen3:8b'),
      (vram: 6144, discrete: true, ram: 16384, tier: 'vram_6gb', firstModel: 'qwen3:4b'),
      (vram: 4096, discrete: true, ram: 16384, tier: 'vram_4gb', firstModel: 'qwen3:4b'),
      (vram: 0, discrete: false, ram: 16384, tier: 'igpu_16gb_ram', firstModel: 'qwen3:4b'),
      (vram: 0, discrete: false, ram: 8192, tier: 'igpu_low_ram', firstModel: 'qwen3:1.7b'),
    ];

    for (final c in cases) {
      final (tierId, summary) = GpuModelRecommender.classifyHardwareTier(
        vramMb: c.vram,
        isDiscrete: c.discrete,
        systemRamMb: c.ram,
      );
      expect(tierId, c.tier);
      expect(summary, isNotEmpty);

      final gpu = GpuHardwareInfo(
        detected: true,
        gpuName: c.discrete ? 'RTX Test GPU' : 'Intel Iris Xe',
        vendor: c.discrete ? 'NVIDIA' : 'Intel',
        vramMb: c.vram,
        vramDisplayGb: GpuModelRecommender.snapVramDisplayGb(c.vram),
        isDiscrete: c.discrete,
        systemRamMb: c.ram,
        systemRamDisplayGb: GpuModelRecommender.snapVramDisplayGb(c.ram),
        tierId: tierId,
        tierSummary: summary,
      );
      final recs = GpuModelRecommender.classifyAndRecommend(
        gpu: gpu,
        installedModels: const ['gemma4:e4b'],
        activeModel: 'gemma4:e4b',
      );
      expect(recs, isNotEmpty);
      expect(recs.first.model, c.firstModel);
      if (c.tier == 'vram_8gb') {
        expect(recs.any((r) => r.model == 'gemma4:e4b' && r.isInstalled && r.isActive), isTrue);
      }
    }
  });

  test('nvidia-smi parser picks highest VRAM discrete GPU and strips <think> blocks', () {
    const smiOut = 'NVIDIA GeForce RTX 4060 Laptop GPU, 8188, 7900\n';
    final parsed = GpuModelRecommender.parseNvidiaSmiOutput(smiOut);
    expect(parsed, isNotNull);
    expect(parsed!.name, 'NVIDIA GeForce RTX 4060 Laptop GPU');
    expect(parsed.vramMb, 8188);

    const rawThinking = '<think>Let me carefully reason about this JSON...</think>[{"prompt":"Q1"}]';
    expect(EmbeddedLocalServer.stripThinkingBlocks(rawThinking), '[{"prompt":"Q1"}]');

    const unclosedThinking = '<think>Reasoning without closing tag [{"prompt":"Q2"}]';
    expect(EmbeddedLocalServer.stripThinkingBlocks(unclosedThinking), '[{"prompt":"Q2"}]');
  });

  testWidgets('OllamaSetupCard renders GPU recommendations without overflow at 390x844 and 1440x900', (tester) async {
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
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: OllamaSetupCard(controller: controller),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('ollama_setup_guide_card')), findsOneWidget);
      expect(find.byKey(const Key('ollama_gpu_recommender_section')), findsOneWidget);
      expect(find.text('Ollama 공식 설치'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
