import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Subtle 24px architectural dot-grid background matching sample_1..4.png.
class DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFE2E8F0);
    const step = 24.0;
    for (double y = 12; y < size.height; y += step) {
      for (double x = 12; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Splits a prompt containing a fenced code block (```...```) into
/// `(leadingText, codeText, trailingText, lang)`.
({String before, String? code, String after, String lang}) extractCodeBlock(String prompt) {
  final start = prompt.indexOf('```');
  if (start == -1) return (before: prompt, code: null, after: '', lang: 'code');
  final end = prompt.indexOf('```', start + 3);
  if (end == -1) return (before: prompt, code: null, after: '', lang: 'code');

  final before = prompt.substring(0, start).trim();
  var rawCode = prompt.substring(start + 3, end);
  var lang = 'code';
  final firstNl = rawCode.indexOf('\n');
  if (firstNl != -1) {
    final maybeLang = rawCode.substring(0, firstNl).trim();
    if (maybeLang.isNotEmpty && maybeLang.length <= 12 && !maybeLang.contains(' ')) {
      lang = maybeLang;
      rawCode = rawCode.substring(firstNl + 1);
    }
  }
  final after = prompt.substring(end + 3).trim();
  return (before: before, code: rawCode.trimRight(), after: after, lang: lang);
}

class CsCodeViewer extends StatelessWidget {
  final String code;
  final String lang;

  const CsCodeViewer({
    super.key,
    required this.code,
    this.lang = 'code',
  });

  @override
  Widget build(BuildContext context) {
    final lines = code.split('\n');
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.codeBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppTheme.codeHeader),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            color: AppTheme.codeHeader,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'snippet.$lang',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFCBD5E1)),
                ),
                Text(
                  '${lines.length} lines',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(lines.length, (i) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          '${i + 1}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontFamily: 'Consolas',
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        lines[i],
                        style: const TextStyle(
                          fontFamily: 'Consolas',
                          fontSize: 12.5,
                          height: 1.48,
                          color: AppTheme.codeText,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isHashTopic ? '아키텍처 다이어그램 · 해시 버킷 & 충돌 프로빙' : '아키텍처 다이어그램 · 주소 변환 / 파이프라인',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF334155)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 68,
            child: CustomPaint(painter: _CsDiagramPainter(isHashTopic: isHashTopic)),
          ),
        ],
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
    const gap = 20.0;
    final boxW = ((size.width - gap * (labels.length - 1)) / labels.length).clamp(58.0, 220.0);
    final totalW = boxW * labels.length + gap * (labels.length - 1);
    final startX = (size.width - totalW) / 2;
    const boxH = 40.0;
    final y = (size.height - boxH) / 2;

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
      canvas.drawRRect(rrect, Paint()..color = i == 1 ? AppTheme.primarySoft : AppTheme.surface);
      canvas.drawRRect(rrect, borderPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: i == 1 ? AppTheme.primary : AppTheme.textPrimary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: boxW - 6);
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
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isQuantum ? '양자 회로 다이어그램 · Bell State |Φ⁺⟩ = (|00⟩ + |11⟩) / √2' : '물리 벡터 · 자유물체 다이어그램',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.primary),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 84,
            child: CustomPaint(
              painter: isQuantum ? _BellCircuitPainter() : _PhysicsVectorPainter(),
            ),
          ),
          if (isQuantum) ...[
            const SizedBox(height: 8),
            const Divider(height: 1, color: AppTheme.hairline),
            const SizedBox(height: 8),
            Row(
              children: [
                _probBar('|00⟩', 0.50, '50%', AppTheme.primary),
                const SizedBox(width: 8),
                _probBar('|01⟩', 0.0, '0%', AppTheme.surfaceBorder),
                const SizedBox(width: 8),
                _probBar('|10⟩', 0.0, '0%', AppTheme.surfaceBorder),
                const SizedBox(width: 8),
                _probBar('|11⟩', 0.50, '50%', AppTheme.success),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _probBar(String state, double frac, String pct, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(state, style: const TextStyle(fontFamily: 'Consolas', fontSize: 10.5, fontWeight: FontWeight.w700)),
              Text(pct, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: frac > 0 ? color : AppTheme.textMuted)),
            ],
          ),
          const SizedBox(height: 3),
          Container(
            height: 6,
            decoration: BoxDecoration(color: AppTheme.hairline, borderRadius: BorderRadius.circular(3)),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: frac.clamp(0.0, 1.0),
              child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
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
    final y0 = size.height * 0.30;
    final y1 = size.height * 0.72;
    const leftX = 50.0;
    final rightX = size.width - 54.0;

    _drawText(canvas, '|q₀⟩ |0⟩', Offset(0, y0 - 8), AppTheme.textPrimary, 11.5);
    _drawText(canvas, '|q₁⟩ |0⟩', Offset(0, y1 - 8), AppTheme.textPrimary, 11.5);

    canvas.drawLine(Offset(leftX, y0), Offset(rightX, y0), wirePaint);
    canvas.drawLine(Offset(leftX, y1), Offset(rightX, y1), wirePaint);

    final hx = leftX + (rightX - leftX) * 0.25;
    final hRect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(hx, y0), width: 34, height: 30), const Radius.circular(6));
    canvas.drawRRect(hRect, Paint()..color = AppTheme.primary);
    _drawText(canvas, 'H', Offset(hx - 5, y0 - 8), Colors.white, 13, bold: true);

    final cx = leftX + (rightX - leftX) * 0.60;
    canvas.drawLine(Offset(cx, y0), Offset(cx, y1 + 12), wirePaint);
    canvas.drawCircle(Offset(cx, y0), 5.5, Paint()..color = AppTheme.primary);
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

    _drawText(canvas, '측정 M', Offset(rightX + 4, y0 - 8), AppTheme.successDark, 10.5, bold: true);
    _drawText(canvas, '측정 M', Offset(rightX + 4, y1 - 8), AppTheme.successDark, 10.5, bold: true);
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

    final fEnd = Offset(origin.dx + 96, origin.dy - 36);
    canvas.drawLine(origin, fEnd, vec);
    _drawText(canvas, 'F = ma', Offset(fEnd.dx + 6, fEnd.dy - 8), AppTheme.primary, 12, bold: true);

    final pEnd = Offset(origin.dx + 96, origin.dy);
    canvas.drawLine(origin, pEnd, force);
    _drawText(canvas, 'Fx = F cos θ', Offset(pEnd.dx - 24, pEnd.dy + 4), AppTheme.successDark, 11);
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
        return InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onInsert(sym),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.surfaceBorder),
              boxShadow: const [BoxShadow(color: AppTheme.surfaceBorder, offset: Offset(0, 2))],
            ),
            child: Text(
              sym,
              style: const TextStyle(fontFamily: 'Consolas', fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.primary),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class PhysicsReferenceSheet extends StatelessWidget {
  const PhysicsReferenceSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('물리 · 양자 공식 레퍼런스 시트', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
        const SizedBox(height: 8),
        _refBox('하다마드 / 파울리 게이트', 'H = (1/√2) [[1, 1], [1, -1]]\nX = [[0, 1], [1, 0]]  Z = [[1, 0], [0, -1]]'),
        const SizedBox(height: 8),
        _refBox('얽힘 상태 / 물리 상수', '|Φ⁺⟩ = (|00⟩ + |11⟩) / √2\nT = 2π√(L/g)   E = ħω = hf'),
      ],
    );
  }

  Widget _refBox(String title, String body) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.primary)),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 11.5, fontFamily: 'Consolas', height: 1.45, color: AppTheme.textPrimary)),
        ],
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
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Row(
        children: [
          Material(
            color: AppTheme.primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPlay,
              child: const SizedBox(
                width: 42,
                height: 42,
                child: Icon(Icons.volume_up_rounded, color: Colors.white, size: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 40,
              child: CustomPaint(painter: _WaveformPainter()),
            ),
          ),
          const SizedBox(width: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: speeds.map((s) {
              final selected = (speed - s).abs() < 0.05;
              return Padding(
                padding: const EdgeInsets.only(left: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => onSpeedChanged(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? AppTheme.primarySoft : AppTheme.surface,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: selected ? AppTheme.primary : AppTheme.surfaceBorder),
                    ),
                    child: Text(
                      '${s}x',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: selected ? AppTheme.primary : AppTheme.textSecondary,
                      ),
                    ),
                  ),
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
  static const _bars = [0.3, 0.55, 0.85, 0.45, 0.92, 0.6, 0.4, 0.78, 0.95, 0.5, 0.35, 0.7, 0.88, 0.42, 0.62, 0.32, 0.75, 0.58, 0.4, 0.66];

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / _bars.length;
    final barW = (step * 0.56).clamp(2.5, 6.0);
    for (var i = 0; i < _bars.length; i++) {
      final h = _bars[i] * size.height;
      final x = i * step + (step - barW) / 2;
      final y = (size.height - h) / 2;
      final color = i < 9 ? AppTheme.primary : const Color(0xFFCBD5E1);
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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Wrap(
        key: const Key('speaking_diff_preview'),
        spacing: 6,
        runSpacing: 6,
        children: spokenWords.map((w) {
          final clean = w.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
          final matched = targetWords.contains(clean);
          final color = matched ? AppTheme.successDark : AppTheme.warningDark;
          final bg = matched ? AppTheme.successSoft : AppTheme.warningSoft;
          final border = matched ? AppTheme.successBorder : AppTheme.warningBorder;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: border),
            ),
            child: Text(
              w,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
            ),
          );
        }).toList(),
      ),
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

    return Column(
      key: const Key('kanji_inspector_card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('한자 · 어휘 해부 인스펙터', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppTheme.hairline),
            ),
            child: const Text(
              '일본어 한자 문제를 풀면 단어별 후리가나와 핵심 어휘 조합이 이곳에 표시됩니다.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, height: 1.45),
            ),
          )
        else
          ...entries.take(4).map((e) {
            return Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppTheme.hairline),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.surfaceBorder),
                    ),
                    child: Text(
                      e.key.characters.first,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.primary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.key, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                        Text('읽기: ${e.value}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.primary)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
