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
        title: const Row(
          children: [
            Icon(Icons.directions_run_rounded, color: AppTheme.warningDark),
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
        final isWide = constraints.maxWidth >= 900;

        if (isWide) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(6, 14, 14, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildMainStage(context, stretchCard: true),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 356,
                  child: _buildFullHeightRightPanel(context),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMainStage(context),
              const SizedBox(height: 14),
              _buildFullHeightRightPanel(context, fullHeight: false),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMainStage(BuildContext context, {bool stretchCard = false}) {
    final question = controller.currentQuestion;
    final silentUntil = controller.silentUntil;

    Widget stageBody;
    if (controller.loadingQuiz) {
      stageBody = const Card(
        child: Padding(
          padding: EdgeInsets.all(56),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    } else if (question != null) {
      stageBody = QuizPlayerCard(
        question: question,
        position: controller.sessionPosition,
        total: controller.sessionTotal,
        result: controller.lastResult,
        submitting: controller.submitting,
        isOfflineMode: controller.offlineModeActive,
        ttsService: controller.tts,
        sttService: controller.stt,
        onSubmit: ({userAnswer, selfGrade, spokenTranscript, dontKnow = false}) async {
          await controller.submitAnswer(
            userAnswer: userAnswer,
            selfGrade: selfGrade,
            spokenTranscript: spokenTranscript,
            dontKnow: dontKnow,
          );
        },
        onNext: () async {
          await controller.advanceToNextQuestion();
        },
        onSkip: () => _handleSkip(context),
      );
    } else {
      stageBody = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (controller.stats != null) ...[
            RoastBanner(
              message: controller.stats!.roastMessage,
              level: controller.stats!.roastLevel,
              title: '사령관 브리핑',
            ),
            const SizedBox(height: 14),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('오늘의 미션 지시', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text(
                    '과목을 고르거나 전체로 두고 바로 1세트(3문제)를 시작하세요.\n과거 오답 이력과 복수 출처 원문은 문제를 제출한 직후에만 공개됩니다.',
                    style: TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.5),
                  ),
                  if (controller.sessionError != null) ...[
                    const SizedBox(height: 10),
                    Text(controller.sessionError!, style: const TextStyle(color: AppTheme.dangerDark, fontSize: 13)),
                  ],
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        key: const Key('start_mission_button'),
                        onPressed: () => controller.startQuizSession(count: 10),
                        style: ElevatedButton.styleFrom(minimumSize: const Size(210, 52)),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('지금 당장 1세트 시작'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _handleSkip(context),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(180, 52)),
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
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (controller.activeGatePackage != null) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppTheme.dangerSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.dangerBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_rounded, color: AppTheme.dangerDark),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '집 Wi-Fi 게이트 작동 중: ${controller.activeGatePackage}\n아래 카테고리/과목/파트를 바꿔 다른 문제를 풀 수도 있으며, 완료 시 15분간 잠금이 해제됩니다.',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.dangerDark),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Compact inline subject pills bar
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.cardBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: CategoryFilterBar(
                  compact: true,
                  selectedCategory: controller.selectedCategory,
                  selectedSubject: controller.selectedSubject,
                  selectedLanguagePart: controller.selectedLanguagePart,
                  onChanged: ({required category, required subject, required languagePart}) {
                    controller.selectQuizFilter(
                      category: category,
                      subject: subject,
                      languagePart: languagePart,
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              if (silentUntil != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.warningSoft,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: AppTheme.warningBorder),
                  ),
                  child: Text(
                    '무음 ~${silentUntil.hour.toString().padLeft(2, '0')}:${silentUntil.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.warningDark),
                  ),
                ),
            ],
          ),
        ),

        if (stretchCard) Expanded(child: stageBody) else stageBody,
      ],
    );
  }

  Widget _buildFullHeightRightPanel(BuildContext context, {bool fullHeight = true}) {
    final stats = controller.stats;
    final wrongNotes = controller.wrongNotes.take(3).toList();
    final subjects = ['Japanese', 'English', 'CS', 'Physics', 'Quantum'];
    final activeSubject = controller.currentQuestion?.subjectCode ?? controller.selectedSubject;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 2x2 Today's Stats Grid matching sample_1.png
        const Text('오늘 학습 현황', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(child: _statCell('${stats?.todaySolved ?? 0}', '오늘 풀이', AppTheme.textPrimary)),
            const SizedBox(width: 8),
            Expanded(child: _statCell('${stats?.defendedCount ?? 0}', '방어 성공', AppTheme.successDark)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _statCell('${(stats?.weekAccuracy ?? 0.0).round()}%', '주간 정답률', AppTheme.primary)),
            const SizedBox(width: 8),
            Expanded(child: _statCell('${stats?.todaySkipCount ?? 0}', '오늘 도망', AppTheme.warningDark)),
          ],
        ),
        if ((stats?.todayDontKnow ?? 0) > 0 || (stats?.weekDontKnow ?? 0) > 0) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFC7D2FE)),
            ),
            child: Text(
              '모르겠음 복습행 · 오늘 ${stats?.todayDontKnow ?? 0}건 / 이번 주 ${stats?.weekDontKnow ?? 0}건',
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF4338CA)),
            ),
          ),
        ],
        const SizedBox(height: 16),

        // Subject-specific reference card (Physics/Japanese) OR Mastery bars
        if (activeSubject == 'Physics' || activeSubject == 'Quantum') ...[
          const PhysicsReferenceSheet(),
          const SizedBox(height: 16),
        ] else if (activeSubject == 'Japanese') ...[
          KanjiInspectorCard(
            wordBlockReadings: controller.currentQuestion?.wordBlockReadings,
            prompt: controller.currentQuestion?.prompt ?? '',
          ),
          const SizedBox(height: 16),
        ] else ...[
          const Text('전공 · 외국어 마스터리', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
          const SizedBox(height: 9),
          ...subjects.map((code) {
            final st = stats?.bySubject[code];
            final acc = st?.accuracy ?? 0.0;
            final pct = (acc * 100).round();
            final fillColor = pct >= 80
                ? AppTheme.success
                : pct >= 60
                    ? AppTheme.primary
                    : AppTheme.warning;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(subjectLabel(code), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      Text(st != null && st.solved > 0 ? '$pct%' : '미도전', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.primary)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: acc.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: AppTheme.hairline,
                      color: fillColor,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
        ],

        // Quick wrong-notes queue
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('다음 오답 복습 대기열', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
            if (onJumpToWrongNotes != null)
              InkWell(
                onTap: onJumpToWrongNotes,
                child: const Text('전체 보기', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (wrongNotes.isEmpty)
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppTheme.hairline),
            ),
            child: const Text('밀린 오답 복습 문제가 없습니다.', style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted)),
          )
        else
          ...wrongNotes.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => controller.launchReviewFromWrongNote(item),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppTheme.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.prompt,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        (item.wrongCount == 0 && item.dontKnowCount > 0)
                            ? '${subjectLabel(item.subjectCode)} · 모르겠음 ${item.dontKnowCount}회'
                            : (item.wrongCount > 0 && item.dontKnowCount > 0)
                                ? '${subjectLabel(item.subjectCode)} · 오답 ${item.wrongCount}회 · 모르겠음 ${item.dontKnowCount}회'
                                : '${subjectLabel(item.subjectCode)} · 오답 ${item.wrongCount}회',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: (item.wrongCount == 0 && item.dontKnowCount > 0)
                              ? const Color(0xFF4338CA)
                              : AppTheme.dangerDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        if (fullHeight) const Spacer() else const SizedBox(height: 14),

        // Bottom-pinned 1h silent mode toggle
        Container(
          padding: const EdgeInsets.only(top: 12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppTheme.hairline)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('1시간 무음 모드', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                    Text('듣기·말하기 문제를 자동으로 제외', style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted)),
                  ],
                ),
              ),
              Switch(
                key: const Key('silent_mode_switch'),
                value: controller.silentMode,
                activeThumbColor: Colors.white,
                activeTrackColor: AppTheme.primary,
                onChanged: controller.toggleSilentMode,
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      padding: const EdgeInsets.all(20),
      child: fullHeight ? content : content,
    );
  }

  Widget _statCell(String numText, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(numText, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}
