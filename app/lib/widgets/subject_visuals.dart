import 'dart:math' as math;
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

enum CsDiagramTopic {
  virtualMemory,
  hashTable,
  tcpHandshake,
  deadlock,
  btreeIndex,
  dbTransaction,
  processThread,
  searchComplexity,
  httpNetwork,
}

CsDiagramTopic classifyCsTopic(String prompt, [List<String> tags = const []]) {
  final text = '${prompt.toLowerCase()} ${tags.join(' ').toLowerCase()}';
  if (text.contains('deadlock') || text.contains('데드락') || text.contains('교착') || text.contains('환형 대기') || text.contains('circular wait')) {
    return CsDiagramTopic.deadlock;
  }
  if (text.contains('b+tree') || text.contains('btree') || text.contains('b-tree') || text.contains('b+트리') || text.contains('인덱스') || text.contains('index') || text.contains('리프')) {
    return CsDiagramTopic.btreeIndex;
  }
  if (text.contains('acid') || text.contains('transaction') || text.contains('트랜잭션') || text.contains('wal') || text.contains('commit') || text.contains('rollback') || text.contains('원자성')) {
    return CsDiagramTopic.dbTransaction;
  }
  if (text.contains('hash') || text.contains('해시') || text.contains('버킷') || text.contains('체이닝') || text.contains('bucket') || text.contains('충돌')) {
    return CsDiagramTopic.hashTable;
  }
  if (text.contains('tcp') || text.contains('handshake') || text.contains('핸드셰이크') || text.contains('syn') || text.contains('3-way')) {
    return CsDiagramTopic.tcpHandshake;
  }
  if (text.contains('thread') || text.contains('스레드') || text.contains('프로세스') || text.contains('process') || text.contains('pcb') || text.contains('컨텍스트 스위칭')) {
    return CsDiagramTopic.processThread;
  }
  if (text.contains('이진 탐색') || text.contains('binary search') || text.contains('복잡도') || text.contains('complexity') || text.contains('o(log') || text.contains('정렬') || text.contains('sort') || text.contains('mid')) {
    return CsDiagramTopic.searchComplexity;
  }
  if (text.contains('http') || text.contains('rest') || text.contains('status') || text.contains('429') || text.contains('404') || text.contains('tls') || text.contains('dns') || text.contains('udp')) {
    return CsDiagramTopic.httpNetwork;
  }
  return CsDiagramTopic.virtualMemory;
}

String csDiagramTitle(CsDiagramTopic topic) {
  switch (topic) {
    case CsDiagramTopic.virtualMemory:
      return '아키텍처 · 가상 메모리 / TLB / 페이지 테이블';
    case CsDiagramTopic.hashTable:
      return '자료구조 · 해시 버킷 & 충돌 체이닝/프로빙';
    case CsDiagramTopic.tcpHandshake:
      return '네트워크 · TCP 3-Way Handshake';
    case CsDiagramTopic.deadlock:
      return '운영체제 · 교착상태 (Deadlock) 환형 대기 그래프';
    case CsDiagramTopic.btreeIndex:
      return '데이터베이스 · B+Tree 인덱스 계층 구조';
    case CsDiagramTopic.dbTransaction:
      return '데이터베이스 · 트랜잭션 ACID / WAL 상태 전이';
    case CsDiagramTopic.processThread:
      return '운영체제 · 프로세스 공유 메모리 vs 스레드';
    case CsDiagramTopic.searchComplexity:
      return '알고리즘 · 탐색 구간 분할 (O(log n) vs O(n))';
    case CsDiagramTopic.httpNetwork:
      return '네트워크 · 클라이언트 / TLS / 서버 HTTP 파이프라인';
  }
}

class CsArchitectureStrip extends StatelessWidget {
  final String prompt;
  final List<String> tags;
  final bool? isHashTopic;

  const CsArchitectureStrip({
    super.key,
    this.prompt = '',
    this.tags = const [],
    this.isHashTopic,
  });

