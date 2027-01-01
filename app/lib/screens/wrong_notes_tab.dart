import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/references_card.dart';
import '../widgets/subject_visuals.dart';

class WrongNotesTab extends StatefulWidget {
  final AppController controller;
  final VoidCallback onJumpToCommander;

  const WrongNotesTab({
    super.key,
    required this.controller,
    required this.onJumpToCommander,
  });

  @override
  State<WrongNotesTab> createState() => _WrongNotesTabState();
}

class _WrongNotesTabState extends State<WrongNotesTab> {
  String _filter = '';
  int? _selectedQuestionId;

  static const _filters = [
    ('', '전체'),
    ('CS', '컴퓨터공학'),
    ('Physics', '물리학'),
    ('Quantum', '양자컴퓨터'),
    ('Japanese', '일본어'),
    ('English', '영어'),
  ];

  @override
  Widget build(BuildContext context) {
    final allItems = widget.controller.wrongNotes;
    final items = allItems.where((item) {
      if (_filter.isEmpty) return true;
      return item.subjectCode == _filter;
    }).toList();
    final criticalCount = items.where((e) => e.wrongCount >= 3).length;
    final dontKnowItemCount = items.where((e) => e.dontKnowCount > 0).length;
    final totalSolved = widget.controller.stats?.weekSolved ?? 0;

    WrongNoteItem? selectedItem;
    if (items.isNotEmpty) {
      selectedItem = items.firstWhere(
        (e) => e.questionId == _selectedQuestionId,
        orElse: () => items.first,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPc = constraints.maxWidth >= 900;

        if (!isPc) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMobileHeader(items, selectedItem),
                const SizedBox(height: 12),
                _buildSm2SummaryRow(items.length, criticalCount, dontKnowItemCount, totalSolved, isPc: false),
                const SizedBox(height: 12),
                _buildFilterPills(),
                const SizedBox(height: 12),
                if (widget.controller.loadingWrongNotes)
                  const Center(child: Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator()))
                else if (items.isEmpty)
                  _buildEmptyCard()
                else
                  ...items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildDetailInspector(item),
                      )),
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
              _buildPcHeader(items, selectedItem),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSm2SummaryRow(items.length, criticalCount, dontKnowItemCount, totalSolved, isPc: true),
                      const SizedBox(height: 16),
                      Expanded(
                        child: widget.controller.loadingWrongNotes
                            ? const Center(child: CircularProgressIndicator())
                            : items.isEmpty
                                ? _buildEmptyCard()
                                : Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      SizedBox(
                                        width: 340,
                                        child: Container(
                                          padding: const EdgeInsets.only(right: 16),
                                          decoration: const BoxDecoration(
                                            border: Border(right: BorderSide(color: AppTheme.hairline)),
                                          ),
                                          child: ListView.builder(
                                            itemCount: items.length,
                                            itemBuilder: (_, i) {
                                              final item = items[i];
                                              final isSel = item.questionId == selectedItem?.questionId;
                                              return _buildMasterCard(item, isSel);
                                            },
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 20),
                                      Expanded(
                                        child: SingleChildScrollView(
                                          child: _buildDetailInspector(selectedItem!),
                                        ),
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
        );
      },
    );
  }

