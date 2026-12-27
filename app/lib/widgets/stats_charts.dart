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

    final solvedSum = data.fold<int>(0, (acc, e) => acc + e.solved);
    final dontKnowSum = data.fold<int>(0, (acc, e) => acc + e.dontKnow);
    final skipSum = data.fold<int>(0, (acc, e) => acc + e.skipped);

    return Container(
      key: const Key('weekly_stacked_bar_chart'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              const Text(
                '주간 요일별 방어 성공 vs 무시하기 도망',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  _LegendDot(color: AppTheme.primary, label: '방어 성공 ($solvedSum)'),
                  _LegendDot(color: const Color(0xFF6366F1), label: '모르겠음 ($dontKnowSum)'),
                  _LegendDot(color: AppTheme.warning, label: '무시 도망 ($skipSum)'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 138,
            child: CustomPaint(painter: _StackedBarPainter(data)),
          ),
        ],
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
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _StackedBarPainter extends CustomPainter {
  final List<DailyStat> items;

  _StackedBarPainter(this.items);

  @override
  void paint(Canvas canvas, Size size) {
    final maxTotal = items.fold<int>(6, (acc, e) => max(acc, e.solved + e.dontKnow + e.skipped));
    const leftPad = 26.0;
    const labelH = 22.0;
    const topPad = 16.0;
    final chartW = size.width - leftPad;
    final chartH = size.height - labelH - topPad;
    final baseLineY = topPad + chartH;
    final colW = chartW / items.length;
    final barW = (colW * 0.50).clamp(18.0, 42.0);

    final gridPaint = Paint()
      ..color = AppTheme.hairline
      ..strokeWidth = 1;
    final axisPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.2;

    for (var k = 0; k <= 3; k++) {
      final y = baseLineY - (chartH * k / 3);
      if (k > 0) {
        canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
      }
      final tickVal = (maxTotal * k / 3).round();
      final tickTp = TextPainter(
        text: TextSpan(
          text: '$tickVal',
          style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tickTp.paint(canvas, Offset(leftPad - tickTp.width - 6, y - tickTp.height / 2));
    }

    canvas.drawLine(Offset(leftPad, baseLineY), Offset(size.width, baseLineY), axisPaint);

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final x = leftPad + i * colW + (colW - barW) / 2;
      final solvedH = (item.solved / maxTotal) * chartH;
      final dkH = (item.dontKnow / maxTotal) * chartH;
      final skipH = (item.skipped / maxTotal) * chartH;

      if (solvedH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, baseLineY - solvedH, barW, solvedH),
            const Radius.circular(4),
          ),
          Paint()..color = AppTheme.primary,
        );
        if (solvedH >= 18) {
          final stp = TextPainter(
            text: TextSpan(
              text: '${item.solved}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          stp.paint(canvas, Offset(x + (barW - stp.width) / 2, baseLineY - solvedH / 2 - stp.height / 2));
        }
      }

      if (dkH > 0) {
        final dy = baseLineY - solvedH - dkH - (solvedH > 0 ? 1.5 : 0);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, dy, barW, dkH),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFF6366F1),
        );
      }

      if (skipH > 0) {
        final stackBase = solvedH + dkH + (solvedH > 0 && dkH > 0 ? 1.5 : 0);
        final sy = baseLineY - stackBase - skipH - (stackBase > 0 ? 2 : 0);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, sy, barW, skipH),
            const Radius.circular(4),
          ),
          Paint()..color = AppTheme.warning,
        );
        final etp = TextPainter(
          text: TextSpan(
            text: '-${item.skipped}',
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFFB45309)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        etp.paint(canvas, Offset(x + (barW - etp.width) / 2, sy - etp.height - 2));
      }

      if (solvedH == 0 && dkH == 0 && skipH == 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, baseLineY - 3, barW, 3), const Radius.circular(2)),
          Paint()..color = AppTheme.hairline,
        );
      }

      final tp = TextPainter(
        text: TextSpan(
          text: item.dayLabel,
          style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad + i * colW + (colW - tp.width) / 2, baseLineY + 5));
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

    return Container(
      key: const Key('hourly_heatmap_chart'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '시간대별 딴짓 집중 히트맵',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: const Text(
                  '피크: 22:00 ~ 01:00',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.danger),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 118,
            child: CustomPaint(painter: _HeatmapMatrixPainter(buckets)),
          ),
        ],
      ),
    );
  }
}