  @override
  Widget build(BuildContext context) {
    final topic = isHashTopic == true ? CsDiagramTopic.hashTable : classifyCsTopic(prompt, tags);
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
            csDiagramTitle(topic),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF334155)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 76,
            child: CustomPaint(painter: _CsDiagramPainter(topic: topic)),
          ),
        ],
      ),
    );
  }
}

class _CsDiagramPainter extends CustomPainter {
  final CsDiagramTopic topic;

  _CsDiagramPainter({required this.topic});

  @override
  void paint(Canvas canvas, Size size) {
    switch (topic) {
      case CsDiagramTopic.tcpHandshake:
        _paintFlow(canvas, size, ['Client', 'SYN ->', '<- SYN+ACK', 'ACK / ESTAB'], highlight: 3, accent: AppTheme.success);
        break;
      case CsDiagramTopic.deadlock:
        _paintDeadlockCycle(canvas, size);
        break;
      case CsDiagramTopic.btreeIndex:
        _paintBTree(canvas, size);
        break;
      case CsDiagramTopic.processThread:
        _paintProcessThread(canvas, size);
        break;
      case CsDiagramTopic.dbTransaction:
        _paintFlow(canvas, size, ['BEGIN', 'WAL 기록', 'COMMIT', 'ROLLBACK'], highlight: 2, accent: AppTheme.success);
        break;
      case CsDiagramTopic.searchComplexity:
        _paintBinarySearch(canvas, size);
        break;
      case CsDiagramTopic.hashTable:
        _paintFlow(canvas, size, ['Key k', 'hash(k)', 'Bucket[i]', 'Chain/Probe'], highlight: 1, accent: AppTheme.primary);
        break;
      case CsDiagramTopic.httpNetwork:
        _paintFlow(canvas, size, ['Client Req', 'Router / TLS', 'App Server', 'HTTP Status'], highlight: 3, accent: AppTheme.secondary);
        break;
      case CsDiagramTopic.virtualMemory:
        _paintFlow(canvas, size, ['Virtual Addr', 'TLB HIT', 'Page Table', 'Phys Frame'], highlight: 1, accent: AppTheme.success);
        break;
    }
  }

