import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';

class SubjectChips extends StatelessWidget {
  final String selectedCode;
  final ValueChanged<String> onSelected;

  const SubjectChips({
    super.key,
    required this.selectedCode,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kSubjectFilters.map((meta) {
          final isSelected = selectedCode == meta.code;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(meta.label),
              selected: isSelected,
              onSelected: (_) => onSelected(meta.code),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }
}
