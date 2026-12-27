import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/quiz_player_card.dart';
import '../widgets/roast_banner.dart';
import '../widgets/subject_chips.dart';
import '../widgets/subject_visuals.dart';

class CommanderTab extends StatelessWidget {
  final AppController controller;
  final VoidCallback? onJumpToWrongNotes;

  const CommanderTab({
    super.key,
    required this.controller,
    this.onJumpToWrongNotes,
  });

  Future<void> _handleSkip(BuildContext context) async {
    final res = await controller.skipCurrentGate();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Row(
          children: [
            Icon(Icons.directions_run_rounded, color: AppTheme.warning),
            SizedBox(width: 8),
            Text('도망 기록 저장됨'),
          ],
        ),
        content: Text(
          '${res.roastMessage}\n\n오늘 도망친 횟수: ${res.todaySkipCount}회 · 이번 주: ${res.weekSkipCount}회',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('알겠어, 반성함'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;
        final pad = isWide ? 28.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1680),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: _buildMainStage(context)),
                        const SizedBox(width: 24),
                        Expanded(flex: 4, child: _buildSidePanel(context)),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMainStage(context),
                        const SizedBox(height: 18),
                        _buildSidePanel(context),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainStage(BuildContext context) {
    final question = controller.currentQuestion;
    final silentUntil = controller.silentUntil;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (controller.activeGatePackage != null) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.danger.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.danger.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_rounded, color: AppTheme.danger),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '집 Wi-Fi 게이트 작동 중: ${controller.activeGatePackage}\n문제를 풀면 15분간 잠금이 해제됩니다.',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Subject filter chips + compact silent toggle
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          controller.online ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                          size: 18,
                          color: controller.online ? AppTheme.success : AppTheme.warning,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          controller.online
                              ? '백엔드 연결됨 (문제 ${controller.health?.questionCount ?? 0}개)'
                              : '오프라인 모드 (팩 ${controller.packCount}개)',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          controller.silentMode ? Icons.volume_off_rounded : Icons.mic_rounded,
                          size: 18,
                          color: controller.silentMode ? AppTheme.warning : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          silentUntil != null
                              ? '무음 (~${silentUntil.hour.toString().padLeft(2, '0')}:${silentUntil.minute.toString().padLeft(2, '0')})'
                              : '지금은 말 못 해 (1시간 무음)',
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        const SizedBox(width: 6),
                        Switch(
                          key: const Key('silent_mode_switch'),
                          value: controller.silentMode,
                          onChanged: controller.toggleSilentMode,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SubjectChips(
                  selectedCode: controller.selectedSubject,
                  onSelected: controller.setSelectedSubject,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        if (controller.loadingQuiz)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(56),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (question != null)
          QuizPlayerCard(
            question: question,
            position: controller.sessionPosition,
            total: controller.sessionTotal,
            result: controller.lastResult,
            submitting: controller.submitting,
            isOfflineMode: controller.offlineModeActive,
            ttsService: controller.tts,
            sttService: controller.stt,
            onSubmit: ({userAnswer, selfGrade, spokenTranscript}) async {
              await controller.submitAnswer(
                userAnswer: userAnswer,
                selfGrade: selfGrade,
                spokenTranscript: spokenTranscript,
              );
            },
            onNext: () async {
              await controller.advanceToNextQuestion();
            },
            onSkip: () => _handleSkip(context),
          )
        else ...[
          if (controller.stats != null) ...[
            RoastBanner(
              message: controller.stats!.roastMessage,
              level: controller.stats!.roastLevel,
              title: '사령관 브리핑',
            ),
            const SizedBox(height: 16),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '오늘의 미션 지시',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '복잡한 계획 세우기는 끝! 과목을 고르거나 전체로 두고 바로 1세트(3문제)를 시작하세요.\n과거에 틀린 이력은 문제를 제출한 직후에만 공개되며, 힌트와 한자 후리가나는 정답을 가리지 않고 따로 열 수 있습니다.',
                    style: TextStyle(fontSize: 14.5, color: AppTheme.textSecondary, height: 1.55),
                  ),
                  if (controller.sessionError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      controller.sessionError!,
                      style: const TextStyle(color: AppTheme.danger, fontSize: 13.5),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      ElevatedButton.icon(
                        key: const Key('start_mission_button'),
                        onPressed: () => controller.startQuizSession(count: 3),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(220, 56),
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('지금 당장 1세트 시작'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _handleSkip(context),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(190, 56)),
                        icon: const Icon(Icons.directions_run_rounded, size: 18),
                        label: const Text('오늘은 무시하기 (건너뛰기)'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSidePanel(BuildContext context) {
    final stats = controller.stats;
    final wrongNotes = controller.wrongNotes.take(4).toList();
    final subjects = ['Japanese', 'English', 'CS', 'Physics'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Today's Progress
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '오늘 학습 현황',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: '오늘 풀이',
                        value: '${stats?.todaySolved ?? 0}',
                        color: AppTheme.primaryBright,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        label: '방어 성공',
                        value: '${stats?.defendedCount ?? 0}',
                        color: AppTheme.success,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        label: '오늘 도망',
                        value: '${stats?.todaySkipCount ?? 0}',
                        color: AppTheme.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '주간 정답률 ${((stats?.weekAccuracy ?? 0.0) * 100).round()}% · 누적 문제 ${controller.health?.questionCount ?? controller.packCount}개',
                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Subject Mastery
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '전공 / 외국어 마스터리',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                ...subjects.map((code) {
                  final st = stats?.bySubject[code];
                  final acc = st?.accuracy ?? 0.0;
                  final solved = st?.solved ?? 0;
                  final pct = (acc * 100).round();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              subjectLabel(code),
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              solved > 0 ? '$pct% ($solved풀이)' : '미도전',
                              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: acc.clamp(0.0, 1.0),
                          backgroundColor: AppTheme.surfaceElevated,
                          color: _subjectColor(code),
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Subject-specialized side helper card
        if (controller.currentQuestion?.subjectCode == 'Physics' ||
            controller.selectedSubject == 'Physics') ...[
          const PhysicsReferenceSheet(),
          const SizedBox(height: 16),
        ] else if (controller.currentQuestion?.subjectCode == 'Japanese' ||
            controller.selectedSubject == 'Japanese') ...[
          KanjiInspectorCard(
            wordBlockReadings: controller.currentQuestion?.wordBlockReadings,
            prompt: controller.currentQuestion?.prompt ?? '',
          ),
          const SizedBox(height: 16),
        ],

        // Quick Wrong-Notes Preview
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '다음 오답 복습 대기열',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    if (onJumpToWrongNotes != null)
                      TextButton(
                        onPressed: onJumpToWrongNotes,
                        child: const Text('전체 보기'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (wrongNotes.isEmpty)
                  const Text(
                    '현재 밀린 오답 복습 문제가 없습니다. 새 세트를 시작해 보세요!',
                    style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.45),
                  )
                else
                  ...wrongNotes.map(
                    (item) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.surfaceBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${subjectLabel(item.subjectCode)} · 오답 ${item.wrongCount}회',
                                  style: const TextStyle(fontSize: 11.5, color: AppTheme.danger, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.prompt,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => controller.launchReviewFromWrongNote(item),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              minimumSize: const Size(0, 40),
                            ),
                            child: const Text('오답 바로 복습', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _subjectColor(String code) {
    switch (code) {
      case 'Japanese':
        return AppTheme.secondary;
      case 'English':
        return AppTheme.success;
      case 'CS':
        return AppTheme.primaryBright;
      case 'Physics':
        return AppTheme.accentPink;
      default:
        return AppTheme.primary;
    }
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}