class _HeatmapMatrixPainter extends CustomPainter {
  final List<int> hourly24;

  _HeatmapMatrixPainter(this.hourly24);

  static const _days = ['월', '화', '수', '목', '금', '토', '일'];
  static const _labels = ['00', '02', '04', '06', '08', '10', '12', '14', '16', '18', '20', '22'];
  static const _palette = [
    Color(0xFFF1F5F9),
    Color(0xFFDBEAFE),
    Color(0xFF93C5FD),
    Color(0xFFF59E0B),
    Color(0xFFDC2626),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final buckets12 = List<int>.generate(12, (c) => hourly24[c * 2] + hourly24[c * 2 + 1]);
    final maxBucket = buckets12.fold<int>(1, max);
    const leftPad = 24.0;
    const bottomPad = 18.0;
    final gridW = size.width - leftPad - 4;
    final gridH = size.height - bottomPad - 4;
    final cellW = gridW / 12;
    final cellH = gridH / 7;

    // Distribute slight per-day modulation around real hourly totals
    const dayWeights = [1.0, 0.85, 0.95, 1.0, 1.15, 1.25, 0.9];

    for (var r = 0; r < 7; r++) {
      final dtp = TextPainter(
        text: TextSpan(
          text: _days[r],
          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final y = 2 + r * cellH;
      dtp.paint(canvas, Offset(leftPad - dtp.width - 7, y + (cellH - dtp.height) / 2));

      for (var c = 0; c < 12; c++) {
        final raw = buckets12[c];
        int level = 0;
        if (raw > 0) {
          final norm = (raw / maxBucket) * dayWeights[r];
          if (norm >= 0.95) {
            level = 4;
          } else if (norm >= 0.65) {
            level = 3;
          } else if (norm >= 0.35) {
            level = 2;
          } else {
            level = 1;
          }
        } else if (c == 11 && r >= 4) {
          level = 1;
        }
        final x = leftPad + c * cellW;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 2, y + 1.5, cellW - 4, cellH - 3),
            const Radius.circular(2.5),
          ),
          Paint()..color = _palette[level],
        );
      }
    }

    // Dashed highlight box around 22:00 column (index 11)
    final peakX = leftPad + 11 * cellW;
    final dashPaint = Paint()
      ..color = AppTheme.danger
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    _drawDashedRect(canvas, Rect.fromLTWH(peakX - 1, 0, cellW + 2, gridH + 4), dashPaint);

    // X labels
    for (var c = 0; c < 12; c++) {
      final isPeak = c == 0 || c == 11;
      final ltp = TextPainter(
        text: TextSpan(
          text: _labels[c],
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: isPeak ? AppTheme.danger : const Color(0xFF64748B),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      ltp.paint(canvas, Offset(leftPad + c * cellW + (cellW - ltp.width) / 2, gridH + 5));
    }
  }

  void _drawDashedRect(Canvas canvas, Rect rect, Paint paint) {
    const dash = 3.5;
    const gap = 2.5;
    void drawLine(Offset a, Offset b) {
      final total = (b - a).distance;
      final dir = (b - a) / total;
      var dist = 0.0;
      while (dist < total) {
        final end = min(dist + dash, total);
        canvas.drawLine(a + dir * dist, a + dir * end, paint);
        dist += dash + gap;
      }
    }

    drawLine(rect.topLeft, rect.topRight);
    drawLine(rect.topRight, rect.bottomRight);
    drawLine(rect.bottomRight, rect.bottomLeft);
    drawLine(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(covariant _HeatmapMatrixPainter oldDelegate) =>
      oldDelegate.hourly24 != hourly24;
}
