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
  none,
  tlbAddressTranslation,
  thrashingCurve,
  deadlockRag,
  processThreadLayout,
  tcpSequenceLadder,
  httpInspectorCard,
  dbTransactionLedger,
  btreeHierarchy,
  arraySlotProbing,
  divideAndConquerTree,
  binarySearchArray,
  cpuGanttSchedule,
}

/// Strictly classifies CS prompts into domain-specific visual archetypes.
/// Uses `prompt.toLowerCase()` ONLY (never generic tags like `os`/`network`).
/// Returns [CsDiagramTopic.none] when no specific visual applies — never defaults to TLB.
CsDiagramTopic classifyCsTopic(String prompt, [List<String> tags = const []]) {
  final text = prompt.toLowerCase();

  if (text.contains('deadlock') || text.contains('데드락') || text.contains('교착') || text.contains('환형 대기')) {
    return CsDiagramTopic.deadlockRag;
  }
  if (text.contains('b+tree') || text.contains('btree') || text.contains('b-tree') || text.contains('b+트리')) {
    return CsDiagramTopic.btreeHierarchy;
  }
  if (text.contains('acid') || text.contains('트랜잭션') || text.contains('transaction') || text.contains('커밋') || text.contains('롤백') || text.contains('wal')) {
    return CsDiagramTopic.dbTransactionLedger;
  }
  if (text.contains('hash(') || text.contains('해시') || text.contains('버킷') || text.contains('체이닝') || text.contains('선형 탐사')) {
    return CsDiagramTopic.arraySlotProbing;
  }
  if (text.contains('tcp') || text.contains('handshake') || text.contains('핸드셰이크') || text.contains('3-way')) {
    return CsDiagramTopic.tcpSequenceLadder;
  }
  if ((text.contains('프로세스') && text.contains('스레드')) ||
      (text.contains('process') && text.contains('thread')) ||
      text.contains('컨텍스트 스위칭') ||
      text.contains('pcb')) {
    return CsDiagramTopic.processThreadLayout;
  }
  if (text.contains('이진 탐색') || text.contains('binary search')) {
    return CsDiagramTopic.binarySearchArray;
  }
  if (text.contains('분할 정복') || text.contains('merge(') || text.contains('divide and conquer') || text.contains('병합 정렬') || text.contains('퀵 정렬')) {
    return CsDiagramTopic.divideAndConquerTree;
  }
  if (text.contains('http') || text.contains('상태 코드') || text.contains('status code') || text.contains('rest api')) {
    return CsDiagramTopic.httpInspectorCard;
  }
  if (text.contains('페이지 폴트') || text.contains('page fault') || text.contains('스래싱') || text.contains('thrashing') || text.contains('페이지 교체') || text.contains('워킹 셋')) {
    return CsDiagramTopic.thrashingCurve;
  }
  if (text.contains('tlb') || text.contains('주소 변환') || text.contains('페이지 테이블') || text.contains('page table') || text.contains('emat')) {
    return CsDiagramTopic.tlbAddressTranslation;
  }
  if (text.contains('스케줄링') || text.contains('라운드로빈') || text.contains('round robin') || text.contains('sjf') || text.contains('fcfs') || text.contains('타임 슬라이스')) {
    return CsDiagramTopic.cpuGanttSchedule;
  }
  return CsDiagramTopic.none;
}

