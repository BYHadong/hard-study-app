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

/// Shared responsive canvas height for CS & Physics diagrams so diagrams
/// occupy ~50% of the desktop/mobile viewport while keeping short 800x600
/// default widget-test viewports compact enough for hit-testing.
double computeSubjectDiagramCanvasHeight(Size mediaSize, {bool compact = false}) {
  if (mediaSize.width >= 960) {
    return compact
        ? (mediaSize.height * 0.28).clamp(220.0, 340.0)
        : (mediaSize.height * 0.43).clamp(320.0, 560.0);
  }
  if (mediaSize.height >= 700) {
    return compact ? 210.0 : (mediaSize.height * 0.34).clamp(240.0, 340.0);
  }
  return 165.0;
}

class CsArchitectureStrip extends StatelessWidget {
  final String prompt;
  final List<String> tags;
  final bool? isHashTopic;
  final CsDiagramTopic? explicitTopic;
  final bool compact;

  const CsArchitectureStrip({
    super.key,
    this.prompt = '',
    this.tags = const [],
    this.isHashTopic,
    this.explicitTopic,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final topic = explicitTopic ??
        (isHashTopic == true ? CsDiagramTopic.arraySlotProbing : classifyCsTopic(prompt, tags));
    if (topic == CsDiagramTopic.none) {
      return const SizedBox.shrink();
    }

    final mediaSize = MediaQuery.sizeOf(context);
    final isWide = mediaSize.width >= 960;
    final canvasHeight = computeSubjectDiagramCanvasHeight(mediaSize, compact: compact);

    return Container(
      key: const Key('cs_architecture_diagram'),
      width: double.infinity,
      padding: EdgeInsets.all(isWide ? 18 : 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_tree_rounded, size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  csDiagramTitle(topic),
                  style: TextStyle(
                    fontSize: isWide ? 14.5 : 13.0,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: isWide ? 12 : 10),
          switch (topic) {
            CsDiagramTopic.httpInspectorCard => _buildHttpInspectorCard(canvasHeight, isWide),
            CsDiagramTopic.dbTransactionLedger => _buildDbTransactionLedger(canvasHeight, isWide),
            _ => Container(
                width: double.infinity,
                height: canvasHeight,
                padding: EdgeInsets.all(isWide ? 12 : 8),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppTheme.hairline),
                ),
                child: CustomPaint(painter: _CsDiagramPainter(topic: topic)),
              ),
          },
        ],
      ),
    );
  }

  /// Non-spoiler HTTP request inspector card (no '400' spoiler).
  Widget _buildHttpInspectorCard(double canvasHeight, bool isWide) {
    const bands = [
      ('1xx 정보', Color(0xFF64748B), Color(0xFFF1F5F9)),
      ('2xx 성공', AppTheme.successDark, AppTheme.successSoft),
      ('3xx 리다이렉트', AppTheme.secondary, Color(0xFFE0F2FE)),
      ('4xx 클라이언트', AppTheme.warningDark, AppTheme.warningSoft),
      ('5xx 서버', AppTheme.dangerDark, AppTheme.dangerSoft),
    ];

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: canvasHeight),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isWide ? 20 : 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppTheme.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: isWide ? 18 : 12, vertical: isWide ? 16 : 12),
              decoration: BoxDecoration(
                color: AppTheme.codeBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  'GET /v1/items?count=-1 HTTP/1.1\nHost: api.example.com  ·  Accept: application/json\nUser-Agent: HardStudyClient/1.0  ·  Connection: keep-alive',
                  style: TextStyle(
                    fontFamily: 'Consolas',
                    fontSize: isWide ? 15.0 : 12.0,
                    height: 1.55,
                    color: AppTheme.codeText,
                  ),
                ),
              ),
            ),
            SizedBox(height: isWide ? 16 : 12),
            Text(
              'HTTP 상태 코드 대역 분류',
              style: TextStyle(
                fontSize: isWide ? 13.5 : 12.0,
                fontWeight: FontWeight.w800,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: bands.map((b) {
                return Container(
                  padding: EdgeInsets.symmetric(horizontal: isWide ? 14 : 10, vertical: isWide ? 9 : 6),
                  decoration: BoxDecoration(
                    color: b.$3,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: b.$2.withValues(alpha: 0.45)),
                  ),
                  child: Text(
                    b.$1,
                    style: TextStyle(fontSize: isWide ? 13.5 : 11.5, fontWeight: FontWeight.w800, color: b.$2),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  /// Non-spoiler DB transaction ledger widget (no '원자성' spoiler).
  Widget _buildDbTransactionLedger(double canvasHeight, bool isWide) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: canvasHeight),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isWide ? 20 : 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppTheme.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.hairline),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: isWide ? 20 : 12, vertical: isWide ? 16 : 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text('계좌 A (출금)', style: TextStyle(fontSize: isWide ? 15.5 : 13.0, fontWeight: FontWeight.w800)),
                          Text('100 → 50  (-50)', style: TextStyle(fontFamily: 'Consolas', fontSize: isWide ? 15.5 : 12.5, fontWeight: FontWeight.w800, color: AppTheme.dangerDark)),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppTheme.hairline),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: isWide ? 20 : 12, vertical: isWide ? 16 : 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text('계좌 B (입금)', style: TextStyle(fontSize: isWide ? 15.5 : 13.0, fontWeight: FontWeight.w800)),
                          Text('100 → 150  (+50)', style: TextStyle(fontFamily: 'Consolas', fontSize: isWide ? 15.5 : 12.5, fontWeight: FontWeight.w800, color: AppTheme.successDark)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: isWide ? 16 : 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _ledgerPill('Commit: 변경 전체 확정', AppTheme.successDark, AppTheme.successSoft, AppTheme.successBorder, isWide),
                _ledgerPill('Abort: 변경 전 상태 복구', AppTheme.dangerDark, AppTheme.dangerSoft, AppTheme.dangerBorder, isWide),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ledgerPill(String label, Color fg, Color bg, Color border, bool isWide) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 16 : 10, vertical: isWide ? 10 : 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Text(label, style: TextStyle(fontSize: isWide ? 14.0 : 11.5, fontWeight: FontWeight.w800, color: fg)),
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

  double _unit(Size size) => (math.min(size.width / 620.0, size.height / 270.0)).clamp(0.72, 1.85);

  void _paintArrowHead(Canvas canvas, Offset from, Offset to, Paint paint, {double size = 8.5}) {
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    final p1 = Offset(to.dx - size * math.cos(angle - 0.5), to.dy - size * math.sin(angle - 0.5));
    final p2 = Offset(to.dx - size * math.cos(angle + 0.5), to.dy - size * math.sin(angle + 0.5));
    canvas.drawLine(to, p1, paint);
    canvas.drawLine(to, p2, paint);
  }

  void _paintBox(
    Canvas canvas,
    Rect rect,
    String label, {
    Color bg = AppTheme.surface,
    Color border = AppTheme.surfaceBorder,
    Color textColor = AppTheme.textPrimary,
    double fontSize = 13.5,
    double radius = 10,
    double strokeWidth = 2.0,
  }) {
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(rr, Paint()..color = bg);
    canvas.drawRRect(rr, Paint()..color = border..style = PaintingStyle.stroke..strokeWidth = strokeWidth);
    if (label.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(text: label, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800, color: textColor, height: 1.2)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: math.max(10.0, rect.width - 8));
    tp.paint(canvas, Offset(rect.left + (rect.width - tp.width) / 2, rect.top + (rect.height - tp.height) / 2));
  }

  void _paintTlbBranch(Canvas canvas, Size size) {
    final u = _unit(size);
    final w = size.width;
    final h = size.height;
    final cy = h * 0.50;
    final boxH = (h * 0.28).clamp(38.0, 96.0);
    final vaRect = Rect.fromCenter(center: Offset(w * 0.14, cy), width: w * 0.20, height: boxH);
    final tlbRect = Rect.fromCenter(center: Offset(w * 0.39, cy), width: w * 0.18, height: boxH);
    final hitFrame = Rect.fromCenter(center: Offset(w * 0.77, h * 0.22), width: w * 0.36, height: boxH * 0.92);
    final ptRect = Rect.fromCenter(center: Offset(w * 0.65, h * 0.78), width: w * 0.18, height: boxH * 0.92);
    final missFrame = Rect.fromCenter(center: Offset(w * 0.86, h * 0.78), width: w * 0.18, height: boxH * 0.92);

    _paintBox(canvas, vaRect, '가상 주소\nVPN | Offset', fontSize: 12.5 * u, radius: 10 * u, strokeWidth: 2.0 * u);
    _paintBox(canvas, tlbRect, 'TLB 조회\n(캐시)', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 12.5 * u, radius: 10 * u, strokeWidth: 2.4 * u);
    _paintBox(canvas, hitFrame, '물리 프레임\n(메모리 접근 1회)', bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 12.0 * u, radius: 10 * u, strokeWidth: 2.2 * u);
    _paintBox(canvas, ptRect, '페이지\n테이블', bg: AppTheme.warningSoft, border: AppTheme.warning, textColor: AppTheme.warningDark, fontSize: 11.5 * u, radius: 10 * u, strokeWidth: 2.0 * u);
    _paintBox(canvas, missFrame, '프레임\n(2회 접근)', bg: AppTheme.warningSoft, border: AppTheme.warning, textColor: AppTheme.warningDark, fontSize: 11.5 * u, radius: 10 * u, strokeWidth: 2.0 * u);

    final neutral = Paint()..color = AppTheme.textSecondary..strokeWidth = 2.4 * u;
    canvas.drawLine(Offset(vaRect.right, cy), Offset(tlbRect.left, cy), neutral);
    _paintArrowHead(canvas, Offset(vaRect.right, cy), Offset(tlbRect.left, cy), neutral, size: 8.5 * u);

    final green = Paint()..color = AppTheme.success..strokeWidth = 2.8 * u;
    final hitStart = Offset(tlbRect.right, cy - boxH * 0.22);
    final hitEnd = Offset(hitFrame.left, hitFrame.center.dy);
    canvas.drawLine(hitStart, hitEnd, green);
    _paintArrowHead(canvas, hitStart, hitEnd, green, size: 8.5 * u);
    _drawText(canvas, 'HIT', Offset((hitStart.dx + hitEnd.dx) / 2 - 14 * u, hitStart.dy - 24 * u), AppTheme.successDark, 12.5 * u, bold: true);

    final amber = Paint()..color = AppTheme.warning..strokeWidth = 2.6 * u;
    final missStart = Offset(tlbRect.right, cy + boxH * 0.22);
    final missEnd = Offset(ptRect.left, ptRect.center.dy);
    canvas.drawLine(missStart, missEnd, amber);
    _paintArrowHead(canvas, missStart, missEnd, amber, size: 8.5 * u);
    _drawText(canvas, 'MISS', Offset((missStart.dx + missEnd.dx) / 2 - 18 * u, missEnd.dy - 4 * u), AppTheme.warningDark, 12.5 * u, bold: true);

    canvas.drawLine(Offset(ptRect.right, ptRect.center.dy), Offset(missFrame.left, missFrame.center.dy), amber);
    _paintArrowHead(canvas, Offset(ptRect.right, ptRect.center.dy), Offset(missFrame.left, missFrame.center.dy), amber, size: 8.0 * u);
  }

  void _paintThrashingCurve(Canvas canvas, Size size) {
    final u = _unit(size);
    final left = size.width * 0.09;
    final right = size.width * 0.95;
    final top = size.height * 0.12;
    final bottom = size.height * 0.84;
    final peakX = left + (right - left) * 0.56;

    // Subtle gridlines
    final grid = Paint()..color = AppTheme.hairline..strokeWidth = 1.0;
    for (var i = 1; i <= 3; i++) {
      final gy = top + (bottom - top) * (i / 4.0);
      canvas.drawLine(Offset(left, gy), Offset(right, gy), grid);
    }

    // Soft Cobalt fill under rising curve
    final fillRise = Path()
      ..moveTo(left + 2, bottom)
      ..quadraticBezierTo(left + (peakX - left) * 0.35, top + (bottom - top) * 0.06, peakX, top + 6 * u)
      ..lineTo(peakX, bottom)
      ..close();
    canvas.drawPath(fillRise, Paint()..color = AppTheme.primary.withValues(alpha: 0.09));

    // Soft Crimson danger zone past N*
    canvas.drawRect(
      Rect.fromLTRB(peakX, top, right, bottom),
      Paint()..color = AppTheme.danger.withValues(alpha: 0.06),
    );

    final axis = Paint()..color = AppTheme.textSecondary..strokeWidth = 2.2 * u;
    canvas.drawLine(Offset(left, bottom), Offset(right, bottom), axis);
    canvas.drawLine(Offset(left, bottom), Offset(left, top), axis);

    final rise = Path()
      ..moveTo(left + 2, bottom - 2)
      ..quadraticBezierTo(left + (peakX - left) * 0.35, top + (bottom - top) * 0.06, peakX, top + 6 * u);
    canvas.drawPath(rise, Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 3.2 * u);

    final drop = Path()
      ..moveTo(peakX, top + 6 * u)
      ..quadraticBezierTo(peakX + (right - peakX) * 0.25, top + (bottom - top) * 0.14, right - 10, bottom - 4);
    _drawDashedPath(canvas, drop, Paint()..color = AppTheme.danger..style = PaintingStyle.stroke..strokeWidth = 3.0 * u, dash: 7 * u, gap: 5 * u);

    _drawDashedPath(
      canvas,
      Path()..moveTo(peakX, top + 6 * u)..lineTo(peakX, bottom),
      Paint()..color = AppTheme.textMuted..style = PaintingStyle.stroke..strokeWidth = 1.6 * u,
      dash: 5 * u,
      gap: 4 * u,
    );
    _drawText(canvas, 'N*', Offset(peakX - 9 * u, bottom + 4 * u), AppTheme.dangerDark, 13.5 * u, bold: true);
    _drawText(canvas, 'CPU\n이용률', Offset(left - 44 * u, top), AppTheme.textSecondary, 11.5 * u, bold: true);
    _drawText(canvas, '동시 프로세스 수 (N)', Offset(right - 138 * u, bottom + 5 * u), AppTheme.textSecondary, 12.0 * u, bold: true);
    _drawText(canvas, '급격한 성능 저하 구간 (?)', Offset(peakX + 10 * u, top + 18 * u), AppTheme.dangerDark, 12.5 * u, bold: true);
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint, {double dash = 6, double gap = 4}) {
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
    final u = _unit(size);
    final cx = size.width / 2;
    final cy = size.height / 2;
    final dx = size.width * 0.27;
    final dy = size.height * 0.28;
    final bw = (size.width * 0.16).clamp(56.0, 120.0);
    final bh = (size.height * 0.24).clamp(32.0, 82.0);
    final p1 = Offset(cx - dx, cy - dy);
    final r1 = Offset(cx + dx, cy - dy);
    final p2 = Offset(cx + dx, cy + dy);
    final r2 = Offset(cx - dx, cy + dy);

    final reqPaint = Paint()..color = AppTheme.danger..strokeWidth = 2.8 * u;
    final holdPaint = Paint()..color = AppTheme.warningDark..strokeWidth = 2.8 * u;

    final p1r1s = Offset(p1.dx + bw / 2, p1.dy);
    final p1r1e = Offset(r1.dx - bw / 2, r1.dy);
    canvas.drawLine(p1r1s, p1r1e, reqPaint);
    _paintArrowHead(canvas, p1r1s, p1r1e, reqPaint, size: 8.5 * u);
    _drawText(canvas, '요청', Offset(cx - 14 * u, p1.dy - 20 * u), AppTheme.dangerDark, 12.0 * u, bold: true);

    final r1p2s = Offset(r1.dx, r1.dy + bh / 2);
    final r1p2e = Offset(p2.dx, p2.dy - bh / 2);
    canvas.drawLine(r1p2s, r1p2e, holdPaint);
    _paintArrowHead(canvas, r1p2s, r1p2e, holdPaint, size: 8.5 * u);
    _drawText(canvas, '할당', Offset(r1.dx + 8 * u, cy - 8 * u), AppTheme.warningDark, 12.0 * u, bold: true);

    final p2r2s = Offset(p2.dx - bw / 2, p2.dy);
    final p2r2e = Offset(r2.dx + bw / 2, r2.dy);
    canvas.drawLine(p2r2s, p2r2e, reqPaint);
    _paintArrowHead(canvas, p2r2s, p2r2e, reqPaint, size: 8.5 * u);
    _drawText(canvas, '요청', Offset(cx - 14 * u, p2.dy + 5 * u), AppTheme.dangerDark, 12.0 * u, bold: true);

    final r2p1s = Offset(r2.dx, r2.dy - bh / 2);
    final r2p1e = Offset(p1.dx, p1.dy + bh / 2);
    canvas.drawLine(r2p1s, r2p1e, holdPaint);
    _paintArrowHead(canvas, r2p1s, r2p1e, holdPaint, size: 8.5 * u);
    _drawText(canvas, '할당', Offset(r2.dx - 34 * u, cy - 8 * u), AppTheme.warningDark, 12.0 * u, bold: true);

    for (final entry in [('P₁', p1, AppTheme.primary), ('R₁', r1, AppTheme.warningDark), ('P₂', p2, AppTheme.primary), ('R₂', r2, AppTheme.warningDark)]) {
      _paintBox(
        canvas,
        Rect.fromCenter(center: entry.$2, width: bw, height: bh),
        entry.$1,
        bg: entry.$3.withValues(alpha: 0.14),
        border: entry.$3,
        textColor: entry.$3,
        fontSize: 16.0 * u,
        radius: 10 * u,
        strokeWidth: 2.4 * u,
      );
    }

    _paintBox(
      canvas,
      Rect.fromCenter(center: Offset(cx, cy), width: (size.width * 0.28).clamp(110.0, 220.0), height: (34 * u).clamp(26.0, 56.0)),
      '순환 대기 (Cycle?)',
      bg: AppTheme.dangerSoft,
      border: AppTheme.danger,
      textColor: AppTheme.dangerDark,
      fontSize: 12.5 * u,
      radius: 10 * u,
      strokeWidth: 1.8 * u,
    );
  }

  void _paintProcessThreadLayout(Canvas canvas, Size size) {
    final u = _unit(size);
    final procW = size.width * 0.56;
    final procRect = Rect.fromLTWH(size.width * 0.03, size.height * 0.08, procW, size.height * 0.84);
    _paintBox(canvas, procRect, '', bg: AppTheme.surfaceElevated, border: AppTheme.primary, radius: 12 * u, strokeWidth: 2.2 * u);
    _drawText(canvas, '단일 프로세스 (공유 메모리)', Offset(procRect.left + 14 * u, procRect.top + 8 * u), AppTheme.primary, 13.0 * u, bold: true);

    final laneW = procW - 28 * u;
    final laneH = procRect.height * 0.30;
    final l1 = Rect.fromLTWH(procRect.left + 14 * u, procRect.top + procRect.height * 0.26, laneW, laneH);
    final l2 = Rect.fromLTWH(procRect.left + 14 * u, procRect.top + procRect.height * 0.62, laneW, laneH);
    _paintBox(canvas, l1, '실행 흐름 T₁  (독립 스택)', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 13.0 * u, radius: 9 * u, strokeWidth: 2.0 * u);
    _paintBox(canvas, l2, '실행 흐름 T₂  (독립 스택)', bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 13.0 * u, radius: 9 * u, strokeWidth: 2.0 * u);

    final coreX = size.width * 0.66;
    final coreW = size.width * 0.31;
    final c0 = Rect.fromLTWH(coreX, l1.top, coreW, laneH);
    final c1 = Rect.fromLTWH(coreX, l2.top, coreW, laneH);
    _paintBox(canvas, c0, 'CPU Core 0', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 13.5 * u, radius: 10 * u, strokeWidth: 2.2 * u);
    _paintBox(canvas, c1, 'CPU Core 1', bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 13.5 * u, radius: 10 * u, strokeWidth: 2.2 * u);

    final pBlue = Paint()..color = AppTheme.primary..strokeWidth = 2.8 * u;
    final pGreen = Paint()..color = AppTheme.success..strokeWidth = 2.8 * u;
    canvas.drawLine(Offset(l1.right, l1.center.dy), Offset(c0.left, c0.center.dy), pBlue);
    _paintArrowHead(canvas, Offset(l1.right, l1.center.dy), Offset(c0.left, c0.center.dy), pBlue, size: 8.5 * u);
    canvas.drawLine(Offset(l2.right, l2.center.dy), Offset(c1.left, c1.center.dy), pGreen);
    _paintArrowHead(canvas, Offset(l2.right, l2.center.dy), Offset(c1.left, c1.center.dy), pGreen, size: 8.5 * u);
  }

  void _paintTcpLadder(Canvas canvas, Size size) {
    final u = _unit(size);
    final lx = size.width * 0.20;
    final rx = size.width * 0.80;
    final topY = size.height * 0.18;
    final botY = size.height * 0.94;
    final life = Paint()..color = AppTheme.textMuted..strokeWidth = 2.6 * u;
    canvas.drawLine(Offset(lx, topY), Offset(lx, botY), life);
    canvas.drawLine(Offset(rx, topY), Offset(rx, botY), life);
    _paintBox(canvas, Rect.fromCenter(center: Offset(lx, size.height * 0.10), width: 92 * u, height: 28 * u), 'Client', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 13.5 * u, radius: 8 * u, strokeWidth: 2.0 * u);
    _paintBox(canvas, Rect.fromCenter(center: Offset(rx, size.height * 0.10), width: 92 * u, height: 28 * u), 'Server', bg: const Color(0xFFE0F2FE), border: AppTheme.secondary, textColor: AppTheme.secondary, fontSize: 13.5 * u, radius: 8 * u, strokeWidth: 2.0 * u);

    void packet(double y0, double y1, bool toRight, String label, Color color) {
      final p = Paint()..color = color..strokeWidth = 2.8 * u;
      final s = Offset(toRight ? lx : rx, size.height * y0);
      final e = Offset(toRight ? rx : lx, size.height * y1);
      canvas.drawLine(s, e, p);
      _paintArrowHead(canvas, s, e, p, size: 9.0 * u);
      final mid = Offset((s.dx + e.dx) / 2, (s.dy + e.dy) / 2 - 10 * u);
      _paintBox(canvas, Rect.fromCenter(center: mid, width: (label.length * 10.5 * u).clamp(110.0, 260.0), height: 24 * u), label, bg: AppTheme.surface, border: color, textColor: color, fontSize: 11.8 * u, radius: 12 * u, strokeWidth: 1.5 * u);
    }

    // ZERO SYN/ACK spoilers
    packet(0.26, 0.43, true, '① 연결 요청 패킷', AppTheme.primary);
    packet(0.49, 0.66, false, '② 응답 패킷', AppTheme.secondary);
    packet(0.72, 0.89, true, '③ 확인 패킷 · ESTABLISHED', AppTheme.successDark);
  }

  /// Full-canvas B+Tree hierarchy (ZERO 'Range Scan' spoiler!).
  void _paintBTree(Canvas canvas, Size size) {
    final u = _unit(size);
    final w = size.width;
    final h = size.height;

    final rootPos = Offset(w * 0.50, h * 0.16);
    final intLeft = Offset(w * 0.27, h * 0.50);
    final intRight = Offset(w * 0.73, h * 0.50);
    final leafPos = [
      Offset(w * 0.14, h * 0.83),
      Offset(w * 0.38, h * 0.83),
      Offset(w * 0.62, h * 0.83),
      Offset(w * 0.86, h * 0.83),
    ];

    final rootW = (w * 0.24).clamp(90.0, 200.0);
    final rootH = (h * 0.22).clamp(32.0, 82.0);
    final intW = (w * 0.28).clamp(96.0, 230.0);
    final intH = (h * 0.22).clamp(32.0, 82.0);
    final leafW = (w * 0.19).clamp(62.0, 175.0);
    final leafH = (h * 0.22).clamp(32.0, 82.0);

    final treeLine = Paint()..color = AppTheme.textMuted..strokeWidth = 2.4 * u;
    canvas.drawLine(Offset(rootPos.dx - rootW * 0.22, rootPos.dy + rootH / 2), Offset(intLeft.dx, intLeft.dy - intH / 2), treeLine);
    canvas.drawLine(Offset(rootPos.dx + rootW * 0.22, rootPos.dy + rootH / 2), Offset(intRight.dx, intRight.dy - intH / 2), treeLine);
    canvas.drawLine(Offset(intLeft.dx - intW * 0.22, intLeft.dy + intH / 2), Offset(leafPos[0].dx, leafPos[0].dy - leafH / 2), treeLine);
    canvas.drawLine(Offset(intLeft.dx + intW * 0.22, intLeft.dy + intH / 2), Offset(leafPos[1].dx, leafPos[1].dy - leafH / 2), treeLine);
    canvas.drawLine(Offset(intRight.dx - intW * 0.22, intRight.dy + intH / 2), Offset(leafPos[2].dx, leafPos[2].dy - leafH / 2), treeLine);
    canvas.drawLine(Offset(intRight.dx + intW * 0.22, intRight.dy + intH / 2), Offset(leafPos[3].dx, leafPos[3].dy - leafH / 2), treeLine);

    // Bold Cobalt leaf pointer chain
    final link = Paint()..color = AppTheme.primary..strokeWidth = 2.8 * u;
    for (var i = 0; i < leafPos.length - 1; i++) {
      final s = Offset(leafPos[i].dx + leafW / 2, leafPos[i].dy);
      final e = Offset(leafPos[i + 1].dx - leafW / 2, leafPos[i + 1].dy);
      canvas.drawLine(s, e, link);
      _paintArrowHead(canvas, s, e, link, size: 8.0 * u);
    }

    _paintBox(canvas, Rect.fromCenter(center: rootPos, width: rootW, height: rootH), 'Root\n[ 30 ]', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 13.5 * u, radius: 10 * u, strokeWidth: 2.5 * u);
    _paintBox(canvas, Rect.fromCenter(center: intLeft, width: intW, height: intH), 'Internal\n[ 15 | 22 ]', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 12.5 * u, radius: 10 * u, strokeWidth: 2.2 * u);
    _paintBox(canvas, Rect.fromCenter(center: intRight, width: intW, height: intH), 'Internal\n[ 42 | 58 ]', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 12.5 * u, radius: 10 * u, strokeWidth: 2.2 * u);

    const leafLabels = [
      'Leaf\n10 · 12',
      'Leaf\n15 · 22',
      'Leaf\n30 · 42',
      'Leaf\n58 · 64',
    ];
    for (var i = 0; i < leafPos.length; i++) {
      _paintBox(canvas, Rect.fromCenter(center: leafPos[i], width: leafW, height: leafH), leafLabels[i], bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 12.0 * u, radius: 10 * u, strokeWidth: 2.2 * u);
    }
  }

  /// Non-spoiler array slot probing (ZERO '해시'/'Hash' text).
  void _paintArraySlotProbing(Canvas canvas, Size size) {
    final u = _unit(size);
    const count = 6;
    final usableW = size.width * 0.86;
    final bw = usableW / count;
    final sx = (size.width - usableW) / 2;
    final bh = (size.height * 0.34).clamp(48.0, 120.0);
    final y = size.height * 0.50;

    for (var i = 0; i < count; i++) {
      final x = sx + i * bw;
      final isHit = i == 2;
      final isProbe = i == 3;
      final bg = isHit ? AppTheme.dangerSoft : (isProbe ? AppTheme.primarySoft : AppTheme.surfaceElevated);
      final border = isHit ? AppTheme.danger : (isProbe ? AppTheme.primary : AppTheme.surfaceBorder);
      final fg = isHit ? AppTheme.dangerDark : (isProbe ? AppTheme.primary : AppTheme.textPrimary);
      final label = isHit ? '[$i]\n충돌' : (isProbe ? '[$i]\n탐사' : '[$i]\n빈 슬롯');
      _paintBox(canvas, Rect.fromLTWH(x + 4, y, bw - 8, bh), label, bg: bg, border: border, textColor: fg, fontSize: 13.0 * u, radius: 10 * u, strokeWidth: isHit || isProbe ? 2.5 * u : 1.8 * u);
    }

    final hitX = sx + 2 * bw + bw / 2;
    final probeX = sx + 3 * bw + bw / 2;
    final red = Paint()..color = AppTheme.danger..strokeWidth = 2.8 * u;
    canvas.drawLine(Offset(hitX, size.height * 0.14), Offset(hitX, y - 4), red);
    _paintArrowHead(canvas, Offset(hitX, size.height * 0.14), Offset(hitX, y - 4), red, size: 9.0 * u);

    final arc = Path()
      ..moveTo(hitX, y - 4)
      ..quadraticBezierTo((hitX + probeX) / 2, size.height * 0.18, probeX, y - 4);
    final blue = Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 3.0 * u;
    canvas.drawPath(arc, blue);
    _paintArrowHead(canvas, Offset((hitX + probeX) / 2, size.height * 0.18), Offset(probeX, y - 4), blue, size: 9.0 * u);
    _drawText(canvas, '+1 슬롯 탐사', Offset((hitX + probeX) / 2 - 36 * u, size.height * 0.08), AppTheme.primary, 13.0 * u, bold: true);
  }

  /// Non-spoiler divide-and-conquer tree (ZERO '병합'/'Merge' text).
  void _paintDivideAndConquer(Canvas canvas, Size size) {
    final u = _unit(size);
    final cx = size.width / 2;
    final h = size.height;
    final w = size.width;
    final top = Rect.fromCenter(center: Offset(cx, h * 0.16), width: (w * 0.42).clamp(140.0, 320.0), height: (h * 0.22).clamp(30.0, 74.0));
    final leftMid = Rect.fromCenter(center: Offset(cx - w * 0.22, h * 0.48), width: (w * 0.24).clamp(90.0, 190.0), height: (h * 0.20).clamp(28.0, 68.0));
    final rightMid = Rect.fromCenter(center: Offset(cx + w * 0.22, h * 0.48), width: (w * 0.24).clamp(90.0, 190.0), height: (h * 0.20).clamp(28.0, 68.0));
    const leaves = ['38', '27', '43', '10'];
    final lx = [cx - w * 0.34, cx - w * 0.12, cx + w * 0.12, cx + w * 0.34];
    final leafY = h * 0.78;
    final leafW = (w * 0.14).clamp(44.0, 110.0);
    final leafH = (h * 0.19).clamp(26.0, 64.0);

    final line = Paint()..color = AppTheme.textMuted..strokeWidth = 2.4 * u;
    canvas.drawLine(Offset(cx, top.bottom), Offset(leftMid.center.dx, leftMid.top), line);
    canvas.drawLine(Offset(cx, top.bottom), Offset(rightMid.center.dx, rightMid.top), line);
    canvas.drawLine(Offset(leftMid.center.dx, leftMid.bottom), Offset(lx[0], leafY - leafH / 2), line);
    canvas.drawLine(Offset(leftMid.center.dx, leftMid.bottom), Offset(lx[1], leafY - leafH / 2), line);
    canvas.drawLine(Offset(rightMid.center.dx, rightMid.bottom), Offset(lx[2], leafY - leafH / 2), line);
    canvas.drawLine(Offset(rightMid.center.dx, rightMid.bottom), Offset(lx[3], leafY - leafH / 2), line);

    _paintBox(canvas, top, '38 | 27 | 43 | 10', bg: AppTheme.primarySoft, border: AppTheme.primary, textColor: AppTheme.primary, fontSize: 14.5 * u, radius: 10 * u, strokeWidth: 2.4 * u);
    _paintBox(canvas, leftMid, '38 | 27', fontSize: 13.5 * u, radius: 10 * u, strokeWidth: 2.0 * u);
    _paintBox(canvas, rightMid, '43 | 10', fontSize: 13.5 * u, radius: 10 * u, strokeWidth: 2.0 * u);
    for (var i = 0; i < 4; i++) {
      _paintBox(canvas, Rect.fromCenter(center: Offset(lx[i], leafY), width: leafW, height: leafH), leaves[i], bg: AppTheme.successSoft, border: AppTheme.success, textColor: AppTheme.successDark, fontSize: 14.0 * u, radius: 9 * u, strokeWidth: 2.0 * u);
    }
    _drawText(canvas, '단계 수: log₂ n  ·  단계당 비교: O(n)', Offset(w * 0.04, h * 0.90), AppTheme.textSecondary, 12.0 * u, bold: true);
  }

  void _paintBinarySearch(Canvas canvas, Size size) {
    final u = _unit(size);
    const count = 8;
    final usableW = size.width * 0.88;
    final bw = usableW / count;
    final sx = (size.width - usableW) / 2;
    final bh = (size.height * 0.32).clamp(44.0, 115.0);
    final y = size.height * 0.38;

    for (var i = 0; i < count; i++) {
      final x = sx + i * bw;
      final isMid = i == 4;
      _paintBox(
        canvas,
        Rect.fromLTWH(x + 3, y, bw - 6, bh),
        '${(i + 1) * 5}',
        bg: isMid ? AppTheme.primary : (i < 4 ? AppTheme.bg : AppTheme.primarySoft),
        border: isMid ? AppTheme.primary : AppTheme.surfaceBorder,
        textColor: isMid ? Colors.white : AppTheme.textPrimary,
        fontSize: 16.0 * u,
        radius: 9 * u,
        strokeWidth: isMid ? 2.6 * u : 1.8 * u,
      );
    }
    _drawText(canvas, 'low', Offset(sx + 6, y - 28 * u), AppTheme.textMuted, 13.0 * u, bold: true);
    _drawText(canvas, 'mid  (O(log n))', Offset(sx + 4 * bw - 26 * u, y - 28 * u), AppTheme.primary, 13.5 * u, bold: true);
    _drawText(canvas, 'high', Offset(sx + usableW - 36 * u, y - 28 * u), AppTheme.textMuted, 13.0 * u, bold: true);

    final barY = y + bh + 18 * u;
    final rangePaint = Paint()..color = AppTheme.primary..strokeWidth = 3.0 * u;
    canvas.drawLine(Offset(sx + 4 * bw, barY), Offset(sx + usableW, barY), rangePaint);
    canvas.drawLine(Offset(sx + 4 * bw, barY - 8 * u), Offset(sx + 4 * bw, barY + 8 * u), rangePaint);
    canvas.drawLine(Offset(sx + usableW, barY - 8 * u), Offset(sx + usableW, barY + 8 * u), rangePaint);
    _drawText(canvas, '다음 탐색 구간 (절반 축소)', Offset(sx + 5.2 * bw - 30 * u, barY + 8 * u), AppTheme.primary, 12.0 * u, bold: true);
  }

  void _paintCpuGantt(Canvas canvas, Size size) {
    final u = _unit(size);
    const segments = [
      ('P1', 0.25, AppTheme.primary),
      ('P2', 0.19, AppTheme.success),
      ('P3', 0.31, AppTheme.warningDark),
      ('P1', 0.25, AppTheme.primary),
    ];
    const ticks = ['0', '4', '7', '12', '16'];
    final usableW = size.width * 0.88;
    final sx = (size.width - usableW) / 2;
    final barH = (size.height * 0.36).clamp(50.0, 128.0);
    final y = size.height * 0.30;

    var curX = sx;
    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      final segW = usableW * s.$2;
      _paintBox(canvas, Rect.fromLTWH(curX + 2, y, segW - 4, barH), s.$1, bg: s.$3.withValues(alpha: 0.16), border: s.$3, textColor: s.$3, fontSize: 16.0 * u, radius: 9 * u, strokeWidth: 2.2 * u);
      _drawText(canvas, ticks[i], Offset(curX - 4 * u, y + barH + 10 * u), AppTheme.textSecondary, 13.0 * u, bold: true);
      curX += segW;
    }
    _drawText(canvas, ticks.last, Offset(curX - 10 * u, y + barH + 10 * u), AppTheme.textSecondary, 13.0 * u, bold: true);
    _drawText(canvas, 'time →', Offset(sx + usableW - 58 * u, y - 28 * u), AppTheme.textSecondary, 12.5 * u, bold: true);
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
  if (text.contains('큐비트') ||
      text.contains('양자') ||
      text.contains('bell') ||
      text.contains('벨') ||
      text.contains('하다마드') ||
      text.contains('cnot') ||
      text.contains('|0') ||
      text.contains('|φ') ||
      text.contains('hadamard') ||
      text.contains('얽힘') ||
      text.contains('파울리') ||
      text.contains('pauli') ||
      text.contains('복제 불가능') ||
      text.contains('no-cloning') ||
      text.contains('그로버') ||
      text.contains('grover') ||
      text.contains('쇼어') ||
      text.contains('shor') ||
      text.contains('결어긋남') ||
      text.contains('decoherence') ||
      text.contains('힐베르트') ||
      text.contains('2ⁿ')) {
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
  final bool compact;

  const QuantumCircuitCard({
    super.key,
    required this.prompt,
    this.tags = const [],
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final topic = classifyPhysicsTopic(prompt, tags);
    final isBell = topic == PhysicsDiagramTopic.quantumBell;
    final mediaSize = MediaQuery.sizeOf(context);
    final isWide = mediaSize.width >= 960;
    final baseHeight = computeSubjectDiagramCanvasHeight(mediaSize, compact: compact);
    final canvasHeight = isBell ? math.max(120.0, baseHeight - 44.0) : baseHeight;

    return Container(
      key: const Key('physics_quantum_diagram'),
      width: double.infinity,
      padding: EdgeInsets.all(isWide ? 18 : 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_rounded, size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  physicsDiagramTitle(topic),
                  style: TextStyle(
                    fontSize: isWide ? 14.5 : 13.0,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: isWide ? 12 : 10),
          Container(
            width: double.infinity,
            height: canvasHeight,
            padding: EdgeInsets.all(isWide ? 12 : 8),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppTheme.hairline),
            ),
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
            const SizedBox(height: 10),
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
              Flexible(
                child: Text(
                  state,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Consolas', fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 2),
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
    final u = (math.min(size.width / 620.0, size.height / 270.0)).clamp(0.72, 1.85);
    final wirePaint = Paint()
      ..color = AppTheme.textPrimary
      ..strokeWidth = 2.6 * u;
    final y0 = size.height * 0.30;
    final y1 = size.height * 0.72;
    final leftX = size.width * 0.14;
    final rightX = size.width * 0.84;

    _drawText(canvas, '|q₀⟩ |0⟩', Offset(leftX - 70 * u, y0 - 11 * u), AppTheme.textPrimary, 14.5 * u, bold: true);
    _drawText(canvas, '|q₁⟩ |0⟩', Offset(leftX - 70 * u, y1 - 11 * u), AppTheme.textPrimary, 14.5 * u, bold: true);

    canvas.drawLine(Offset(leftX, y0), Offset(rightX, y0), wirePaint);
    canvas.drawLine(Offset(leftX, y1), Offset(rightX, y1), wirePaint);

    final hx = leftX + (rightX - leftX) * 0.28;
    final gw = 56.0 * u;
    final gh = 50.0 * u;
    final hRect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(hx, y0), width: gw, height: gh), Radius.circular(10 * u));
    canvas.drawRRect(hRect, Paint()..color = AppTheme.primary);
    _drawText(canvas, 'H', Offset(hx - 8 * u, y0 - 13 * u), Colors.white, 20 * u, bold: true);

    final cx = leftX + (rightX - leftX) * 0.64;
    final tr = 20.0 * u;
    canvas.drawLine(Offset(cx, y0), Offset(cx, y1 + tr), wirePaint);
    canvas.drawCircle(Offset(cx, y0), 9.0 * u, Paint()..color = AppTheme.primary);
    canvas.drawCircle(Offset(cx, y1), tr, Paint()..color = AppTheme.surface);
    canvas.drawCircle(
      Offset(cx, y1),
      tr,
      Paint()
        ..color = AppTheme.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0 * u,
    );
    canvas.drawLine(Offset(cx - tr * 0.68, y1), Offset(cx + tr * 0.68, y1), Paint()..color = AppTheme.primary..strokeWidth = 2.8 * u);
    canvas.drawLine(Offset(cx, y1 - tr * 0.68), Offset(cx, y1 + tr * 0.68), Paint()..color = AppTheme.primary..strokeWidth = 2.8 * u);

    _drawText(canvas, '측정 M', Offset(rightX + 8 * u, y0 - 10 * u), AppTheme.successDark, 13.5 * u, bold: true);
    _drawText(canvas, '측정 M', Offset(rightX + 8 * u, y1 - 10 * u), AppTheme.successDark, 13.5 * u, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PhysicsVectorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = (math.min(size.width / 620.0, size.height / 270.0)).clamp(0.72, 1.85);
    final axis = Paint()
      ..color = AppTheme.surfaceBorder
      ..strokeWidth = 2.2 * u;
    final vec = Paint()
      ..color = AppTheme.primary
      ..strokeWidth = 3.8 * u;
    final force = Paint()
      ..color = AppTheme.success
      ..strokeWidth = 3.4 * u;

    final origin = Offset(size.width * 0.24, size.height * 0.78);
    canvas.drawLine(Offset(size.width * 0.08, origin.dy), Offset(size.width * 0.90, origin.dy), axis);
    canvas.drawLine(Offset(origin.dx, size.height * 0.90), Offset(origin.dx, size.height * 0.10), axis);

    final fEnd = Offset(size.width * 0.72, size.height * 0.24);
    final pEnd = Offset(fEnd.dx, origin.dy);
    canvas.drawLine(origin, fEnd, vec);
    canvas.drawLine(origin, pEnd, force);
    canvas.drawLine(fEnd, pEnd, Paint()..color = AppTheme.textMuted..strokeWidth = 1.6 * u);
    canvas.drawCircle(origin, 11 * u, Paint()..color = AppTheme.textPrimary);

    _drawText(canvas, 'F = ma', Offset(fEnd.dx + 8 * u, fEnd.dy - 14 * u), AppTheme.primary, 16.5 * u, bold: true);
    _drawText(canvas, 'Fx = F cos θ', Offset((origin.dx + pEnd.dx) / 2 - 42 * u, pEnd.dy + 8 * u), AppTheme.successDark, 14.5 * u, bold: true);
    _drawText(canvas, 'θ', Offset(origin.dx + 34 * u, origin.dy - 28 * u), AppTheme.textSecondary, 14.5 * u, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RotationalInertiaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = (math.min(size.width / 620.0, size.height / 270.0)).clamp(0.72, 1.85);
    final r = (math.min(size.width, size.height) * 0.35).clamp(42.0, 155.0);
    final center = Offset(size.width * 0.42, size.height / 2);
    canvas.drawCircle(center, r, Paint()..color = AppTheme.primarySoft);
    canvas.drawCircle(center, r, Paint()..color = AppTheme.surfaceBorder..style = PaintingStyle.stroke..strokeWidth = 2.6 * u);
    canvas.drawCircle(center, r * 0.64, Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 8.0 * u);
    canvas.drawCircle(center, 6.0 * u, Paint()..color = AppTheme.textPrimary);
    canvas.drawLine(center, Offset(center.dx + r * 0.64, center.dy), Paint()..color = AppTheme.danger..strokeWidth = 2.8 * u);
    _drawText(canvas, 'r', Offset(center.dx + r * 0.28, center.dy - 22 * u), AppTheme.dangerDark, 15.0 * u, bold: true);
    _drawText(canvas, 'dr', Offset(center.dx + r * 0.72, center.dy - 10 * u), AppTheme.primary, 13.5 * u, bold: true);
    _drawText(canvas, 'I = ∫ r² dm', Offset(center.dx + r + 22 * u, center.dy - 12 * u), AppTheme.textPrimary, 16.5 * u, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BlochSpherePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = (math.min(size.width / 620.0, size.height / 270.0)).clamp(0.72, 1.85);
    final r = (math.min(size.width, size.height) * 0.35).clamp(42.0, 155.0);
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, r, Paint()..color = AppTheme.primarySoft.withValues(alpha: 0.45));
    canvas.drawCircle(center, r, Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 2.6 * u);
    canvas.drawOval(Rect.fromCenter(center: center, width: r * 2, height: r * 0.48), Paint()..color = AppTheme.surfaceBorder..style = PaintingStyle.stroke..strokeWidth = 2.0 * u);
    canvas.drawLine(Offset(center.dx, center.dy - r - 10 * u), Offset(center.dx, center.dy + r + 10 * u), Paint()..color = AppTheme.textMuted..strokeWidth = 1.8 * u);
    canvas.drawLine(Offset(center.dx - r - 10 * u, center.dy), Offset(center.dx + r + 10 * u, center.dy), Paint()..color = AppTheme.textMuted..strokeWidth = 1.4 * u);
    final psi = Offset(center.dx + r * 0.62, center.dy - r * 0.56);
    canvas.drawLine(center, psi, Paint()..color = AppTheme.primary..strokeWidth = 3.8 * u);
    canvas.drawCircle(psi, 6.5 * u, Paint()..color = AppTheme.primary);
    _drawText(canvas, '|0⟩', Offset(center.dx + 10 * u, center.dy - r - 20 * u), AppTheme.textPrimary, 15.0 * u, bold: true);
    _drawText(canvas, '|1⟩', Offset(center.dx + 10 * u, center.dy + r - 4 * u), AppTheme.textPrimary, 15.0 * u, bold: true);
    _drawText(canvas, '|ψ⟩', Offset(psi.dx + 10 * u, psi.dy - 10 * u), AppTheme.primary, 16.5 * u, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EmFluxPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = (math.min(size.width / 620.0, size.height / 270.0)).clamp(0.72, 1.85);
    final cx = size.width / 2;
    final cy = size.height / 2;
    final halfW = size.width * 0.36;
    final stepY = (size.height * 0.14).clamp(14.0, 48.0);
    final field = Paint()..color = AppTheme.secondary..strokeWidth = 2.6 * u;
    for (var i = -2; i <= 2; i++) {
      final y = cy + i * stepY;
      canvas.drawLine(Offset(cx - halfW, y), Offset(cx + halfW, y), field);
      canvas.drawLine(Offset(cx + halfW - 10 * u, y - 5 * u), Offset(cx + halfW, y), field);
      canvas.drawLine(Offset(cx + halfW - 10 * u, y + 5 * u), Offset(cx + halfW, y), field);
    }
    final loopH = (size.height * 0.70).clamp(64.0, 260.0);
    final loopW = (loopH * 0.42).clamp(28.0, 110.0);
    canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: loopW, height: loopH), Paint()..color = AppTheme.primary..style = PaintingStyle.stroke..strokeWidth = 4.0 * u);
    _drawText(canvas, 'B', Offset(cx + halfW + 10 * u, cy - 11 * u), AppTheme.secondary, 18.0 * u, bold: true);
    _drawText(canvas, 'ε = -dΦ/dt', Offset(cx - halfW, size.height * 0.05), AppTheme.primary, 15.5 * u, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PendulumPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = (math.min(size.width / 620.0, size.height / 270.0)).clamp(0.72, 1.85);
    final pivot = Offset(size.width / 2, size.height * 0.10);
    final len = size.height * 0.68;
    final angle = 0.42;
    final bob = Offset(pivot.dx + len * math.sin(angle), pivot.dy + len * math.cos(angle));
    canvas.drawLine(Offset(pivot.dx - size.width * 0.18, pivot.dy), Offset(pivot.dx + size.width * 0.18, pivot.dy), Paint()..color = AppTheme.textPrimary..strokeWidth = 4.0 * u);
    canvas.drawLine(pivot, Offset(pivot.dx, pivot.dy + len * 1.05), Paint()..color = AppTheme.surfaceBorder..strokeWidth = 2.0 * u);
    canvas.drawLine(pivot, bob, Paint()..color = AppTheme.primary..strokeWidth = 3.2 * u);
    canvas.drawCircle(bob, (16.0 * u).clamp(10.0, 26.0), Paint()..color = AppTheme.primary);
    _drawText(canvas, 'L', Offset((pivot.dx + bob.dx) / 2 + 12 * u, (pivot.dy + bob.dy) / 2 - 12 * u), AppTheme.textPrimary, 16.0 * u, bold: true);
    _drawText(canvas, 'm', Offset(bob.dx + 22 * u, bob.dy - 10 * u), AppTheme.primary, 16.0 * u, bold: true);
    _drawText(canvas, 'T = 2π√(L/g)', Offset(size.width * 0.08, size.height * 0.44), AppTheme.textSecondary, 14.5 * u, bold: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LightClockPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = (math.min(size.width / 620.0, size.height / 270.0)).clamp(0.72, 1.85);
    final sx = size.width * 0.18;
    final ex = size.width * 0.82;
    final topY = size.height * 0.16;
    final botY = size.height * 0.84;
    final mirror = Paint()..color = AppTheme.textPrimary..strokeWidth = 5.0 * u;
    canvas.drawLine(Offset(sx, topY), Offset(ex, topY), mirror);
    canvas.drawLine(Offset(sx, botY), Offset(ex, botY), mirror);
    final path = Paint()..color = AppTheme.warning..strokeWidth = 3.2 * u;
    final midTop = Offset(size.width / 2, topY + 2 * u);
    canvas.drawLine(Offset(sx + size.width * 0.08, botY - 2 * u), midTop, path);
    canvas.drawLine(midTop, Offset(ex - size.width * 0.08, botY - 2 * u), path);
    _drawText(canvas, 'c Δt / 2', Offset(size.width / 2 - 36 * u, size.height * 0.46), AppTheme.warningDark, 15.0 * u, bold: true);
    _drawText(canvas, 'v →', Offset(ex + 10 * u, size.height * 0.46), AppTheme.primary, 16.5 * u, bold: true);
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
