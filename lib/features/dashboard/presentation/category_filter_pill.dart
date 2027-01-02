import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../profiles/presentation/category_avatar.dart';
import '../../profiles/domain/category.dart';

class CategoryFilterPill extends StatelessWidget {
  const CategoryFilterPill({
    super.key,
    required this.category,
    required this.selected,
    required this.onSelected,
  });

  final TransactionCategory category;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final color = Color(category.colorArgb);
    final foreground = color.computeLuminance() > 0.179
        ? Colors.black
        : Colors.white;
    return FilterChip(
      selected: selected,
      onSelected: onSelected,
      selectedColor: color,
      checkmarkColor: foreground,
      shape: const StadiumBorder(),
      avatar: selected
          ? null
          : CategoryIcon(iconKey: category.iconKey, size: 20),
      labelStyle: selected ? TextStyle(color: foreground) : null,
      label: Text(
        category.isArchived
            ? context.l10n.archivedName(category.name)
            : category.name,
      ),
    );
  }
}