String csDiagramTitle(CsDiagramTopic topic) {
  switch (topic) {
    case CsDiagramTopic.none:
      return '';
    case CsDiagramTopic.tlbAddressTranslation:
      return '아키텍처 · 가상 주소 변환 분기 (HIT vs MISS)';
    case CsDiagramTopic.thrashingCurve:
      return '운영체제 · 다중 프로그래밍 정도(N)와 CPU 이용률 곡선';
    case CsDiagramTopic.deadlockRag:
      return '운영체제 · 자원 할당 그래프 (Resource Allocation Graph)';
    case CsDiagramTopic.processThreadLayout:
      return '운영체제 · 단일 프로세스 내 다중 실행 흐름 & 코어 배정';
    case CsDiagramTopic.tcpSequenceLadder:
      return '네트워크 · 연결 수립 패킷 시퀀스 다이어그램';
    case CsDiagramTopic.httpInspectorCard:
      return '네트워크 · HTTP 요청/응답 메시지 구조';
    case CsDiagramTopic.dbTransactionLedger:
      return '데이터베이스 · 트랜잭션 상태 전이 & 원장 일관성';
    case CsDiagramTopic.btreeHierarchy:
      return '데이터베이스 · B+Tree 인덱스 계층 구조';
    case CsDiagramTopic.arraySlotProbing:
      return '자료구조 · 인덱스 슬롯 매핑 & 충돌 시 다음 슬롯 탐사';
    case CsDiagramTopic.divideAndConquerTree:
      return '알고리즘 · 재귀 분할 & 결합 트리 (깊이 log₂ n)';
    case CsDiagramTopic.binarySearchArray:
      return '알고리즘 · 탐색 구간 분할 (O(log n))';
    case CsDiagramTopic.cpuGanttSchedule:
      return '운영체제 · CPU 스케줄링 간트 차트';
  }
}

class CsArchitectureStrip extends StatelessWidget {
  final String prompt;
  final List<String> tags;
  final bool? isHashTopic;
  final CsDiagramTopic? explicitTopic;

  const CsArchitectureStrip({
    super.key,
    this.prompt = '',
    this.tags = const [],
    this.isHashTopic,
    this.explicitTopic,
  });

