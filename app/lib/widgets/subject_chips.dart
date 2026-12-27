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
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onSelected(meta.code),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 10 : 13,
                  vertical: compact ? 6 : 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.primarySoft : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? AppTheme.primary : AppTheme.surfaceBorder,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  meta.label,
                  style: TextStyle(
                    fontSize: compact ? 12 : 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
