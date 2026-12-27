import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/references_card.dart';
import '../widgets/subject_chips.dart';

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

  @override
  Widget build(BuildContext context) {
    final items = widget.controller.wrongNotes.where((item) {
      if (_filter.isEmpty) return true;
      return item.subjectCode == _filter;
    }).toList();
    final criticalCount = items.where((e) => e.wrongCount >= 3).length;
    WrongNoteItem? selectedItem;
    if (items.isNotEmpty) {
      selectedItem = items.firstWhere(
        (e) => e.questionId == _selectedQuestionId,
        orElse: () => items.first,
      );
    }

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
                      const Text('오답 복습장 (SM-2)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      IconButton(
                        onPressed: () => widget.controller.loadWrongNotes(subjectCode: _filter.isEmpty ? null : _filter),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // SM-2 summary strip
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _SummaryBadge('복습 대기', '${items.length}문항', AppTheme.primary),
                      _SummaryBadge('집중 관리 (3회+ 오답)', '$criticalCount문항', AppTheme.danger),
                      if (selectedItem != null)
                        ElevatedButton.icon(
                          onPressed: () {
                            widget.controller.launchReviewFromWrongNote(selectedItem!);
                            widget.onJumpToCommander();
                          },
                          style: ElevatedButton.styleFrom(minimumSize: const Size(180, 48)),
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: const Text('오답 복수전 바로 시작'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SubjectChips(
                    selectedCode: _filter,
                    onSelected: (code) {
                      setState(() {
                        _filter = code;
                        _selectedQuestionId = null;
                      });
                      widget.controller.loadWrongNotes(subjectCode: code.isEmpty ? null : code);
                    },
                  ),
                  const SizedBox(height: 16),
                  if (widget.controller.loadingWrongNotes)
                    const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                  else if (items.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          '오답 노트가 비어 있습니다. 완벽하거나 아직 문제를 안 풀었군요!',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  else if (isWide && selectedItem != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            children: items.map((item) {
                              final selected = item.questionId == selectedItem!.questionId;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => setState(() => _selectedQuestionId = item.questionId),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: selected ? AppTheme.primary.withValues(alpha: 0.08) : AppTheme.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected ? AppTheme.primary : AppTheme.surfaceBorder,
                                        width: selected ? 1.6 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              subjectLabel(item.subjectCode),
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '오답 ${item.wrongCount}회',
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.danger),
                                            ),
                                            const Spacer(),
                                            if (item.nextReviewAt != null && item.nextReviewAt!.isNotEmpty)
                                              Text(
                                                item.nextReviewAt!.split('T').first,
                                                style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          item.prompt,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 6,
                          child: _buildDetailInspector(selectedItem),
                        ),
                      ],
                    )
                  else
                    ...items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildDetailInspector(item),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailInspector(WrongNoteItem item) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(label: Text(subjectLabel(item.subjectCode)), visualDensity: VisualDensity.compact),
                Chip(
                  label: Text(
                    '오답 ${item.wrongCount}회',
                    style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w700),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                if (item.nextReviewAt != null && item.nextReviewAt!.isNotEmpty)
                  Text(
                    '다음 복습: ${item.nextReviewAt!.split('T').first}',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(item.prompt, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.45)),
            if (item.correctAnswer.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.success.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '정답: ${item.correctAnswer}',
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppTheme.success),
                ),
              ),
            ],
            if (item.explanation.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(item.explanation, style: const TextStyle(fontSize: 13.5, color: AppTheme.textSecondary, height: 1.5)),
            ],
            if (item.references.isNotEmpty || (item.consensusNote?.trim().isNotEmpty ?? false)) ...[
              const SizedBox(height: 14),
              ReferencesCard(
                references: item.references,
                consensusNote: item.consensusNote,
                title: '검증된 독립 출처 원문',
              ),
            ],
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () {
                  widget.controller.launchReviewFromWrongNote(item);
                  widget.onJumpToCommander();
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size(160, 48)),
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: const Text('지금 바로 재도전'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryBadge(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
          const SizedBox(width: 8),
          Text(value, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