  @override
  Widget build(BuildContext context) {
    final topic = explicitTopic ??
        (isHashTopic == true ? CsDiagramTopic.arraySlotProbing : classifyCsTopic(prompt, tags));
    if (topic == CsDiagramTopic.none) {
      return const SizedBox.shrink();
    }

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
          switch (topic) {
            CsDiagramTopic.httpInspectorCard => _buildHttpInspectorCard(),
            CsDiagramTopic.dbTransactionLedger => _buildDbTransactionLedger(),
            _ => SizedBox(
                width: double.infinity,
                height: switch (topic) {
                  CsDiagramTopic.tlbAddressTranslation => 104,
                  CsDiagramTopic.thrashingCurve => 108,
                  CsDiagramTopic.tcpSequenceLadder => 108,
                  CsDiagramTopic.divideAndConquerTree => 96,
                  _ => 90,
                },
                child: CustomPaint(painter: _CsDiagramPainter(topic: topic)),
              ),
          },
        ],
      ),
    );
  }

  /// Non-spoiler HTTP request inspector card (no '400' spoiler).
  Widget _buildHttpInspectorCard() {
    const bands = [
      ('1xx 정보', Color(0xFF64748B), Color(0xFFF1F5F9)),
      ('2xx 성공', AppTheme.successDark, AppTheme.successSoft),
      ('3xx 리다이렉트', AppTheme.secondary, Color(0xFFE0F2FE)),
      ('4xx 클라이언트', AppTheme.warningDark, AppTheme.warningSoft),
      ('5xx 서버', AppTheme.dangerDark, AppTheme.dangerSoft),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.codeBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              'GET /v1/items?count=-1 HTTP/1.1\nHost: api.example.com  ·  Accept: application/json',
              style: TextStyle(fontFamily: 'Consolas', fontSize: 11.5, height: 1.4, color: AppTheme.codeText),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: bands.map((b) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: b.$3,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: b.$2.withValues(alpha: 0.4)),
              ),
              child: Text(
                b.$1,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: b.$2),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Non-spoiler DB transaction ledger widget (no '원자성' spoiler).
  Widget _buildDbTransactionLedger() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.hairline),
          ),
          child: Column(
            children: const [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('계좌 A', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    Text('100 → 50 (-50)', style: TextStyle(fontFamily: 'Consolas', fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.dangerDark)),
                  ],
                ),
              ),
              Divider(height: 1, color: AppTheme.hairline),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('계좌 B', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    Text('100 → 150 (+50)', style: TextStyle(fontFamily: 'Consolas', fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.successDark)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _ledgerPill('Commit: 변경 전체 확정', AppTheme.successDark, AppTheme.successSoft, AppTheme.successBorder),
            _ledgerPill('Abort: 변경 전 상태 복구', AppTheme.dangerDark, AppTheme.dangerSoft, AppTheme.dangerBorder),
          ],
        ),
      ],
    );
  }

  Widget _ledgerPill(String label, Color fg, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: border),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class _CsDiagramPainter extends CustomPainter {
  final CsDiagramTopic topic;

  _CsDiagramPainter({required this.topic});

  @override
  void paint(Canvas canvas, Size size) {
    switch (topic) {
      case CsDiagramTopic.none:
      case CsDiagramTopic.httpInspectorCard:
      case CsDiagramTopic.dbTransactionLedger:
        break;
      case CsDiagramTopic.tlbAddressTranslation:
        _paintTlbBranch(canvas, size);
        break;
      case CsDiagramTopic.thrashingCurve:
        _paintThrashingCurve(canvas, size);
        break;
      case CsDiagramTopic.deadlockRag:
        _paintDeadlockRag(canvas, size);
        break;
      case CsDiagramTopic.processThreadLayout:
        _paintProcessThreadLayout(canvas, size);
        break;
      case CsDiagramTopic.tcpSequenceLadder:
        _paintTcpLadder(canvas, size);
        break;
      case CsDiagramTopic.btreeHierarchy:
        _paintBTree(canvas, size);
        break;
      case CsDiagramTopic.arraySlotProbing:
        _paintArraySlotProbing(canvas, size);
        break;
      case CsDiagramTopic.divideAndConquerTree:
        _paintDivideAndConquer(canvas, size);
        break;
      case CsDiagramTopic.binarySearchArray:
        _paintBinarySearch(canvas, size);
        break;
      case CsDiagramTopic.cpuGanttSchedule:
        _paintCpuGantt(canvas, size);
        break;
    }
  }

  void _paintArrowHead(Canvas canvas, Offset from, Offset to, Paint paint, {double size = 6}) {
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    final p1 = Offset(to.dx - size * math.cos(angle - 0.5), to.dy - size * math.sin(angle - 0.5));
    final p2 = Offset(to.dx - size * math.cos(angle + 0.5), to.dy - size * math.sin(angle + 0.5));
    canvas.drawLine(to, p1, paint);
    canvas.drawLine(to, p2, paint);
  }

  void _paintBox(Canvas canvas, Rect rect, String label, {Color bg = AppTheme.surface, Color border = AppTheme.surfaceBorder, Color textColor = AppTheme.textPrimary, double fontSize = 10.5}) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    canvas.drawRRect(rr, Paint()..color = bg);
    canvas.drawRRect(rr, Paint()..color = border..style = PaintingStyle.stroke..strokeWidth = 1.3);
    final tp = TextPainter(
      text: TextSpan(text: label, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: textColor)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: rect.width - 6);
    tp.paint(canvas, Offset(rect.left + (rect.width - tp.width) / 2, rect.top + (rect.height - tp.height) / 2));
  }

  void _paintTlbBranch(Canvas canvas, Size size) {
    final w = size.width;
    final cy = size.height / 2;
    final vaRect = Rect.fromLTWH(2, cy - 18, (w * 0.22).clamp(62, 118), 36);
    final tlbRect = Rect.fromLTWH(vaRect.right + 16, cy - 18, (w * 0.16).clamp(50, 84), 36);
    final hitFrame = Rect.fromLTWH(tlbRect.right + 44, 10, (w * 0.30).clamp(90, 175), 32);
    final ptRect = Rect.fromLTWH(tlbRect.right + 40, size.height - 42, (w * 0.17).clamp(56, 94), 32);
    final missFrame = Rect.fromLTWH(ptRect.right + 12, size.height - 42, (w - ptRect.right - 14).clamp(54, 130), 32);

    _paintBox(canvas, vaRect, '가상 주소\nVPN|Off', fontSize: 9.8);
    _paintBox(canvas, tlbRect, 'TLB 조회', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 10);
    _paintBox(canvas, hitFrame, '물리 프레임\n(메모리 1회)', bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 9.5);
    _paintBox(canvas, ptRect, '페이지\n테이블', bg: AppTheme.warningSoft, border: AppTheme.warning, textColor: AppTheme.warningDark, fontSize: 9.5);
    _paintBox(canvas, missFrame, '프레임\n(2회)', bg: AppTheme.warningSoft, border: AppTheme.warning, textColor: AppTheme.warningDark, fontSize: 9.5);

    final neutral = Paint()..color = AppTheme.textSecondary..strokeWidth = 1.4;
    canvas.drawLine(Offset(vaRect.right, cy), Offset(tlbRect.left, cy), neutral);
    _paintArrowHead(canvas, Offset(vaRect.right, cy), Offset(tlbRect.left, cy), neutral);

    final green = Paint()..color = AppTheme.success..strokeWidth = 1.6;
    canvas.drawLine(Offset(tlbRect.right, cy - 8), Offset(hitFrame.left, hitFrame.center.dy), green);
    _paintArrowHead(canvas, Offset(tlbRect.right, cy - 8), Offset(hitFrame.left, hitFrame.center.dy), green);
    _drawText(canvas, 'HIT', Offset(tlbRect.right + 10, hitFrame.top + 3), AppTheme.successDark, 9.5, bold: true);

    final amber = Paint()..color = AppTheme.warning..strokeWidth = 1.6;
    canvas.drawLine(Offset(tlbRect.right, cy + 8), Offset(ptRect.left, ptRect.center.dy), amber);
    _paintArrowHead(canvas, Offset(tlbRect.right, cy + 8), Offset(ptRect.left, ptRect.center.dy), amber);
    _drawText(canvas, 'MISS', Offset(tlbRect.right + 6, ptRect.bottom - 14), AppTheme.warningDark, 9.5, bold: true);

    canvas.drawLine(Offset(ptRect.right, ptRect.center.dy), Offset(missFrame.left, missFrame.center.dy), amber);
    _paintArrowHead(canvas, Offset(ptRect.right, ptRect.center.dy), Offset(missFrame.left, missFrame.center.dy), amber);
  }

  void _paintThrashingCurve(Canvas canvas, Size size) {
    final left = 26.0;
    final right = size.width - 14.0;
    final top = 12.0;
    final bottom = size.height - 20.0;
    final axis = Paint()..color = AppTheme.textSecondary..strokeWidth = 1.4;
    canvas.drawLine(Offset(left, bottom), Offset(right, bottom), axis);
    canvas.drawLine(Offset(left, bottom), Offset(left, top), axis);

    final peakX = left + (right - left) * 0.56;
    final rise = Path()
      ..moveTo(left + 4, bottom - 4)
      ..quadraticBezierTo(left + (peakX - left) * 0.35, top + 10, peakX, top + 12);
    canvas.drawPath(rise, Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 2.4);

    // Steep dashed red drop past N*
    final drop = Path()
      ..moveTo(peakX, top + 12)
      ..quadraticBezierTo(peakX + 18, top + 18, right - 18, bottom - 6);
    _drawDashedPath(canvas, drop, Paint()..color = AppTheme.danger..style = PaintingStyle.stroke..strokeWidth = 2.2);

    canvas.drawLine(Offset(peakX, top + 12), Offset(peakX, bottom), Paint()..color = AppTheme.textMuted..strokeWidth = 1.0);
    _drawText(canvas, 'N*', Offset(peakX - 6, bottom + 3), AppTheme.dangerDark, 10, bold: true);
    _drawText(canvas, 'CPU', Offset(2, top), AppTheme.textSecondary, 9.5, bold: true);
    _drawText(canvas, '동시 프로세스 수 N', Offset(right - 92, bottom + 3), AppTheme.textSecondary, 9.5);
    _drawText(canvas, '급격한 성능 저하 구간 (?)', Offset(peakX + 8, top + 24), AppTheme.dangerDark, 9.5, bold: true);
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint, {double dash = 5, double gap = 4}) {
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final next = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist = next + gap;
      }
    }
  }

  void _paintDeadlockRag(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final dx = math.min(92.0, size.width * 0.28);
    final p1 = Offset(cx - dx, cy - 20);
    final r1 = Offset(cx + dx, cy - 20);
    final p2 = Offset(cx + dx, cy + 20);
    final r2 = Offset(cx - dx, cy + 20);
    final edge = Paint()..color = AppTheme.danger..strokeWidth = 1.7;

    canvas.drawLine(Offset(p1.dx + 20, p1.dy), Offset(r1.dx - 20, r1.dy), edge);
    _paintArrowHead(canvas, p1, Offset(r1.dx - 20, r1.dy), edge);
    canvas.drawLine(Offset(r1.dx, r1.dy + 13), Offset(p2.dx, p2.dy - 13), edge);
    _paintArrowHead(canvas, r1, Offset(p2.dx, p2.dy - 13), edge);
    canvas.drawLine(Offset(p2.dx - 20, p2.dy), Offset(r2.dx + 20, r2.dy), edge);
    _paintArrowHead(canvas, p2, Offset(r2.dx + 20, r2.dy), edge);
    canvas.drawLine(Offset(r2.dx, r2.dy - 13), Offset(p1.dx, p1.dy + 13), edge);
    _paintArrowHead(canvas, r2, Offset(p1.dx, p1.dy + 13), edge);

    for (final entry in [('P₁', p1, AppTheme.primary), ('R₁', r1, AppTheme.warning), ('P₂', p2, AppTheme.primary), ('R₂', r2, AppTheme.warning)]) {
      final rr = Rect.fromCenter(center: entry.$2, width: 38, height: 24);
      _paintBox(canvas, rr, entry.$1, bg: entry.$3.withValues(alpha: 0.14), border: entry.$3, textColor: entry.$3, fontSize: 11);
    }
    _drawText(canvas, 'Cycle?', Offset(cx - 18, cy - 7), AppTheme.dangerDark, 10.5, bold: true);
  }

  void _paintProcessThreadLayout(Canvas canvas, Size size) {
    final procW = (size.width * 0.56).clamp(130.0, 260.0);
    final procRect = Rect.fromLTWH(8, 8, procW, size.height - 16);
    _paintBox(canvas, procRect, '', bg: AppTheme.surface, border: AppTheme.primary);
    _drawText(canvas, '단일 프로세스', Offset(18, 12), AppTheme.primary, 10, bold: true);

    final laneW = procW - 20;
    _paintBox(canvas, Rect.fromLTWH(18, 30, laneW, 20), '실행 흐름 T₁', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 10);
    _paintBox(canvas, Rect.fromLTWH(18, 54, laneW, 20), '실행 흐름 T₂', bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 10);

    final coreX = procRect.right + 28;
    final coreW = (size.width - coreX - 10).clamp(58.0, 140.0);
    final c0 = Rect.fromLTWH(coreX, 16, coreW, 26);
    final c1 = Rect.fromLTWH(coreX, 48, coreW, 26);
    _paintBox(canvas, c0, 'Core 0', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 10);
    _paintBox(canvas, c1, 'Core 1', bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 10);

    final pBlue = Paint()..color = AppTheme.primary..strokeWidth = 1.4;
    final pGreen = Paint()..color = AppTheme.success..strokeWidth = 1.4;
    canvas.drawLine(Offset(18 + laneW, 40), Offset(coreX, c0.center.dy), pBlue);
    _paintArrowHead(canvas, Offset(18 + laneW, 40), Offset(coreX, c0.center.dy), pBlue);
    canvas.drawLine(Offset(18 + laneW, 64), Offset(coreX, c1.center.dy), pGreen);
    _paintArrowHead(canvas, Offset(18 + laneW, 64), Offset(coreX, c1.center.dy), pGreen);
  }

  void _paintTcpLadder(Canvas canvas, Size size) {
    final lx = size.width * 0.22;
    final rx = size.width * 0.78;
    final life = Paint()..color = AppTheme.textMuted..strokeWidth = 1.6;
    canvas.drawLine(Offset(lx, 18), Offset(lx, size.height - 6), life);
    canvas.drawLine(Offset(rx, 18), Offset(rx, size.height - 6), life);
    _drawText(canvas, 'Client', Offset(lx - 18, 2), AppTheme.primary, 10.5, bold: true);
    _drawText(canvas, 'Server', Offset(rx - 18, 2), AppTheme.secondary, 10.5, bold: true);

    final p1 = Paint()..color = AppTheme.primary..strokeWidth = 1.8;
    final p2 = Paint()..color = AppTheme.secondary..strokeWidth = 1.8;
    final p3 = Paint()..color = AppTheme.success..strokeWidth = 1.8;

    // 3 diagonal arrows WITHOUT SYN/ACK spoilers
    canvas.drawLine(Offset(lx, 26), Offset(rx, 44), p1);
    _paintArrowHead(canvas, Offset(lx, 26), Offset(rx, 44), p1);
    _drawText(canvas, '① 패킷 전송', Offset((lx + rx) / 2 - 30, 20), AppTheme.primary, 10, bold: true);

    canvas.drawLine(Offset(rx, 50), Offset(lx, 68), p2);
    _paintArrowHead(canvas, Offset(rx, 50), Offset(lx, 68), p2);
    _drawText(canvas, '② 응답 패킷', Offset((lx + rx) / 2 - 30, 44), AppTheme.secondary, 10, bold: true);

    canvas.drawLine(Offset(lx, 74), Offset(rx, 92), p3);
    _paintArrowHead(canvas, Offset(lx, 74), Offset(rx, 92), p3);
    _drawText(canvas, '③ 확인 패킷 · ESTABLISHED', Offset((lx + rx) / 2 - 60, 68), AppTheme.successDark, 10, bold: true);
  }

  void _paintBTree(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final root = Offset(cx, 16);
    final l1 = Offset(cx - 72, 44);
    final r1 = Offset(cx + 72, 44);
    final leafs = [Offset(cx - 108, 72), Offset(cx - 36, 72), Offset(cx + 36, 72), Offset(cx + 108, 72)];

    final line = Paint()..color = AppTheme.textMuted..strokeWidth = 1.2;
    canvas.drawLine(Offset(root.dx, 26), l1, line);
    canvas.drawLine(Offset(root.dx, 26), r1, line);
    canvas.drawLine(l1, leafs[0], line);
    canvas.drawLine(l1, leafs[1], line);
    canvas.drawLine(r1, leafs[2], line);
    canvas.drawLine(r1, leafs[3], line);

    final link = Paint()..color = AppTheme.primary..strokeWidth = 1.4;
    for (var i = 0; i < leafs.length - 1; i++) {
      canvas.drawLine(Offset(leafs[i].dx + 18, leafs[i].dy), Offset(leafs[i + 1].dx - 18, leafs[i + 1].dy), link);
      _paintArrowHead(canvas, leafs[i], Offset(leafs[i + 1].dx - 18, leafs[i + 1].dy), link, size: 4.5);
    }

    _paintBox(canvas, Rect.fromCenter(center: root, width: 58, height: 18), 'Root', border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 9.5);
    _paintBox(canvas, Rect.fromCenter(center: l1, width: 52, height: 18), 'Internal', border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 9);
    _paintBox(canvas, Rect.fromCenter(center: r1, width: 52, height: 18), 'Internal', border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 9);
    for (final lf in leafs) {
      _paintBox(canvas, Rect.fromCenter(center: lf, width: 34, height: 15), 'Leaf', bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 8.5);
    }
  }

  /// Non-spoiler array slot probing (ZERO '해시'/'Hash' text).
  void _paintArraySlotProbing(Canvas canvas, Size size) {
    const count = 6;
    final bw = ((size.width - 36) / count).clamp(32.0, 68.0);
    final total = bw * count;
    final sx = (size.width - total) / 2;
    const y = 38.0;

    for (var i = 0; i < count; i++) {
      final x = sx + i * bw;
      final isHit = i == 2;
      final isProbe = i == 3;
      final bg = isHit ? AppTheme.dangerSoft : (isProbe ? AppTheme.primarySoft : AppTheme.surface);
      final border = isHit ? AppTheme.danger : (isProbe ? AppTheme.primary : AppTheme.surfaceBorder);
      final fg = isHit ? AppTheme.dangerDark : (isProbe ? AppTheme.primary : AppTheme.textPrimary);
      final label = isHit ? '[$i]\n충돌' : (isProbe ? '[$i]\n탐사' : '[$i]');
      _paintBox(canvas, Rect.fromLTWH(x + 2, y, bw - 4, 34), label, bg: bg, border: border, textColor: fg, fontSize: 9.5);
    }

    // Incoming arrow to slot [2]
    final hitX = sx + 2 * bw + bw / 2;
    final probeX = sx + 3 * bw + bw / 2;
    final red = Paint()..color = AppTheme.danger..strokeWidth = 1.6;
    canvas.drawLine(Offset(hitX, 6), Offset(hitX, y - 2), red);
    _paintArrowHead(canvas, Offset(hitX, 6), Offset(hitX, y - 2), red);

    // Curved jump arc from [2] to [3]
    final arc = Path()
      ..moveTo(hitX, y - 2)
      ..quadraticBezierTo((hitX + probeX) / 2, 10, probeX, y - 2);
    final blue = Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 1.8;
    canvas.drawPath(arc, blue);
    _paintArrowHead(canvas, Offset((hitX + probeX) / 2, 10), Offset(probeX, y - 2), blue);
    _drawText(canvas, '+1 슬롯', Offset((hitX + probeX) / 2 - 16, 4), AppTheme.primary, 9.5, bold: true);
  }

  /// Non-spoiler divide-and-conquer tree (ZERO '병합'/'Merge' text).
  void _paintDivideAndConquer(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final top = Rect.fromCenter(center: Offset(cx, 16), width: 108, height: 22);
    final leftMid = Rect.fromCenter(center: Offset(cx - 64, 48), width: 66, height: 20);
    final rightMid = Rect.fromCenter(center: Offset(cx + 64, 48), width: 66, height: 20);
    final leaves = ['38', '27', '43', '10'];
    final lx = [cx - 96, cx - 32, cx + 32, cx + 96];

    final line = Paint()..color = AppTheme.textMuted..strokeWidth = 1.2;
    canvas.drawLine(Offset(cx, top.bottom), Offset(leftMid.center.dx, leftMid.top), line);
    canvas.drawLine(Offset(cx, top.bottom), Offset(rightMid.center.dx, rightMid.top), line);
    canvas.drawLine(Offset(leftMid.center.dx, leftMid.bottom), Offset(lx[0], 70), line);
    canvas.drawLine(Offset(leftMid.center.dx, leftMid.bottom), Offset(lx[1], 70), line);
    canvas.drawLine(Offset(rightMid.center.dx, rightMid.bottom), Offset(lx[2], 70), line);
    canvas.drawLine(Offset(rightMid.center.dx, rightMid.bottom), Offset(lx[3], 70), line);

    _paintBox(canvas, top, '38 | 27 | 43 | 10', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 10);
    _paintBox(canvas, leftMid, '38 | 27', fontSize: 9.5);
    _paintBox(canvas, rightMid, '43 | 10', fontSize: 9.5);
    for (var i = 0; i < 4; i++) {
      _paintBox(canvas, Rect.fromCenter(center: Offset(lx[i], 79), width: 32, height: 18), leaves[i], bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 9.5);
    }
    _drawText(canvas, '단계 수: log₂ n · 단계당 비교: O(n)', Offset(8, size.height - 14), AppTheme.textSecondary, 9.5, bold: true);
  }

  void _paintBinarySearch(Canvas canvas, Size size) {
    const count = 8;
    final bw = ((size.width - 40) / count).clamp(24.0, 64.0);
    final total = bw * count;
    final sx = (size.width - total) / 2;
    const y = 30.0;
    for (var i = 0; i < count; i++) {
      final x = sx + i * bw;
      final isMid = i == 4;
      _paintBox(
        canvas,
        Rect.fromLTWH(x + 2, y, bw - 4, 28),
        '${(i + 1) * 5}',
        bg: isMid ? AppTheme.primary : (i < 4 ? AppTheme.bg : AppTheme.primarySoft),
        border: isMid ? AppTheme.primary : AppTheme.surfaceBorder,
        textColor: isMid ? Colors.white : AppTheme.textPrimary,
        fontSize: 10.5,
      );
    }
    _drawText(canvas, 'low', Offset(sx + 4, 10), AppTheme.textMuted, 10, bold: true);
    _drawText(canvas, 'mid (O(log n))', Offset(sx + 4 * bw - 14, 10), AppTheme.primary, 10, bold: true);
    _drawText(canvas, 'high', Offset(sx + total - 26, 10), AppTheme.textMuted, 10, bold: true);
  }

  void _paintCpuGantt(Canvas canvas, Size size) {
    final segments = [
      ('P1', 0.25, AppTheme.primary),
      ('P2', 0.20, AppTheme.success),
      ('P3', 0.30, AppTheme.warning),
      ('P1', 0.25, AppTheme.primary),
    ];
    final usableW = size.width - 24;
    var curX = 12.0;
    for (final s in segments) {
      final segW = usableW * s.$2;
      _paintBox(canvas, Rect.fromLTWH(curX + 1, 24, segW - 2, 34), s.$1, bg: s.$3.withValues(alpha: 0.16), border: s.$3, textColor: s.$3, fontSize: 11);
      curX += segW;
    }
    _drawText(canvas, '0', const Offset(10, 62), AppTheme.textMuted, 9.5);
    _drawText(canvas, 'time →', Offset(size.width - 48, 62), AppTheme.textMuted, 9.5);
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
  rotationalInertia,
  relativity,
}

