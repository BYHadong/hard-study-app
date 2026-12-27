import 'package:material_ui/material_ui.dart';
import '../models/presets.dart';
import '../services/app_controller.dart';
import '../services/gpu_model_recommender.dart';
import '../theme/app_theme.dart';

Future<void> showOllamaGpuRecommenderDialog(BuildContext context, AppController controller) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AnimatedBuilder(
      animation: controller,
      builder: (ctx, _) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.memory_rounded, color: AppTheme.primary, size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'GPU 맞춤 로컬 AI 모델 추천 · 변경',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 640,
          child: SingleChildScrollView(
            child: OllamaGpuRecommenderSection(controller: controller),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('닫기'),
          ),
        ],
      ),
    ),
  );
}

class OllamaGpuRecommenderSection extends StatelessWidget {
  final AppController controller;

  const OllamaGpuRecommenderSection({
    super.key,
    required this.controller,
  });

  List<OllamaModelRecommendation> _effectiveRecommendations() {
    final status = controller.ollamaStatus;
    if (status.recommendations.isNotEmpty) return status.recommendations;
    final gpu = status.gpuInfo ?? const GpuHardwareInfo();
    return GpuModelRecommender.classifyAndRecommend(
      gpu: gpu,
      installedModels: status.installedModels,
      activeModel: controller.settings.ollamaModel,
    );
  }

