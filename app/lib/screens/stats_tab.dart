import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/stats_charts.dart';

class StatsTab extends StatefulWidget {
  final AppController controller;

  const StatsTab({super.key, required this.controller});

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  String _period = 'week';

  @override
  Widget build(BuildContext context) {
    final stats = widget.controller.stats;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPc = constraints.maxWidth >= 900;

        if (!isPc) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMobileHeader(),
                const SizedBox(height: 12),
                if (widget.controller.loadingStats && stats == null)
                  const Center(child: Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator()))
                else if (stats == null)
                  _buildOfflineCard()
                else ...[
                  _buildRoastBanner(stats),
                  const SizedBox(height: 12),
                  WeeklyStackedBarChart(items: stats.weeklyDaily),
                  const SizedBox(height: 12),
                  HourlyHeatmapChart(hourlyActivity: stats.hourlyActivity),
                  const SizedBox(height: 12),
                  _buildSubjectMatrixPanel(stats),
                  const SizedBox(height: 12),
                  _buildRecentLogsTable(stats.recentLogs, isPc: false),
                ],
              ],
            ),
          );
        }

        return Container(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          margin: const EdgeInsets.fromLTRB(6, 14, 14, 14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDCE3EC)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _buildPcHeader(),
              Expanded(
                child: widget.controller.loadingStats && stats == null
                    ? const Center(child: CircularProgressIndicator())
                    : stats == null
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: _buildOfflineCard(),
                          )
                        : SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildRoastBanner(stats),
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 55,
                                      child: Column(
                                        children: [
                                          WeeklyStackedBarChart(items: stats.weeklyDaily),
                                          const SizedBox(height: 10),
                                          HourlyHeatmapChart(hourlyActivity: stats.hourlyActivity),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      flex: 45,
                                      child: _buildSubjectMatrixPanel(stats),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildRecentLogsTable(stats.recentLogs, isPc: true),
                              ],
                            ),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPcHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.hairline)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '팩폭 통계',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: -0.4),
                ),
                SizedBox(height: 2),
                Text(
                  '주간 방어 기록, 무시하기 도망 횟수, 시간대별 딴짓 집중 패턴을 가감 없이 집계합니다',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: widget.controller.loadStats,
            tooltip: '새로고침',
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textSecondary),
          ),
          const SizedBox(width: 8),
          _buildPeriodSegmented(),
        ],
      ),
    );
  }

  Widget _buildMobileHeader() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE3EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('팩폭 통계', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                onPressed: widget.controller.loadStats,
                icon: const Icon(Icons.refresh_rounded, color: AppTheme.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildPeriodSegmented(),
        ],
      ),
    );
  }

  Widget _buildPeriodSegmented() {
    const items = [
      ('week', '이번 주'),
      ('month', '최근 30일'),
      ('all', '전체'),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.bg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items.map((e) {
          final active = _period == e.$1;
          return InkWell(
            borderRadius: BorderRadius.circular(7),
            onTap: () => setState(() => _period = e.$1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: active ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                boxShadow: active
                    ? [BoxShadow(color: AppTheme.textPrimary.withValues(alpha: 0.08), blurRadius: 2)]
                    : null,
              ),
              child: Text(
                e.$2,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? AppTheme.primary : AppTheme.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOfflineCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: const Text(
        '통계 데이터를 불러올 수 없습니다. 백엔드 연결 상태를 확인하세요.',
        style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildRoastBanner(StatsSummary stats) {
    final totalGate = stats.defendedCount + stats.weekSkipCount;
    final rate = totalGate > 0
        ? (stats.defendedCount / totalGate * 100)
        : stats.weekAccuracy.clamp(0.0, 100.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: AppTheme.warning),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '“${stats.roastMessage}”',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF78350F),
                            height: 1.4,
                          ),
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(left: 16),
                        padding: const EdgeInsets.only(left: 16),
                        decoration: const BoxDecoration(
                          border: Border(left: BorderSide(color: Color(0xFFFDE68A))),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${rate.toStringAsFixed(1)}%',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.success, height: 1.1),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '정당 방어 성공률 (${stats.defendedCount}/$totalGate)',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                            ),
                          ],
                        ),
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

  Widget _buildSubjectMatrixPanel(StatsSummary stats) {
    const subjects = [
      ('CS', '컴퓨터공학', '페이지 교체 · B+Tree 분할'),
      ('Physics', '물리학', '보존 법칙 · 전자기 · 열역학'),
      ('Quantum', '양자컴퓨터', '벨 상태 · 그로버 · 쇼어 · QEC'),
      ('Japanese', '일본어', '수주생산 통판어휘 · 경어'),
      ('English', '영어', 'PR 리뷰 숙어 · 약형 발음'),
    ];

    double avgPct = 0;
    var cnt = 0;
    for (final s in subjects) {
      final st = stats.bySubject[s.$1];
      if (st != null && st.solved > 0) {
        avgPct += st.accuracy * 100;
        cnt++;
      }
    }
    final avgLabel = cnt > 0
        ? '${(avgPct / cnt).toStringAsFixed(1)}%'
        : '${stats.weekAccuracy.clamp(0.0, 100.0).toStringAsFixed(1)}%';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '4대 과목 숙련도 & 약점 진단',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Text(
                  '평균 $avgLabel',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppTheme.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.95,
            ),
            itemCount: subjects.length,
            itemBuilder: (_, i) {
              final s = subjects[i];
              final stat = stats.bySubject[s.$1];
              final acc = (stat?.accuracy ?? 0.0).clamp(0.0, 1.0);
              final pct = (acc * 100).round();
              final Color accent;
              if (pct >= 85) {
                accent = AppTheme.success;
              } else if (pct > 0 && pct < 70) {
                accent = AppTheme.warning;
              } else {
                accent = AppTheme.primary;
              }
              return Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            s.$2,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '$pct%',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: accent),
                        ),
                      ],
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: acc,
                        minHeight: 7,
                        backgroundColor: AppTheme.hairline,
                        color: accent,
                      ),
                    ),
                    Text(
                      (stat != null && (stat.wrong > 0 || stat.dontKnow > 0))
                          ? '오답 ${stat.wrong} · 모르겠음 ${stat.dontKnow}'
                          : '취약: ${s.$3}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _MiniKpi('${stats.defendedCount}회', '방어 성공')),
              const SizedBox(width: 8),
              Expanded(child: _MiniKpi('${stats.weekSolved}문제', '주간 풀이')),
              const SizedBox(width: 8),
              Expanded(child: _MiniKpi('${stats.todaySkipCount}회', '오늘 도망')),
              const SizedBox(width: 8),
              Expanded(child: _MiniKpi('${stats.weekDontKnow}문제', '모르겠음 (복습행)')),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Text(
              '다음 주 전략: 22:00 이후 방어 시 취약 과목 집중 출제 가중치를 1.4배로 상향합니다. (오늘 게임 취소 ${stats.todayGameCancelled}회 · 강행 ${stats.todayGameProceeded}회)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E3A8A), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentLogsTable(List<RecentActivityLog> logs, {required bool isPc}) {
    final rows = logs.take(6).toList();
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceElevated,
              border: Border(bottom: BorderSide(color: AppTheme.hairline)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '최근 게이트 방어 & 게임 실행 알림 로그',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
                Text(
                  '최근 ${rows.length}건 표시',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                '아직 기록된 최근 활동 로그가 없습니다.',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            )
          else if (!isPc)
            Column(
              children: rows.map((log) {
                final badge = _logBadge(log.kind);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(log.target, style: const TextStyle(fontFamily: 'Consolas', fontSize: 12.5, fontWeight: FontWeight.w700)),
                          Text(log.time, style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          _badgeChip(badge.$1, badge.$2, badge.$3, badge.$4),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(log.detail, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            )
          else
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppTheme.hairline)),
                  ),
                  child: const Row(
                    children: [
                      SizedBox(width: 110, child: Text('시각', style: _thStyle)),
                      SizedBox(width: 190, child: Text('대상 앱 / 도메인', style: _thStyle)),
                      SizedBox(width: 145, child: Text('게이트 경로', style: _thStyle)),
                      SizedBox(width: 175, child: Text('결과', style: _thStyle)),
                      Expanded(child: Text('비고', style: _thStyle)),
                    ],
                  ),
                ),
                ...rows.asMap().entries.map((entry) {
                  final log = entry.value;
                  final isLast = entry.key == rows.length - 1;
                  final badge = _logBadge(log.kind);
                  final route = log.target.toLowerCase().endsWith('.exe')
                      ? 'Windows 확인 알림'
                      : (log.target.contains('.') ? 'Chrome 게이트' : '퀴즈 세션');
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: Text(log.time, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                        ),
                        SizedBox(
                          width: 190,
                          child: Text(
                            log.target,
                            style: const TextStyle(fontFamily: 'Consolas', fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(
                          width: 145,
                          child: Text(route, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                        ),
                        SizedBox(
                          width: 175,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _badgeChip(badge.$1, badge.$2, badge.$3, badge.$4),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            log.detail,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: log.kind == 'skipped' ? const Color(0xFFB45309) : AppTheme.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }

  static const _thStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF64748B));

  (String, Color, Color, Color) _logBadge(String kind) {
    switch (kind) {
      case 'dont_know':
        return ('모르겠음 → 복습장', const Color(0xFF4338CA), const Color(0xFFEEF2FF), const Color(0xFFC7D2FE));
      case 'skipped':
        return ('무시하기 도망', const Color(0xFFB45309), const Color(0xFFFFFBEB), const Color(0xFFFDE68A));
      case 'game_proceeded':
        return ('게임 실행 강행', AppTheme.danger, const Color(0xFFFEF2F2), const Color(0xFFFECACA));
      case 'game_cancelled':
        return ('실행 취소 → 퀴즈', AppTheme.primary, const Color(0xFFEFF6FF), const Color(0xFFBFDBFE));
      default:
        return ('방어 성공', AppTheme.success, const Color(0xFFECFDF5), const Color(0xFFA7F3D0));
    }
  }

  Widget _badgeChip(String label, Color fg, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}

class _MiniKpi extends StatelessWidget {
  final String value;
  final String label;

  const _MiniKpi(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
          const SizedBox(height: 1),
          Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
        ],
      ),
    );
  }
}