  void _paintFlow(Canvas canvas, Size size, List<String> labels, {int highlight = 1, Color accent = AppTheme.primary}) {
    const gap = 18.0;
    final boxW = ((size.width - gap * (labels.length - 1)) / labels.length).clamp(58.0, 220.0);
    final totalW = boxW * labels.length + gap * (labels.length - 1);
    final startX = (size.width - totalW) / 2;
    const boxH = 40.0;
    final y = (size.height - boxH) / 2;

    final arrowPaint = Paint()
      ..color = AppTheme.textSecondary
      ..strokeWidth = 1.6;

    for (var i = 0; i < labels.length; i++) {
      final x = startX + i * (boxW + gap);
      final isHi = i == highlight;
      final rrect = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, boxW, boxH), const Radius.circular(8));
      canvas.drawRRect(rrect, Paint()..color = isHi ? accent.withValues(alpha: 0.12) : AppTheme.surface);
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isHi ? accent : AppTheme.surfaceBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = isHi ? 1.8 : 1.2,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w800, color: isHi ? accent : AppTheme.textPrimary),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: boxW - 6);
      tp.paint(canvas, Offset(x + (boxW - tp.width) / 2, y + (boxH - tp.height) / 2));

      if (i < labels.length - 1) {
        final ax1 = x + boxW + 2;
        final ax2 = x + boxW + gap - 2;
        final ay = y + boxH / 2;
        canvas.drawLine(Offset(ax1, ay), Offset(ax2, ay), arrowPaint);
        canvas.drawLine(Offset(ax2 - 4, ay - 3.5), Offset(ax2, ay), arrowPaint);
        canvas.drawLine(Offset(ax2 - 4, ay + 3.5), Offset(ax2, ay), arrowPaint);
      }
    }
  }

  void _paintDeadlockCycle(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final p1 = Offset(cx - 88, cy - 18);
    final r1 = Offset(cx + 88, cy - 18);
    final p2 = Offset(cx + 88, cy + 18);
    final r2 = Offset(cx - 88, cy + 18);
    final edge = Paint()
      ..color = AppTheme.danger
      ..strokeWidth = 1.8;

    canvas.drawLine(Offset(p1.dx + 22, p1.dy), Offset(r1.dx - 22, r1.dy), edge);
    canvas.drawLine(Offset(r1.dx, r1.dy + 13), Offset(p2.dx, p2.dy - 13), edge);
    canvas.drawLine(Offset(p2.dx - 22, p2.dy), Offset(r2.dx + 22, r2.dy), edge);
    canvas.drawLine(Offset(r2.dx, r2.dy - 13), Offset(p1.dx, p1.dy + 13), edge);

    for (final entry in [('P₁', p1, AppTheme.primary), ('R₁', r1, AppTheme.warning), ('P₂', p2, AppTheme.primary), ('R₂', r2, AppTheme.warning)]) {
      final rect = RRect.fromRectAndRadius(Rect.fromCenter(center: entry.$2, width: 42, height: 24), const Radius.circular(6));
      canvas.drawRRect(rect, Paint()..color = entry.$3.withValues(alpha: 0.14));
      canvas.drawRRect(rect, Paint()..color = entry.$3..style = PaintingStyle.stroke..strokeWidth = 1.5);
      _drawText(canvas, entry.$1, Offset(entry.$2.dx - 7, entry.$2.dy - 7), entry.$3, 11.5, bold: true);
    }
    _drawText(canvas, 'Circular Wait', Offset(cx - 38, cy - 7), AppTheme.dangerDark, 10.5, bold: true);
  }

  void _paintBTree(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final root = Offset(cx, 16);
    final l1 = Offset(cx - 72, 42);
    final r1 = Offset(cx + 72, 42);
    final leafs = [Offset(cx - 108, 66), Offset(cx - 36, 66), Offset(cx + 36, 66), Offset(cx + 108, 66)];

    final line = Paint()..color = AppTheme.textMuted..strokeWidth = 1.2;
    canvas.drawLine(Offset(root.dx, 26), l1, line);
    canvas.drawLine(Offset(root.dx, 26), r1, line);
    canvas.drawLine(l1, leafs[0], line);
    canvas.drawLine(l1, leafs[1], line);
    canvas.drawLine(r1, leafs[2], line);
    canvas.drawLine(r1, leafs[3], line);

    for (var i = 0; i < leafs.length - 1; i++) {
      canvas.drawLine(Offset(leafs[i].dx + 18, leafs[i].dy), Offset(leafs[i + 1].dx - 18, leafs[i + 1].dy), Paint()..color = AppTheme.primary..strokeWidth = 1.2);
    }

    for (final pt in [root, l1, r1]) {
      final rr = RRect.fromRectAndRadius(Rect.fromCenter(center: pt, width: 52, height: 18), const Radius.circular(4));
      canvas.drawRRect(rr, Paint()..color = AppTheme.surface);
      canvas.drawRRect(rr, Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 1.3);
    }
    _drawText(canvas, 'Root', Offset(root.dx - 14, root.dy - 6), AppTheme.primary, 9.5, bold: true);
    for (final lf in leafs) {
      final rr = RRect.fromRectAndRadius(Rect.fromCenter(center: lf, width: 34, height: 14), const Radius.circular(3));
      canvas.drawRRect(rr, Paint()..color = AppTheme.successSoft);
      canvas.drawRRect(rr, Paint()..color = AppTheme.success..style = PaintingStyle.stroke..strokeWidth = 1.2);
    }
  }

  void _paintProcessThread(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(Rect.fromLTWH(16, 6, size.width - 32, size.height - 12), const Radius.circular(8));
    canvas.drawRRect(outer, Paint()..color = AppTheme.surface);
    canvas.drawRRect(outer, Paint()..color = AppTheme.surfaceBorder..style = PaintingStyle.stroke..strokeWidth = 1.4);

    final shared = RRect.fromRectAndRadius(Rect.fromLTWH(28, 16, size.width * 0.44, size.height - 32), const Radius.circular(6));
    canvas.drawRRect(shared, Paint()..color = AppTheme.primarySoft);
    canvas.drawRRect(shared, Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 1.2);
    _drawText(canvas, 'Shared: Code | Data | Heap', Offset(38, size.height / 2 - 7), AppTheme.primary, 10.5, bold: true);

    final tx = size.width * 0.54;
    final tw = size.width * 0.36;
    for (var i = 0; i < 2; i++) {
      final ty = 14.0 + i * 26.0;
      final tbox = RRect.fromRectAndRadius(Rect.fromLTWH(tx, ty, tw, 22), const Radius.circular(5));
      canvas.drawRRect(tbox, Paint()..color = AppTheme.successSoft);
      canvas.drawRRect(tbox, Paint()..color = AppTheme.success..style = PaintingStyle.stroke..strokeWidth = 1.2);
      _drawText(canvas, 'Thread ${i + 1}: Stack · PC', Offset(tx + 8, ty + 5), AppTheme.successDark, 10, bold: true);
    }
  }

  void _paintBinarySearch(Canvas canvas, Size size) {
    const count = 8;
    final bw = ((size.width - 40) / count).clamp(24.0, 64.0);
    final total = bw * count;
    final sx = (size.width - total) / 2;
    const y = 24.0;
    for (var i = 0; i < count; i++) {
      final x = sx + i * bw;
      final isMid = i == 4;
      final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x + 2, y, bw - 4, 28), const Radius.circular(5));
      canvas.drawRRect(rr, Paint()..color = isMid ? AppTheme.primary : (i < 4 ? AppTheme.bg : AppTheme.primarySoft));
      canvas.drawRRect(rr, Paint()..color = isMid ? AppTheme.primary : AppTheme.surfaceBorder..style = PaintingStyle.stroke..strokeWidth = 1.2);
      _drawText(canvas, '${(i + 1) * 5}', Offset(x + bw / 2 - 7, y + 7), isMid ? Colors.white : AppTheme.textPrimary, 10.5, bold: true);
    }
    _drawText(canvas, 'low', Offset(sx + 4, 6), AppTheme.textMuted, 10, bold: true);
    _drawText(canvas, 'mid (O(log n))', Offset(sx + 4 * bw - 14, 6), AppTheme.primary, 10, bold: true);
    _drawText(canvas, 'high', Offset(sx + total - 26, 6), AppTheme.textMuted, 10, bold: true);
  }

  @override
  bool shouldRepaint(covariant _CsDiagramPainter oldDelegate) => oldDelegate.topic != topic;
}