  Widget _buildPcHeader(List<WrongNoteItem> items, WrongNoteItem? selectedItem) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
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
                  '오답 복습장',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: -0.4),
                ),
                SizedBox(height: 3),
                Text(
                  'SM-2 망각곡선 간격 반복 스케줄러 · 틀린 이유와 검증된 복수 출처를 함께 대조합니다',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => widget.controller.loadWrongNotes(subjectCode: _filter.isEmpty ? null : _filter),
            tooltip: '새로고침',
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textSecondary),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: items.isEmpty
                ? null
                : () {
                    widget.controller.launchWrongNotesBattle(items, startWith: selectedItem);
                    widget.onJumpToCommander();
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.replay_rounded, size: 18, color: Colors.white),
            label: const Text('오답 복수전 바로 시작', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader(List<WrongNoteItem> items, WrongNoteItem? selectedItem) {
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
                child: Text('오답 복습장', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                onPressed: () => widget.controller.loadWrongNotes(subjectCode: _filter.isEmpty ? null : _filter),
                icon: const Icon(Icons.refresh_rounded, color: AppTheme.textSecondary),
              ),
            ],
          ),
          const Text(
            'SM-2 간격 반복 · 틀린 이유와 검증된 복수 출처 대조',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  widget.controller.launchWrongNotesBattle(items, startWith: selectedItem);
                  widget.onJumpToCommander();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.replay_rounded, color: Colors.white),
                label: const Text('오답 복수전 바로 시작'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSm2SummaryRow(int dueCount, int criticalCount, int dontKnowItemCount, int totalSolved, {required bool isPc}) {
    final tiles = [
      _Sm2Tile(
        value: '$dueCount문항',
        label: '오늘 복습 대기',
        bg: AppTheme.surfaceElevated,
        border: AppTheme.hairline,
        valueColor: AppTheme.textPrimary,
      ),
      _Sm2Tile(
        value: '$criticalCount문항',
        label: '집중 관리 (3회+ 오답)',
        bg: const Color(0xFFFEF2F2),
        border: const Color(0xFFFECACA),
        valueColor: AppTheme.danger,
      ),
      _Sm2Tile(
        value: '$dontKnowItemCount문항',
        label: '모르겠음 복습',
        bg: const Color(0xFFEEF2FF),
        border: const Color(0xFFC7D2FE),
        valueColor: const Color(0xFF4338CA),
      ),
      _Sm2Tile(
        value: '$totalSolved문항',
        label: '누적 학습 완료',
        bg: const Color(0xFFECFDF5),
        border: const Color(0xFFA7F3D0),
        valueColor: AppTheme.success,
      ),
    ];

    if (!isPc) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: tiles[0]),
              const SizedBox(width: 8),
              Expanded(child: tiles[1]),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: tiles[2]),
              const SizedBox(width: 8),
              Expanded(child: tiles[3]),
            ],
          ),
        ],
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: tiles.map((t) => SizedBox(width: 158, child: t)).toList(),
        ),
        _buildFilterPills(),
      ],
    );
  }

  Widget _buildFilterPills() {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: _filters.map((f) {
        final active = _filter == f.$1;
        final label = f.$1.isEmpty ? '전체 (${widget.controller.wrongNotes.length})' : f.$2;
        return InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            setState(() {
              _filter = f.$1;
              _selectedQuestionId = null;
            });
            widget.controller.loadWrongNotes(subjectCode: f.$1.isEmpty ? null : f.$1);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: active ? const Color(0xFFEFF6FF) : AppTheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active ? AppTheme.primary : AppTheme.surfaceBorder,
                width: active ? 1.5 : 1,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: active ? AppTheme.primary : AppTheme.textSecondary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyCard() {
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.hairline),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.task_alt_rounded, size: 36, color: AppTheme.success),
            const SizedBox(height: 10),
            const Text(
              '오답 노트가 비어 있습니다. 완벽하거나 아직 문제를 안 풀었군요!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: widget.onJumpToCommander,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              icon: const Icon(Icons.bolt_rounded, size: 17, color: Colors.white),
              label: const Text('홈 · 미션 풀러 가기', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMasterCard(WrongNoteItem item, bool isSelected) {
    final isDontKnowOnly = item.wrongCount == 0 && item.dontKnowCount > 0;
    final isCritical = item.wrongCount >= 3;
    final badgeBg = isDontKnowOnly
        ? const Color(0xFFEEF2FF)
        : (isCritical ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB));
    final badgeBorder = isDontKnowOnly
        ? const Color(0xFFC7D2FE)
        : (isCritical ? const Color(0xFFFECACA) : const Color(0xFFFDE68A));
    final badgeFg = isDontKnowOnly
        ? const Color(0xFF4338CA)
        : (isCritical ? AppTheme.danger : const Color(0xFFB45309));
    final badgeText = isDontKnowOnly
        ? '모르겠음 ${item.dontKnowCount}회'
        : (item.dontKnowCount > 0
            ? '오답 ${item.wrongCount} · 모르겠음 ${item.dontKnowCount}'
            : '${item.wrongCount}회 오답');
    final nextStr = (item.nextReviewAt != null && item.nextReviewAt!.isNotEmpty)
        ? item.nextReviewAt!.split('T').first
        : '오늘 복습 도래';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () => setState(() => _selectedQuestionId = item.questionId),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFEFF6FF) : AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: isSelected ? AppTheme.primary : AppTheme.hairline,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFDBEAFE) : AppTheme.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: isSelected ? const Color(0xFFBFDBFE) : AppTheme.hairline),
                    ),
                    child: Text(
                      subjectLabel(item.subjectCode),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: badgeBorder),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: badgeFg),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.prompt,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, height: 1.35),
              ),
              const SizedBox(height: 5),
              Text(
                'SM-2 · 다음 복습 $nextStr',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailInspector(WrongNoteItem item) {
    final codeParts = extractCodeBlock(item.prompt);
    final isPhysics = item.subjectCode == 'Physics' || item.subjectCode == 'Quantum';
    final isCsWithCode = item.subjectCode == 'CS' && codeParts.code != null;
    final lastDate = (item.lastAttemptedAt != null && item.lastAttemptedAt!.isNotEmpty)
        ? item.lastAttemptedAt!.split('T').first
        : '최근';
    final nextDate = (item.nextReviewAt != null && item.nextReviewAt!.isNotEmpty)
        ? item.nextReviewAt!.split('T').first
        : '오늘 도래';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    codeParts.before.isNotEmpty ? codeParts.before : item.prompt,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, height: 1.35),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (item.wrongCount == 0 && item.dontKnowCount > 0)
                        ? '${subjectLabel(item.subjectCode)} · 모르겠음 ${item.dontKnowCount}회${item.references.isNotEmpty ? ' · 출처 ${item.references.length}곳 교차 검증됨' : ''}'
                        : '${subjectLabel(item.subjectCode)} · ${item.wrongCount}회 오답${item.dontKnowCount > 0 ? ' · 모르겠음 ${item.dontKnowCount}회' : ''}${item.references.isNotEmpty ? ' · 출처 ${item.references.length}곳 교차 검증됨' : ''}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () {
                widget.controller.launchReviewFromWrongNote(item);
                widget.onJumpToCommander();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.textPrimary,
                backgroundColor: AppTheme.surfaceElevated,
                side: const BorderSide(color: AppTheme.surfaceBorder),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
              ),
              child: const Text('이 문항만 다시 풀기', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        if (isPhysics) ...[
          const SizedBox(height: 14),
          QuantumCircuitCard(prompt: item.prompt),
        ] else if (isCsWithCode) ...[
          const SizedBox(height: 14),
          CsCodeViewer(code: codeParts.code!),
        ],
        const SizedBox(height: 14),
        // Side-by-side comparison boxes
        LayoutBuilder(
          builder: (context, c) {
            final isDontKnowOnly = item.wrongCount == 0 && item.dontKnowCount > 0;
            final wrongBox = ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                decoration: BoxDecoration(
                  color: isDontKnowOnly ? const Color(0xFFEEF2FF) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isDontKnowOnly ? const Color(0xFFC7D2FE) : const Color(0xFFFECACA)),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 4, color: isDontKnowOnly ? const Color(0xFF4338CA) : AppTheme.danger),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(13),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isDontKnowOnly
                                    ? '모르겠음 복습 포인트 (${item.dontKnowCount}회 모르겠음)'
                                    : '오답 주의 포인트 (${item.wrongCount}회 누적 오답)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: isDontKnowOnly ? const Color(0xFF4338CA) : AppTheme.danger,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                isDontKnowOnly
                                    ? '오답 통계에는 포함되지 않고 모르겠음으로 별도 등록된 문항입니다. 아래 해설을 보고 복수전에 도전하세요.'
                                    : (item.wrongCount >= 3
                                        ? '반복 혼동 구간입니다. 아래 핵심 해설과 근거 출처를 확인하고 즉시 재도전하세요.'
                                        : '지난 복습($lastDate)에서 정답과 혼동했습니다. 원리를 한 줄로 떠올려 보세요.'),
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary, height: 1.4),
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
            final rightBox = ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 4, color: AppTheme.success),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(13),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '검증된 정답',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.success),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                item.correctAnswer.isEmpty ? '상세 해설 참고' : item.correctAnswer,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, height: 1.4),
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

            if (c.maxWidth < 520) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [wrongBox, const SizedBox(height: 10), rightBox],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: wrongBox),
                const SizedBox(width: 12),
                Expanded(child: rightBox),
              ],
            );
          },
        ),
        if (item.explanation.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF1E293B)),
                children: [
                  const TextSpan(
                    text: '핵심 해설: ',
                    style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primary),
                  ),
                  TextSpan(text: item.explanation),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        // Horizontal 4-node SM-2 timeline
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '과거 풀이 이력 타임라인 (SM-2)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),
              Stack(
                children: [
                  const Positioned(
                    top: 7,
                    left: 36,
                    right: 36,
                    child: Divider(height: 2, thickness: 2, color: AppTheme.surfaceBorder),
                  ),
                  Row(
                    children: [
                      const Expanded(child: _TimelineNode(color: AppTheme.danger, date: '최초 오답', desc: '개념 혼동 감지')),
                      Expanded(child: _TimelineNode(color: AppTheme.danger, date: '${item.wrongCount}회 누적', desc: '복습 우선순위 ↑')),
                      Expanded(child: _TimelineNode(color: AppTheme.warning, date: lastDate, desc: '최근 시도일')),
                      Expanded(child: _TimelineNode(color: AppTheme.primary, date: nextDate, desc: '다음 복습 예정')),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        if (item.references.isNotEmpty || (item.consensusNote?.trim().isNotEmpty ?? false)) ...[
          const SizedBox(height: 12),
          ReferencesCard(
            references: item.references,
            consensusNote: item.consensusNote,
            title: '검증된 복수 출처 & 일치 근거',
          ),
        ],
      ],
    );
  }
}

class _Sm2Tile extends StatelessWidget {
  final String value;
  final String label;
  final Color bg;
  final Color border;
  final Color valueColor;

  const _Sm2Tile({
    required this.value,
    required this.label,
    required this.bg,
    required this.border,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: valueColor, height: 1.15),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  final Color color;
  final String date;
  final String desc;

  const _TimelineNode({
    required this.color,
    required this.date,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [BoxShadow(color: color, spreadRadius: 1)],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          date,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          desc,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