PhysicsDiagramTopic classifyPhysicsTopic(String prompt, [List<String> tags = const []]) {
  final text = '${prompt.toLowerCase()} ${tags.join(' ').toLowerCase()}';
  if (text.contains('관성모멘트') || text.contains('원판') || text.contains('회전')) {
    return PhysicsDiagramTopic.rotationalInertia;
  }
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
    case PhysicsDiagramTopic.rotationalInertia:
      return '회전 역학 · 관성모멘트 (I = ∫ r² dm)';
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
                PhysicsDiagramTopic.rotationalInertia => _RotationalInertiaPainter(),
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

class _RotationalInertiaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, 34, Paint()..color = AppTheme.primarySoft);
    canvas.drawCircle(center, 34, Paint()..color = AppTheme.surfaceBorder..style = PaintingStyle.stroke..strokeWidth = 1.5);
    canvas.drawCircle(center, 22, Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 4.0);
    canvas.drawCircle(center, 3.5, Paint()..color = AppTheme.textPrimary);
    canvas.drawLine(center, Offset(center.dx + 22, center.dy), Paint()..color = AppTheme.danger..strokeWidth = 1.6);
    _drawText(canvas, 'r', Offset(center.dx + 8, center.dy - 14), AppTheme.dangerDark, 10.5, bold: true);
    _drawText(canvas, 'dr', Offset(center.dx + 26, center.dy - 7), AppTheme.primary, 10, bold: true);
    _drawText(canvas, 'I = ∫ r² dm', Offset(center.dx + 46, center.dy - 8), AppTheme.textPrimary, 11, bold: true);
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