enum PhysicsDiagramTopic {
  quantumBell,
  quantumBloch,
  electromagnetism,
  oscillation,
  mechanicsCollision,
  relativity,
}

PhysicsDiagramTopic classifyPhysicsTopic(String prompt, [List<String> tags = const []]) {
  final text = '${prompt.toLowerCase()} ${tags.join(' ').toLowerCase()}';
  if (text.contains('bloch') || text.contains('블로흐') || text.contains('중첩') || text.contains('superposition') || text.contains('위상')) {
    return PhysicsDiagramTopic.quantumBloch;
  }
  if (text.contains('큐비트') || text.contains('양자') || text.contains('bell') || text.contains('벨') || text.contains('하다마드') || text.contains('cnot') || text.contains('|0') || text.contains('|φ') || text.contains('hadamard') || text.contains('얽힘')) {
    return PhysicsDiagramTopic.quantumBell;
  }
  if (text.contains('패러데이') || text.contains('가우스') || text.contains('맥스웰') || text.contains('전자기') || text.contains('자기장') || text.contains('전기장') || text.contains('전자기 유도') || text.contains('faraday') || text.contains('gauss')) {
    return PhysicsDiagramTopic.electromagnetism;
  }
  if (text.contains('진자') || text.contains('단진동') || text.contains('용수철') || text.contains('pendulum') || text.contains('조화') || text.contains('주기')) {
    return PhysicsDiagramTopic.oscillation;
  }
  if (text.contains('상대성') || text.contains('로렌츠') || text.contains('광속') || text.contains('시간 지연') || text.contains('relativity')) {
    return PhysicsDiagramTopic.relativity;
  }
  return PhysicsDiagramTopic.mechanicsCollision;
}

