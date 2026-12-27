import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Splits a prompt containing a fenced code block (```...```) into
/// `(leadingText, codeText, trailingText)`.
({String before, String? code, String after}) extractCodeBlock(String prompt) {
  final start = prompt.indexOf('```');
  if (start == -1) return (before: prompt, code: null, after: '');
  final end = prompt.indexOf('```', start + 3);
  if (end == -1) return (before: prompt, code: null, after: '');

  final before = prompt.substring(0, start).trim();
  var rawCode = prompt.substring(start + 3, end);
  final firstNl = rawCode.indexOf('\n');
  if (firstNl != -1) {
    final maybeLang = rawCode.substring(0, firstNl).trim();
    if (maybeLang.length <= 12 && !maybeLang.contains(' ')) {
      rawCode = rawCode.substring(firstNl + 1);
    }
  }
  final after = prompt.substring(end + 3).trim();
  return (before: before, code: rawCode.trimRight(), after: after);
}

class CsCodeViewer extends StatelessWidget {
  final String code;

  const CsCodeViewer({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    final lines = code.split('\n');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.codeBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(lines.length, (i) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontFamily: 'Consolas',
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                  Text(
                    lines[i],
                    style: const TextStyle(
                      fontFamily: 'Consolas',
                      fontSize: 13,
                      height: 1.45,
                      color: AppTheme.codeText,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class CsArchitectureStrip extends StatelessWidget {
  final bool isHashTopic;

  const CsArchitectureStrip({super.key, this.isHashTopic = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('cs_architecture_diagram'),
      width: double.infinity,
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: CustomPaint(
        painter: _CsDiagramPainter(isHashTopic: isHashTopic),
      ),
    );
  }
}

class _CsDiagramPainter extends CustomPainter {
  final bool isHashTopic;

  _CsDiagramPainter({required this.isHashTopic});

  @override
  void paint(Canvas canvas, Size size) {
    final labels = isHashTopic
        ? ['Key', 'hash(k)', 'Bucket[i]', 'Probe / Chain']
        : ['Virtual Addr', 'TLB Cache', 'Page Table', 'Phys Frame'];
    const gap = 24.0;
    final boxW = ((size.width - gap * (labels.length - 1)) / labels.length).clamp(64.0, 220.0);
    final totalW = boxW * labels.length + gap * (labels.length - 1);
    final startX = (size.width - totalW) / 2;
    const boxH = 38.0;
    final y = (size.height - boxH) / 2;

    final boxPaint = Paint()..color = AppTheme.surface;
    final borderPaint = Paint()
      ..color = AppTheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final arrowPaint = Paint()
      ..color = AppTheme.textSecondary
      ..strokeWidth = 1.6;

    for (var i = 0; i < labels.length; i++) {
      final x = startX + i * (boxW + gap);
      final rrect = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, boxW, boxH), const Radius.circular(8));
      canvas.drawRRect(rrect, boxPaint);
      canvas.drawRRect(rrect, borderPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: boxW - 8);
      tp.paint(canvas, Offset(x + (boxW - tp.width) / 2, y + (boxH - tp.height) / 2));

      if (i < labels.length - 1) {
        final ax1 = x + boxW + 3;
        final ax2 = x + boxW + gap - 3;
        final ay = y + boxH / 2;
        canvas.drawLine(Offset(ax1, ay), Offset(ax2, ay), arrowPaint);
        canvas.drawLine(Offset(ax2 - 5, ay - 4), Offset(ax2, ay), arrowPaint);
        canvas.drawLine(Offset(ax2 - 5, ay + 4), Offset(ax2, ay), arrowPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CsDiagramPainter oldDelegate) =>
      oldDelegate.isHashTopic != isHashTopic;
}

class QuantumCircuitCard extends StatelessWidget {
  final String prompt;

  const QuantumCircuitCard({super.key, required this.prompt});

  @override
  Widget build(BuildContext context) {
    final isQuantum = prompt.contains('큐비트') ||
        prompt.contains('양자') ||
        prompt.contains('Bell') ||
        prompt.contains('벨') ||
        prompt.contains('하다마드') ||
        prompt.contains('CNOT') ||
        prompt.contains('|0') ||
        prompt.contains('|Φ') ||
        prompt.contains('Hadamard');

    return Container(
      key: const Key('physics_quantum_diagram'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isQuantum ? '양자 회로 다이어그램 · Bell State |Φ⁺⟩ = (|00⟩ + |11⟩) / √2' : '물리 벡터 · 자유물체 다이어그램',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 82,
            child: CustomPaint(
              painter: isQuantum ? _BellCircuitPainter() : _PhysicsVectorPainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BellCircuitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wirePaint = Paint()
      ..color = AppTheme.textPrimary
      ..strokeWidth = 1.6;
    final gateFill = Paint()..color = AppTheme.primary;
    final ctrlFill = Paint()..color = AppTheme.primary;

    final y0 = size.height * 0.30;
    final y1 = size.height * 0.72;
    const leftX = 48.0;
    final rightX = size.width - 54.0;

    // Labels
    _drawText(canvas, '|q₀⟩ |0⟩', Offset(0, y0 - 8), AppTheme.textPrimary, 11.5);
    _drawText(canvas, '|q₁⟩ |0⟩', Offset(0, y1 - 8), AppTheme.textPrimary, 11.5);

    // Wires
    canvas.drawLine(Offset(leftX, y0), Offset(rightX, y0), wirePaint);
    canvas.drawLine(Offset(leftX, y1), Offset(rightX, y1), wirePaint);

    // Hadamard gate [H]
    final hx = leftX + (rightX - leftX) * 0.25;
    final hRect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(hx, y0), width: 34, height: 30), const Radius.circular(6));
    canvas.drawRRect(hRect, gateFill);
    _drawText(canvas, 'H', Offset(hx - 5, y0 - 8), Colors.white, 13, bold: true);

    // CNOT control + target
    final cx = leftX + (rightX - leftX) * 0.60;
    canvas.drawLine(Offset(cx, y0), Offset(cx, y1 + 12), wirePaint);
    canvas.drawCircle(Offset(cx, y0), 5.5, ctrlFill);
    canvas.drawCircle(Offset(cx, y1), 12, Paint()..color = AppTheme.surface);
    canvas.drawCircle(
      Offset(cx, y1),
      12,
      Paint()
        ..color = AppTheme.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawLine(Offset(cx - 8, y1), Offset(cx + 8, y1), Paint()..color = AppTheme.primary..strokeWidth = 2);
    canvas.drawLine(Offset(cx, y1 - 8), Offset(cx, y1 + 8), Paint()..color = AppTheme.primary..strokeWidth = 2);

    // Measurement pill
    _drawText(canvas, '50% |00⟩', Offset(rightX + 4, y0 - 8), AppTheme.success, 10.5, bold: true);
    _drawText(canvas, '50% |11⟩', Offset(rightX + 4, y1 - 8), AppTheme.success, 10.5, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PhysicsVectorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()
      ..color = AppTheme.surfaceBorder
      ..strokeWidth = 1.4;
    final vec = Paint()
      ..color = AppTheme.primary
      ..strokeWidth = 2.4;
    final force = Paint()
      ..color = AppTheme.success
      ..strokeWidth = 2.2;

    final origin = Offset(size.width * 0.35, size.height * 0.72);
    canvas.drawLine(Offset(origin.dx - 80, origin.dy), Offset(origin.dx + 140, origin.dy), axis);
    canvas.drawLine(Offset(origin.dx, origin.dy + 12), Offset(origin.dx, 8), axis);
    canvas.drawCircle(origin, 7, Paint()..color = AppTheme.textPrimary);

    // Force arrow F
    final fEnd = Offset(origin.dx + 96, origin.dy - 36);
    canvas.drawLine(origin, fEnd, vec);
    _drawText(canvas, 'F = ma', Offset(fEnd.dx + 6, fEnd.dy - 8), AppTheme.primary, 12, bold: true);

    // mg downward hint
    final pEnd = Offset(origin.dx + 96, origin.dy);
    canvas.drawLine(origin, pEnd, force);
    _drawText(canvas, 'Fx = F cos θ', Offset(pEnd.dx - 24, pEnd.dy + 4), AppTheme.success, 11);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void _drawText(Canvas canvas, String text, Offset offset, Color color, double size, {bool bold = false}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(fontSize: size, color: color, fontWeight: bold ? FontWeight.w800 : FontWeight.w600),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, offset);
}

class MathSymbolPalette extends StatelessWidget {
  final ValueChanged<String> onInsert;

  const MathSymbolPalette({super.key, required this.onInsert});

  static const _symbols = ['|0⟩', '|1⟩', '|ψ⟩', '⊗', '1/√2', 'ħ', 'π'];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      key: const Key('math_symbol_palette'),
      spacing: 6,
      runSpacing: 6,
      children: _symbols.map((sym) {
        return ActionChip(
          label: Text(
            sym,
            style: const TextStyle(fontFamily: 'Consolas', fontSize: 13, fontWeight: FontWeight.w700),
          ),
          onPressed: () => onInsert(sym),
        );
      }).toList(),
    );
  }
}

class PhysicsReferenceSheet extends StatelessWidget {
  const PhysicsReferenceSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('물리 · 양자 공식 레퍼런스 시트', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            SizedBox(height: 10),
            Text('• Hadamard: H = (1/√2) [[1, 1], [1, -1]]', style: TextStyle(fontSize: 12.5, fontFamily: 'Consolas')),
            SizedBox(height: 4),
            Text('• Bell |Φ⁺⟩ = (|00⟩ + |11⟩) / √2', style: TextStyle(fontSize: 12.5, fontFamily: 'Consolas')),
            SizedBox(height: 4),
            Text('• 단진자 주기: T = 2π√(L / g)', style: TextStyle(fontSize: 12.5, fontFamily: 'Consolas')),
            SizedBox(height: 4),
            Text('• 광자 에너지: E = ħω = hf', style: TextStyle(fontSize: 12.5, fontFamily: 'Consolas')),
          ],
        ),
      ),
    );
  }
}

class AudioWaveformPlayer extends StatelessWidget {
  final double speed;
  final ValueChanged<double> onSpeedChanged;
  final VoidCallback onPlay;

  const AudioWaveformPlayer({
    super.key,
    required this.speed,
    required this.onSpeedChanged,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    const speeds = [0.8, 1.0, 1.2];
    return Container(
      key: const Key('english_waveform_player'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton.filled(
                onPressed: onPlay,
                icon: const Icon(Icons.play_arrow_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: CustomPaint(painter: _WaveformPainter()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: speeds.map((s) {
              final selected = (speed - s).abs() < 0.05;
              return Padding(
                padding: const EdgeInsets.only(left: 6),
                child: ChoiceChip(
                  label: Text('${s}x'),
                  selected: selected,
                  onSelected: (_) => onSpeedChanged(s),
                  visualDensity: VisualDensity.compact,
                  showCheckmark: false,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  static const _bars = [0.3, 0.55, 0.85, 0.45, 0.9, 0.6, 0.4, 0.78, 0.95, 0.5, 0.35, 0.7, 0.88, 0.42, 0.62, 0.32, 0.75, 0.58, 0.4, 0.66];

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / _bars.length;
    final barW = (step * 0.58).clamp(2.0, 6.0);
    for (var i = 0; i < _bars.length; i++) {
      final h = _bars[i] * size.height;
      final x = i * step + (step - barW) / 2;
      final y = (size.height - h) / 2;
      final color = i < 8 ? AppTheme.primary : AppTheme.surfaceBorder;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, barW, h), const Radius.circular(3)),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SpeakingDiffPreview extends StatelessWidget {
  final String target;
  final String spoken;

  const SpeakingDiffPreview({
    super.key,
    required this.target,
    required this.spoken,
  });

  @override
  Widget build(BuildContext context) {
    final targetWords = target
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toSet();
    final spokenWords = spoken.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (spokenWords.isEmpty) return const SizedBox.shrink();

    return Wrap(
      key: const Key('speaking_diff_preview'),
      spacing: 6,
      runSpacing: 6,
      children: spokenWords.map((w) {
        final clean = w.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        final matched = targetWords.contains(clean);
        final color = matched ? AppTheme.success : AppTheme.warning;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.55)),
          ),
          child: Text(
            w,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
          ),
        );
      }).toList(),
    );
  }
}

class KanjiInspectorCard extends StatelessWidget {
  final Map<String, String>? wordBlockReadings;
  final String prompt;

  const KanjiInspectorCard({
    super.key,
    required this.wordBlockReadings,
    required this.prompt,
  });

  @override
  Widget build(BuildContext context) {
    final entries = (wordBlockReadings ?? const {}).entries
        .where((e) => RegExp(r'[\u4E00-\u9FFF]').hasMatch(e.key))
        .toList();

    return Card(
      key: const Key('kanji_inspector_card'),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('한자 · 어휘 해부 인스펙터', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (entries.isEmpty)
              const Text(
                '일본어 한자 문제를 풀면 단어별 후리가나와 핵심 어휘 조합이 이곳에 표시됩니다.',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.45),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: entries.map((e) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.surfaceBorder),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(e.value, style: const TextStyle(fontSize: 10.5, color: AppTheme.primary, fontWeight: FontWeight.w700)),
                        Text(e.key, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}
