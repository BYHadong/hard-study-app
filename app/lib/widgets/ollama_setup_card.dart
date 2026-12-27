import 'package:material_ui/material_ui.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';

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

    if (status.isReady) {
      return Container(
        key: const Key('ollama_ready_banner'),
        padding: EdgeInsets.symmetric(horizontal: 13, vertical: compact ? 8 : 10),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFA7F3D0)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded, size: 17, color: AppTheme.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '✓ 로컬 AI 준비 완료 ($model) · VRAM 즉시 반환 활성',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF065F46),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: controller.checkingOllama ? null : controller.checkOllamaStatus,
              icon: const Icon(Icons.refresh_rounded, size: 15),
              label: const Text('상태 새로고침', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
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
        ? 'Ollama 서버는 실행 중입니다. 아래 버튼으로 $model 모델을 다운로드하면 AI 문제 생성이 즉시 활성화됩니다.'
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
                            onPressed: controller.checkingOllama ? null : controller.checkOllamaStatus,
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
                      if (controller.pullingOllamaModel) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: controller.ollamaPullProgress > 0 ? controller.ollamaPullProgress : null,
                            minHeight: 8,
                            backgroundColor: const Color(0xFFFDE68A),
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${controller.ollamaPullStatus} (${(controller.ollamaPullProgress * 100).toStringAsFixed(0)}%)',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.primary),
                        ),
                      ],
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
                          ] else ...[
                            ElevatedButton.icon(
                              onPressed: controller.pullingOllamaModel
                                  ? null
                                  : () async {
                                      final msg = await controller.pullOllamaModel(model);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              icon: const Icon(Icons.cloud_download_rounded, size: 15, color: Colors.white),
                              label: Text('모델 원클릭 다운로드 ($model)'),
                            ),
                          ],
                          OutlinedButton.icon(
                            onPressed: controller.checkingOllama ? null : controller.checkOllamaStatus,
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