String physicsDiagramTitle(PhysicsDiagramTopic topic) {
  switch (topic) {
    case PhysicsDiagramTopic.quantumBell:
      return '양자 회로 다이어그램 · Bell State |Φ⁺⟩ = (|00⟩ + |11⟩) / √2';
    case PhysicsDiagramTopic.quantumBloch:
      return '블로흐 구 (Bloch Sphere) · 큐비트 중첩 상태 |ψ⟩';
    case PhysicsDiagramTopic.electromagnetism:
      return '전자기학 · 패러데이 / 가우스 선속 (Φ = ∫ B·dA)';
    case PhysicsDiagramTopic.oscillation:
      return '단진자 · 조화 진동 (T = 2π√(L/g))';
    case PhysicsDiagramTopic.relativity:
      return '특수상대성이론 · 광시계와 시간 지연 (Δt = γΔτ)';
    case PhysicsDiagramTopic.mechanicsCollision:
      return '역학 · 자유물체 / 운동량 보존 다이어그램';
  }
}

class QuantumCircuitCard extends StatelessWidget {
  final String prompt;
  final List<String> tags;

  const QuantumCircuitCard({
    super.key,
    required this.prompt,
    this.tags = const [],
  });

  @override
  Widget build(BuildContext context) {
    final topic = classifyPhysicsTopic(prompt, tags);
    final isBell = topic == PhysicsDiagramTopic.quantumBell;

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
            physicsDiagramTitle(topic),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.primary),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 84,
            child: CustomPaint(
              painter: switch (topic) {
                PhysicsDiagramTopic.quantumBell => _BellCircuitPainter(),
                PhysicsDiagramTopic.quantumBloch => _BlochSpherePainter(),
                PhysicsDiagramTopic.electromagnetism => _EmFluxPainter(),
                PhysicsDiagramTopic.oscillation => _PendulumPainter(),
                PhysicsDiagramTopic.relativity => _LightClockPainter(),
                PhysicsDiagramTopic.mechanicsCollision => _PhysicsVectorPainter(),
              },
            ),
          ),
          if (isBell) ...[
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

class _BlochSpherePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 2);
    const r = 34.0;
    canvas.drawCircle(center, r, Paint()..color = AppTheme.surface);
    canvas.drawCircle(center, r, Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 1.5);
    canvas.drawOval(Rect.fromCenter(center: center, width: r * 2, height: 18), Paint()..color = AppTheme.surfaceBorder..style = PaintingStyle.stroke..strokeWidth = 1.1);
    canvas.drawLine(Offset(center.dx, center.dy - r - 4), Offset(center.dx, center.dy + r + 4), Paint()..color = AppTheme.textMuted..strokeWidth = 1.0);
    final psi = Offset(center.dx + 22, center.dy - 18);
    canvas.drawLine(center, psi, Paint()..color = AppTheme.primary..strokeWidth = 2.4);
    canvas.drawCircle(psi, 3.5, Paint()..color = AppTheme.primary);
    _drawText(canvas, '|0⟩', Offset(center.dx + 6, center.dy - r - 8), AppTheme.textPrimary, 10, bold: true);
    _drawText(canvas, '|1⟩', Offset(center.dx + 6, center.dy + r - 6), AppTheme.textPrimary, 10, bold: true);
    _drawText(canvas, '|ψ⟩', Offset(psi.dx + 5, psi.dy - 7), AppTheme.primary, 11, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EmFluxPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final field = Paint()..color = AppTheme.secondary..strokeWidth = 1.6;
    for (var i = -2; i <= 2; i++) {
      final y = cy + i * 12;
      canvas.drawLine(Offset(cx - 110, y), Offset(cx + 110, y), field);
      canvas.drawLine(Offset(cx + 104, y - 3), Offset(cx + 110, y), field);
      canvas.drawLine(Offset(cx + 104, y + 3), Offset(cx + 110, y), field);
    }
    canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: 34, height: 68), Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 2.4);
    _drawText(canvas, 'B', Offset(cx + 116, cy - 8), AppTheme.secondary, 12, bold: true);
    _drawText(canvas, 'ε = -dΦ/dt', Offset(cx - 108, 2), AppTheme.primary, 10.5, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PendulumPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(size.width / 2, 10);
    final bob = Offset(size.width / 2 + 44, 64);
    canvas.drawLine(Offset(pivot.dx - 40, pivot.dy), Offset(pivot.dx + 40, pivot.dy), Paint()..color = AppTheme.textPrimary..strokeWidth = 2.2);
    canvas.drawLine(pivot, Offset(pivot.dx, 70), Paint()..color = AppTheme.surfaceBorder..strokeWidth = 1.2);
    canvas.drawLine(pivot, bob, Paint()..color = AppTheme.primary..strokeWidth = 2.0);
    canvas.drawCircle(bob, 9, Paint()..color = AppTheme.primary);
    _drawText(canvas, 'L', Offset(pivot.dx + 28, 30), AppTheme.textPrimary, 11, bold: true);
    _drawText(canvas, 'm', Offset(bob.dx + 12, bob.dy - 7), AppTheme.primary, 11, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LightClockPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width * 0.25;
    final ex = size.width * 0.75;
    final mirror = Paint()..color = AppTheme.textPrimary..strokeWidth = 3.0;
    canvas.drawLine(Offset(sx, 14), Offset(ex, 14), mirror);
    canvas.drawLine(Offset(sx, 70), Offset(ex, 70), mirror);
    final path = Paint()..color = AppTheme.warning..strokeWidth = 2.0;
    canvas.drawLine(Offset(sx + 20, 68), Offset(size.width / 2, 16), path);
    canvas.drawLine(Offset(size.width / 2, 16), Offset(ex - 20, 68), path);
    _drawText(canvas, 'c Δt / 2', Offset(size.width / 2 - 22, 38), AppTheme.warningDark, 10.5, bold: true);
    _drawText(canvas, 'v →', Offset(ex + 8, 36), AppTheme.primary, 11.5, bold: true);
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

class TtsEqualizerBadge extends StatefulWidget {
  final Color color;
  final bool active;

  const TtsEqualizerBadge({
    super.key,
    this.color = AppTheme.primary,
    this.active = true,
  });

  @override
  State<TtsEqualizerBadge> createState() => _TtsEqualizerBadgeState();
}

class _TtsEqualizerBadgeState extends State<TtsEqualizerBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    if (widget.active) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant TtsEqualizerBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: 14,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (i) {
              final wave = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(_controller.value * 2 * math.pi + i * 1.1));
              return Container(
                width: 3,
                height: 14 * (widget.active ? wave : 0.35),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class AudioWaveformPlayer extends StatefulWidget {
  final double speed;
  final ValueChanged<double> onSpeedChanged;
  final VoidCallback onPlay;
  final bool isLoading;
  final bool isPlaying;
  final Duration duration;

  const AudioWaveformPlayer({
    super.key,
    required this.speed,
    required this.onSpeedChanged,
    required this.onPlay,
    this.isLoading = false,
    this.isPlaying = false,
    this.duration = Duration.zero,
  });

  @override
  State<AudioWaveformPlayer> createState() => _AudioWaveformPlayerState();
}

class _AudioWaveformPlayerState extends State<AudioWaveformPlayer> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    if (widget.isLoading || widget.isPlaying) {
      _anim.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AudioWaveformPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldAnimate = widget.isLoading || widget.isPlaying;
    if (shouldAnimate && !_anim.isAnimating) {
      _anim.repeat();
    } else if (!shouldAnimate && _anim.isAnimating) {
      _anim.stop();
      _anim.value = 0;
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const speeds = [0.8, 1.0, 1.2];
    final statusText = widget.isLoading
        ? '음성 준비 중... 잠시만 기다려 주세요'
        : widget.isPlaying
            ? '음성 재생 중... (탭하여 중지)'
            : '음성 준비 완료 · 버튼을 누르면 즉시 재생';
    final statusColor = widget.isLoading
        ? AppTheme.primary
        : widget.isPlaying
            ? AppTheme.successDark
            : AppTheme.textSecondary;

    return Container(
      key: const Key('english_waveform_player'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.isPlaying ? AppTheme.primarySoft : AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: widget.isPlaying
              ? AppTheme.primary.withValues(alpha: 0.6)
              : widget.isLoading
                  ? AppTheme.primarySoftBorder
                  : AppTheme.surfaceBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _anim,
                builder: (_, child) {
                  final pulse = widget.isPlaying ? (0.5 + 0.5 * math.sin(_anim.value * 2 * math.pi)) : 0.0;
                  return Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: widget.isPlaying
                          ? [
                              BoxShadow(
                                color: AppTheme.primary.withValues(alpha: 0.25 + 0.2 * pulse),
                                blurRadius: 8 + 6 * pulse,
                                spreadRadius: 1 + 2 * pulse,
                              ),
                            ]
                          : null,
                    ),
                    child: child,
                  );
                },
                child: Material(
                  color: AppTheme.primary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: widget.onPlay,
                    child: Center(
                      child: widget.isLoading
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Icon(
                              widget.isPlaying ? Icons.stop_rounded : Icons.volume_up_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: AnimatedBuilder(
                    animation: _anim,
                    builder: (_, _) => CustomPaint(
                      painter: _WaveformPainter(
                        progress: _anim.value,
                        isLoading: widget.isLoading,
                        isPlaying: widget.isPlaying,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: speeds.map((s) {
                  final selected = (widget.speed - s).abs() < 0.05;
                  return Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(7),
                      onTap: () => widget.onSpeedChanged(s),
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
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.isLoading)
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.8, color: AppTheme.primary),
                )
              else if (widget.isPlaying)
                const TtsEqualizerBadge(color: AppTheme.primary, active: true)
              else
                const Icon(Icons.graphic_eq_rounded, size: 14, color: AppTheme.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  statusText,
                  key: const Key('tts_status_label'),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: statusColor),
                ),
              ),
              if (widget.duration > Duration.zero && widget.isPlaying)
                Text(
                  '${(widget.duration.inMilliseconds / 1000).toStringAsFixed(1)}s',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  static const _bars = [0.3, 0.55, 0.85, 0.45, 0.92, 0.6, 0.4, 0.78, 0.95, 0.5, 0.35, 0.7, 0.88, 0.42, 0.62, 0.32, 0.75, 0.58, 0.4, 0.66];
  final double progress;
  final bool isLoading;
  final bool isPlaying;

  _WaveformPainter({
    this.progress = 0.0,
    this.isLoading = false,
    this.isPlaying = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / _bars.length;
    final barW = (step * 0.56).clamp(2.5, 6.0);
    for (var i = 0; i < _bars.length; i++) {
      double amp = _bars[i];
      Color color = i < 9 ? AppTheme.primary : const Color(0xFFCBD5E1);

      if (isPlaying) {
        final wave = 0.5 + 0.5 * math.sin(progress * 2 * math.pi + i * 0.55);
        amp = (0.28 + 0.72 * wave).clamp(0.22, 1.0);
        color = wave > 0.55 ? AppTheme.primary : const Color(0xFF3B82F6);
      } else if (isLoading) {
        final head = progress * _bars.length;
        final dist = ((i - head) % _bars.length).abs();
        final glow = math.max(0.0, 1.0 - math.min(dist, _bars.length - dist) / 4.0);
        amp = (0.25 + 0.55 * glow).clamp(0.22, 0.9);
        color = Color.lerp(const Color(0xFFCBD5E1), AppTheme.primary, glow)!;
      }

      final h = amp * size.height;
      final x = i * step + (step - barW) / 2;
      final y = (size.height - h) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, barW, h), const Radius.circular(3)),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isLoading != isLoading ||
      oldDelegate.isPlaying != isPlaying;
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
