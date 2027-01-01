import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../theme/app_theme.dart';

class SubjectChips extends StatelessWidget {
  final String selectedCode;
  final ValueChanged<String> onSelected;
  final bool compact;

  const SubjectChips({
    super.key,
    required this.selectedCode,
    required this.onSelected,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kSubjectFilters.map((meta) {
          final isSelected = selectedCode == meta.code;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _FilterPill(
              label: meta.label,
              isSelected: isSelected,
              compact: compact,
              onTap: () => onSelected(meta.code),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// 3-Tier Category Hierarchy Filter Bar:
/// Row 1: [전체] | [언어] | [전공]
/// Row 2 (언어): [언어 전체] [영어] [일본어] + language part chips
/// Row 2 (전공): [전공 전체] [컴퓨터공학] [물리학] [양자컴퓨터]
class CategoryFilterBar extends StatelessWidget {
  final String selectedCategory;
  final String selectedSubject;
  final String selectedLanguagePart;
  final void Function({
    required String category,
    required String subject,
    required String languagePart,
  }) onChanged;
  final bool compact;

  const CategoryFilterBar({
    super.key,
    required this.selectedCategory,
    required this.selectedSubject,
    required this.selectedLanguagePart,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: kMacroCategories.map((meta) {
            final isSelected = selectedCategory == meta.code;
            return _FilterPill(
              key: Key('macro_cat_${meta.code}'),
              label: meta.label,
              isSelected: isSelected,
              compact: compact,
              emphasized: true,
              onTap: () {
                if (meta.code == 'all') {
                  onChanged(category: 'all', subject: '', languagePart: '');
                } else if (meta.code == 'language') {
                  final nextSubj = (selectedSubject == 'Japanese' || selectedSubject == 'English')
                      ? selectedSubject
                      : '';
                  onChanged(category: 'language', subject: nextSubj, languagePart: selectedLanguagePart);
                } else {
                  final nextSubj = (selectedSubject == 'CS' ||
                          selectedSubject == 'Physics' ||
                          selectedSubject == 'Quantum')
                      ? selectedSubject
                      : '';
                  onChanged(category: 'major', subject: nextSubj, languagePart: '');
                }
              },
            );
          }).toList(),
        ),
        if (selectedCategory == 'language') ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _FilterPill(
                label: '언어 전체',
                isSelected: selectedSubject.isEmpty,
                compact: true,
                onTap: () => onChanged(
                  category: 'language',
                  subject: '',
                  languagePart: selectedLanguagePart,
                ),
              ),
              _FilterPill(
                label: '영어',
                isSelected: selectedSubject == 'English',
                compact: true,
                onTap: () => onChanged(
                  category: 'language',
                  subject: 'English',
                  languagePart: selectedLanguagePart,
                ),
              ),
              _FilterPill(
                label: '일본어',
                isSelected: selectedSubject == 'Japanese',
                compact: true,
                onTap: () => onChanged(
                  category: 'language',
                  subject: 'Japanese',
                  languagePart: selectedLanguagePart,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: kLanguageParts.map((meta) {
              final label = meta.code.isEmpty
                  ? meta.label
                  : languagePartLabel(meta.code, subjectCode: selectedSubject);
              return _FilterPill(
                key: Key('lang_part_${meta.code.isEmpty ? 'all' : meta.code}'),
                label: label,
                isSelected: selectedLanguagePart == meta.code,
                compact: true,
                isPartChip: true,
                onTap: () => onChanged(
                  category: 'language',
                  subject: selectedSubject,
                  languagePart: meta.code,
                ),
              );
            }).toList(),
          ),
        ] else if (selectedCategory == 'major') ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _FilterPill(
                label: '전공 전체',
                isSelected: selectedSubject.isEmpty,
                compact: true,
                onTap: () => onChanged(category: 'major', subject: '', languagePart: ''),
              ),
              _FilterPill(
                label: '컴퓨터공학',
                isSelected: selectedSubject == 'CS',
                compact: true,
                onTap: () => onChanged(category: 'major', subject: 'CS', languagePart: ''),
              ),
              _FilterPill(
                label: '물리학',
                isSelected: selectedSubject == 'Physics',
                compact: true,
                onTap: () => onChanged(category: 'major', subject: 'Physics', languagePart: ''),
              ),
              _FilterPill(
                label: '양자컴퓨터',
                isSelected: selectedSubject == 'Quantum',
                compact: true,
                onTap: () => onChanged(category: 'major', subject: 'Quantum', languagePart: ''),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool compact;
  final bool emphasized;
  final bool isPartChip;
  final VoidCallback onTap;

  const _FilterPill({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.compact = false,
    this.emphasized = false,
    this.isPartChip = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isSelected
        ? (isPartChip ? const Color(0xFFEEF2FF) : AppTheme.primarySoft)
        : AppTheme.surfaceElevated;
    final border = isSelected
        ? (isPartChip ? const Color(0xFF4F46E5) : AppTheme.primary)
        : AppTheme.surfaceBorder;
    final fg = isSelected
        ? (isPartChip ? const Color(0xFF4338CA) : AppTheme.primary)
        : AppTheme.textSecondary;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : (emphasized ? 14 : 12),
          vertical: compact ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border, width: isSelected ? 1.5 : 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: compact ? 12 : 13,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}
