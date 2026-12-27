import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/roast_banner.dart';
import '../widgets/stats_charts.dart';

class StatsTab extends StatelessWidget {
  final AppController controller;

  const StatsTab({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final stats = controller.stats;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;
        final pad = isWide ? 28.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('팩폭 통계 대시보드', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      IconButton(onPressed: controller.loadStats, icon: const Icon(Icons.refresh_rounded)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (controller.loadingStats && stats == null)
                    const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                  else if (stats == null)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          '통계 데이터를 불러올 수 없습니다. 백엔드 연결 상태를 확인하세요.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  else ...[
                    RoastBanner(
                      message: stats.roastMessage,
                      level: stats.roastLevel,
                      title: '팩폭 레벨 ${stats.roastLevel}',
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      crossAxisCount: isWide ? 4 : 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: isWide ? 1.85 : 1.35,
                      children: [
                        _StatTile('오늘 풀이', '${stats.todaySolved}문제', '정답 ${stats.todayCorrect}개', AppTheme.primary),
                        _StatTile('주간 풀이', '${stats.weekSolved}문제', '정답률 ${(stats.weekAccuracy * 100).round()}%', AppTheme.secondary),
                        _StatTile('게이트 방어', '${stats.defendedCount}회', '유혹 격퇴 성공', AppTheme.success),
                        _StatTile('무시하기(도망)', '${stats.todaySkipCount}회', '이번 주 ${stats.weekSkipCount}회 / 누적 ${stats.totalSkipCount}회', AppTheme.danger),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: WeeklyStackedBarChart(items: stats.weeklyDaily)),
                          const SizedBox(width: 24),
                          Expanded(flex: 5, child: HourlyHeatmapChart(hourlyActivity: stats.hourlyActivity)),
                        ],
                      )
                    else ...[
                      WeeklyStackedBarChart(items: stats.weeklyDaily),
                      const SizedBox(height: 16),
                      HourlyHeatmapChart(hourlyActivity: stats.hourlyActivity),
                    ],
                    const SizedBox(height: 16),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: _buildSubjectBreakdown(stats)),
                          const SizedBox(width: 24),
                          Expanded(flex: 4, child: _buildGameOutcomeCard(stats)),
                        ],
                      )
                    else ...[
                      _buildGameOutcomeCard(stats),
                      const SizedBox(height: 16),
                      _buildSubjectBreakdown(stats),
                    ],
                    const SizedBox(height: 16),
                    _buildRecentLogs(stats.recentLogs),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGameOutcomeCard(StatsSummary stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.sports_esports_rounded, color: AppTheme.accentPink),
                SizedBox(width: 8),
                Text('오늘 게임 실행 알림 결과', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _MiniOutcome('강행', '${stats.todayGameProceeded}회', AppTheme.danger)),
                const SizedBox(width: 12),
                Expanded(child: _MiniOutcome('취소하고 공부', '${stats.todayGameCancelled}회', AppTheme.success)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectBreakdown(StatsSummary stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('과목별 정답률', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            if (stats.bySubject.isEmpty)
              const Text('아직 과목별 기록이 없습니다.', style: TextStyle(color: AppTheme.textSecondary))
            else
              ...stats.bySubject.entries.map((entry) {
                final pct = (entry.value.accuracy * 100).round();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(subjectLabel(entry.key), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          Text(
                            '${entry.value.correct} / ${entry.value.solved} ($pct%)',
                            style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: entry.value.accuracy.clamp(0.0, 1.0),
                        backgroundColor: AppTheme.surfaceElevated,
                        color: AppTheme.primary,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentLogs(List<RecentActivityLog> logs) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('최근 게이트 방어 & 게임 실행 로그', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (logs.isEmpty)
              const Text('아직 기록된 최근 활동 로그가 없습니다.', style: TextStyle(color: AppTheme.textSecondary))
            else
              ...logs.take(8).map((log) {
                final color = log.kind == 'skipped' || log.kind == 'game_proceeded'
                    ? AppTheme.warning
                    : AppTheme.success;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.hairline),
                  ),
                  child: Row(
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 64,
                        child: Text(log.time, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      ),
                      Expanded(
                        child: Text(
                          '${log.target} · ${log.detail}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color color;

  const _StatTile(this.label, this.value, this.sub, this.color);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _MiniOutcome extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniOutcome(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
