import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../theme/app_theme.dart';

class WeeklyStackedBarChart extends StatelessWidget {
  final List<DailyStat> items;

  const WeeklyStackedBarChart({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final data = items.isNotEmpty
        ? items
        : const [
            DailyStat(date: '', dayLabel: '월', solved: 0, skipped: 0),
            DailyStat(date: '', dayLabel: '화', solved: 0, skipped: 0),
            DailyStat(date: '', dayLabel: '수', solved: 0, skipped: 0),
            DailyStat(date: '', dayLabel: '목', solved: 0, skipped: 0),
            DailyStat(date: '', dayLabel: '금', solved: 0, skipped: 0),
            DailyStat(date: '', dayLabel: '토', solved: 0, skipped: 0),
            DailyStat(date: '', dayLabel: '일', solved: 0, skipped: 0),
          ];

    return Card(
      key: const Key('weekly_stacked_bar_chart'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Expanded(
                  child: Text('주간 요일별 방어 성공 vs 무시하기', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                _LegendDot(color: AppTheme.primary, label: '방어'),
                SizedBox(width: 10),
                _LegendDot(color: AppTheme.warning, label: '도망'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 160,
              child: CustomPaint(painter: _StackedBarPainter(data)),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _StackedBarPainter extends CustomPainter {
  final List<DailyStat> items;

  _StackedBarPainter(this.items);

  @override
  void paint(Canvas canvas, Size size) {
    final maxTotal = items.fold<int>(4, (acc, e) => max(acc, e.solved + e.skipped));
    const labelH = 24.0;
    final chartH = size.height - labelH - 8;
    final colW = size.width / items.length;
    final barW = (colW * 0.48).clamp(16.0, 42.0);

    final gridPaint = Paint()
      ..color = AppTheme.hairline
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, chartH), Offset(size.width, chartH), gridPaint);

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final x = i * colW + (colW - barW) / 2;
      final solvedH = (item.solved / maxTotal) * chartH;
      final skipH = (item.skipped / maxTotal) * chartH;

      // Solved bar (bottom)
      if (solvedH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, chartH - solvedH, barW, solvedH),
            const Radius.circular(5),
          ),
          Paint()..color = AppTheme.primary,
        );
      }
      // Skip bar (stacked above)
      if (skipH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, chartH - solvedH - skipH - (solvedH > 0 ? 2 : 0), barW, skipH),
            const Radius.circular(5),
          ),
          Paint()..color = AppTheme.warning,
        );
      }
      // Baseline placeholder when 0
      if (solvedH == 0 && skipH == 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, chartH - 4, barW, 4), const Radius.circular(2)),
          Paint()..color = AppTheme.hairline,
        );
      }

      final tp = TextPainter(
        text: TextSpan(
          text: item.dayLabel,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(i * colW + (colW - tp.width) / 2, chartH + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _StackedBarPainter oldDelegate) => oldDelegate.items != items;
}

class HourlyHeatmapChart extends StatelessWidget {
  final List<int> hourlyActivity;

  const HourlyHeatmapChart({super.key, required this.hourlyActivity});

  @override
  Widget build(BuildContext context) {
    final buckets = List<int>.generate(
      24,
      (i) => i < hourlyActivity.length ? hourlyActivity[i] : 0,
    );
    final maxVal = buckets.fold<int>(1, max);

    return Card(
      key: const Key('hourly_heatmap_chart'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('시간대별 집중/딴짓 히트맵 (00~23시)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 12,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 1.0,
              ),
              itemCount: 24,
              itemBuilder: (context, hour) {
                final v = buckets[hour];
                final intensity = (v / maxVal).clamp(0.0, 1.0);
                final bg = v == 0
                    ? AppTheme.surfaceElevated
                    : Color.lerp(const Color(0xFFDBEAFE), AppTheme.primary, intensity)!;
                final fg = intensity > 0.55 ? Colors.white : AppTheme.textSecondary;
                return Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: v == 0 ? AppTheme.hairline : AppTheme.primary.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    hour.toString().padLeft(2, '0'),
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
