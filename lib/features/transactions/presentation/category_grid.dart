import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/selection_badge.dart';
import '../../profiles/domain/category.dart';
import '../../profiles/presentation/category_avatar.dart';

/// Shows every category at once, so that choosing one takes a single tap.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final List<TransactionCategory> categories;
  final String selectedId;

  /// Null disables the grid.
  final ValueChanged<String>? onSelected;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: _gap,
    runSpacing: _gap,
    children: [
      for (final category in categories)
        _CategoryTile(
          key: ValueKey('category-${category.id}'),
          category: category,
          selected: category.id == selectedId,
          onTap: onSelected == null ? null : () => onSelected!(category.id),
        ),
    ],
  );
}

class _CategoryTile extends StatefulWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
    super.key,
  });

  static const _iconRadius = 16.0;
  static const _iconGap = 6.0;

  final TransactionCategory category;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _select() {
    // Closes the keyboard, like the dropdowns do.
    _focus.requestFocus();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(16);
    return Semantics(
      container: true,
      button: true,
      enabled: widget.onTap != null,
      selected: widget.selected,
      inMutuallyExclusiveGroup: true,
      child: Tooltip(
        message: widget.category.name,
        excludeFromSemantics: true,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.passthrough,
          children: [
            Material(
              color: CategoryAvatar.rowTint(colors, widget.category.colorArgb),
              // Painted over the padding, so that selecting moves nothing.
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: widget.selected
                    ? BorderSide(color: colors.primary, width: 2)
                    : BorderSide.none,
              ),
              child: InkWell(
                focusNode: _focus,
                onTap: widget.onTap == null ? null : _select,
                borderRadius: radius,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    // More after the name than before the icon, which has
                    // its own margin.
                    padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: _CategoryTile._iconGap,
                      children: [
                        CategoryAvatar(
                          iconKey: widget.category.iconKey,
                          colorArgb: widget.category.colorArgb,
                          radius: _CategoryTile._iconRadius,
                        ),
                        Flexible(
                          child: Text(
                            widget.category.name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: widget.onTap == null
                                  ? theme.disabledColor
                                  : theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.selected)
              const Positioned(top: -5, right: -5, child: SelectionBadge()),
          ],
        ),
      ),
    );
  }
}