  Future<void> _openCustomModelDialog(BuildContext context) async {
    final textCtrl = TextEditingController(text: controller.settings.ollamaModel);
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('직접 Ollama 모델 태그 입력', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: '모델 태그',
            hintText: '예: qwen3:8b, gemma4:e4b, gemma3:12b',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('취소')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(textCtrl.text.trim()),
            child: const Text('적용'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (chosen == null || chosen.isEmpty || !context.mounted) return;
    final isInstalled = OllamaStatus.modelListContains(controller.ollamaStatus.installedModels, chosen);
    final msg = isInstalled || !controller.ollamaStatus.ollamaAvailable
        ? await controller.selectOllamaModel(chosen)
        : await controller.pullOllamaModel(chosen);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final status = controller.ollamaStatus;
    final gpu = status.gpuInfo;
    final recs = _effectiveRecommendations();
    final recLowerSet = recs.map((r) => r.model.toLowerCase()).toSet();
    final extraInstalled = status.installedModels
        .where((m) => !recLowerSet.contains(m.toLowerCase()))
        .toList();

    final gpuTitle = (gpu != null && gpu.detected)
        ? '내 그래픽카드: ${gpu.gpuName}'
        : '내 그래픽카드: 자동 진단 대기 중';
    final vramBadge = (gpu != null && gpu.detected)
        ? (gpu.isDiscrete
            ? '전용 VRAM ${gpu.vramDisplayGb} (${gpu.vramMb} MiB)'
            : '내장 그래픽 (공유 메모리)')
        : '사양 감지 필요';
    final ramBadge = (gpu != null && gpu.systemRamMb > 0)
        ? '시스템 RAM ${gpu.systemRamDisplayGb}'
        : null;

    return Container(
      key: const Key('ollama_gpu_recommender_section'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hardware Diagnosis Header
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.memory_rounded, size: 17, color: AppTheme.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      gpuTitle,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                onPressed: controller.checkingOllama
                    ? null
                    : () => controller.checkOllamaStatus(refreshHardware: true),
                icon: controller.checkingOllama
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 15),
                label: const Text('다시 감지', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _specChip(vramBadge, const Color(0xFFEFF6FF), AppTheme.primary, const Color(0xFFBFDBFE)),
              if (ramBadge != null)
                _specChip(ramBadge, AppTheme.surfaceElevated, AppTheme.textSecondary, AppTheme.surfaceBorder),
            ],
          ),
          if (gpu != null && gpu.tierSummary.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              gpu.tierSummary,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Tiered Recommendation Cards
          ...recs.map((rec) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildRecommendationCard(context, rec),
              )),

          // Extra installed models + custom model tag button
          if (extraInstalled.isNotEmpty) ...[
            const SizedBox(height: 4),
            const Text(
              '추가 설치된 모델',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: extraInstalled.map((m) {
                final isActive = m.toLowerCase() == controller.settings.ollamaModel.toLowerCase();
                return ActionChip(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: isActive ? const Color(0xFFECFDF5) : AppTheme.surfaceElevated,
                  side: BorderSide(color: isActive ? const Color(0xFFA7F3D0) : AppTheme.surfaceBorder),
                  label: Text(
                    isActive ? '✓ $m' : m,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isActive ? AppTheme.success : AppTheme.textPrimary,
                    ),
                  ),
                  onPressed: () async {
                    final msg = await controller.selectOllamaModel(m);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => _openCustomModelDialog(context),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: AppTheme.textSecondary,
                side: const BorderSide(color: AppTheme.surfaceBorder),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text('직접 모델 태그 입력', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationCard(BuildContext context, OllamaModelRecommendation rec) {
    final isPullingThis = controller.pullingOllamaModel && controller.pullingModelName == rec.model;
    final palette = _tierColors(rec.tier);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: rec.isActive ? const Color(0xFFF0FDF4) : AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: rec.isActive ? const Color(0xFF86EFAC) : AppTheme.surfaceBorder,
          width: rec.isActive ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _specChip(rec.tierLabel, palette.bg, palette.fg, palette.border),
                  Text(
                    rec.displayName,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                  ),
                  Text(
                    rec.model,
                    style: const TextStyle(
                      fontFamily: 'Consolas',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: [
                  _specChip(
                    '${rec.sizeGb.toStringAsFixed(1)} GB',
                    Colors.white,
                    AppTheme.textSecondary,
                    AppTheme.surfaceBorder,
                  ),
                  _specChip(
                    rec.fitLabel,
                    Colors.white,
                    rec.fitType == 'gpu_full' ? AppTheme.primary : AppTheme.warningDark,
                    AppTheme.surfaceBorder,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            rec.summary,
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, height: 1.35),
          ),
          if (isPullingThis) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: controller.ollamaPullProgress > 0 ? controller.ollamaPullProgress : null,
                minHeight: 7,
                backgroundColor: const Color(0xFFDBEAFE),
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${controller.ollamaPullStatus} (${(controller.ollamaPullProgress * 100).toStringAsFixed(0)}%)',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: _buildActionButton(context, rec, isPullingThis),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    OllamaModelRecommendation rec,
    bool isPullingThis,
  ) {
    if (rec.isActive && rec.isInstalled) {
      return _specChip('✓ 현재 적용 중', const Color(0xFFECFDF5), const Color(0xFF047857), const Color(0xFFA7F3D0));
    }
    if (rec.isInstalled) {
      return OutlinedButton.icon(
        onPressed: () async {
          final msg = await controller.selectOllamaModel(rec.model);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        },
        style: OutlinedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          foregroundColor: AppTheme.primary,
          side: const BorderSide(color: AppTheme.primary),
          backgroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        ),
        icon: const Icon(Icons.swap_horiz_rounded, size: 15),
        label: const Text('이 모델로 전환', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
      );
    }
    return ElevatedButton.icon(
      onPressed: (!controller.ollamaStatus.ollamaAvailable || controller.pullingOllamaModel)
          ? null
          : () async {
              final msg = await controller.pullOllamaModel(rec.model);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
            },
      style: ElevatedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      ),
      icon: isPullingThis
          ? const SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.cloud_download_rounded, size: 15, color: Colors.white),
      label: Text(
        isPullingThis ? '다운로드 중...' : '다운로드 및 적용',
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
      ),
    );
  }

  ({Color bg, Color fg, Color border}) _tierColors(String tier) {
    switch (tier) {
      case 'superior':
      case 'best':
        return (
          bg: const Color(0xFFF5F3FF),
          fg: const Color(0xFF6D28D9),
          border: const Color(0xFFDDD6FE),
        );
      case 'lightweight':
        return (
          bg: const Color(0xFFECFDF5),
          fg: const Color(0xFF047857),
          border: const Color(0xFFA7F3D0),
        );
      case 'recommended':
      case 'recommended_alt':
      default:
        return (
          bg: const Color(0xFFEFF6FF),
          fg: const Color(0xFF1D4ED8),
          border: const Color(0xFFBFDBFE),
        );
    }
  }

  Widget _specChip(String text, Color bg, Color fg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}

class OllamaSetupCard extends StatelessWidget {
  final AppController controller;
  final bool compact;

  const OllamaSetupCard({
    super.key,
    required this.controller,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final status = controller.ollamaStatus;
    final model = controller.settings.ollamaModel;
    final gpu = status.gpuInfo;

    if (status.isReady) {
      return Container(
        key: const Key('ollama_ready_banner'),
        padding: EdgeInsets.symmetric(horizontal: 13, vertical: compact ? 8 : 10),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFA7F3D0)),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_rounded, size: 17, color: AppTheme.success),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    gpu != null && gpu.detected
                        ? '✓ 로컬 AI 준비 완료 ($model · ${gpu.gpuName} ${gpu.vramDisplayGb}) · VRAM 즉시 반환 활성'
                        : '✓ 로컬 AI 준비 완료 ($model) · VRAM 즉시 반환 활성',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF065F46),
                    ),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed: () => showOllamaGpuRecommenderDialog(context, controller),
                  icon: const Icon(Icons.memory_rounded, size: 15),
                  label: const Text('GPU 맞춤 모델 추천 · 변경', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
                TextButton.icon(
                  onPressed: controller.checkingOllama ? null : () => controller.checkOllamaStatus(refreshHardware: true),
                  icon: const Icon(Icons.refresh_rounded, size: 15),
                  label: const Text('상태 새로고침', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final needsModelOnly = status.ollamaAvailable && !status.ollamaModelPulled;
    final title = needsModelOnly
        ? '로컬 AI 모델 다운로드 필요 ($model)'
        : (status.ollamaInstalled
            ? 'Ollama가 설치되어 있지만 실행 중이 아닙니다'
            : '로컬 AI (Ollama) 설치 · 모델 준비 가이드');
    final desc = needsModelOnly
        ? 'Ollama 서버는 실행 중입니다. 아래 내 GPU 맞춤 추천 모델 중 하나를 선택해 원클릭으로 다운로드하세요.'
        : 'AI 신규 문제 생성을 사용하려면 Ollama를 설치하고 실행해 주세요. (기본 46문항 풀기는 Ollama 없이도 100% 작동합니다.)';

    return ClipRRect(
      key: const Key('ollama_setup_guide_card'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          border: Border.all(color: const Color(0xFFFDE68A)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: AppTheme.warning),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_outlined, size: 18, color: AppTheme.warningDark),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: '상태 새로고침',
                            visualDensity: VisualDensity.compact,
                            onPressed: controller.checkingOllama
                                ? null
                                : () => controller.checkOllamaStatus(refreshHardware: true),
                            icon: controller.checkingOllama
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 18, color: Color(0xFF92400E)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        desc,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB45309),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (!needsModelOnly) ...[
                            ElevatedButton.icon(
                              onPressed: controller.launchOllamaInstaller,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              icon: const Icon(Icons.download_rounded, size: 15, color: Colors.white),
                              label: const Text('Ollama 공식 설치'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final msg = await controller.runWingetInstallOllama();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppTheme.textPrimary,
                                side: const BorderSide(color: AppTheme.surfaceBorder),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              icon: const Icon(Icons.terminal_rounded, size: 15),
                              label: const Text('winget 자동 설치'),
                            ),
                            if (status.ollamaInstalled)
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final msg = await controller.startLocalOllamaServe();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppTheme.primary,
                                  side: const BorderSide(color: AppTheme.primary),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                                label: const Text('Ollama 실행'),
                              ),
                          ],
                          if (compact)
                            ElevatedButton.icon(
                              onPressed: () => showOllamaGpuRecommenderDialog(context, controller),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEFF6FF),
                                foregroundColor: AppTheme.primary,
                                elevation: 0,
                                side: const BorderSide(color: Color(0xFF93C5FD)),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                              icon: const Icon(Icons.memory_rounded, size: 15, color: AppTheme.primary),
                              label: const Text('GPU 맞춤 모델 추천 · 변경'),
                            ),
                          OutlinedButton.icon(
                            onPressed: controller.checkingOllama
                                ? null
                                : () => controller.checkOllamaStatus(refreshHardware: true),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppTheme.textSecondary,
                              side: const BorderSide(color: AppTheme.surfaceBorder),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 15),
                            label: const Text('상태 새로고침'),
                          ),
                        ],
                      ),
                      if (!compact) ...[
                        const SizedBox(height: 12),
                        OllamaGpuRecommenderSection(controller: controller),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
