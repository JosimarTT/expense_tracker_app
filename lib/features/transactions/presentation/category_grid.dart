import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/selected_row_fill.dart';
import '../../../core/widgets/text_width.dart';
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

  static const _gap = 4.0;
  static const _minTileWidth = 80.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final wordWidths = {
      for (final category in categories)
        category.id: category.name
            .split(' ')
            .map((word) => textWidth(context, word, style).ceilToDouble())
            .reduce(math.max),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Fewer columns rather than names broken inside a word.
        final wanted = wordWidths.values.fold(
          _minTileWidth,
          (widest, word) => math.max(widest, word + _CategoryTile.sidePadding),
        );
        final columns = math.max(2, (width + _gap) ~/ (wanted + _gap));
        final tileWidth = (width - _gap * (columns - 1)) / columns;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final category in categories)
              SizedBox(
                width: tileWidth,
                child: _CategoryTile(
                  key: ValueKey('category-${category.id}'),
                  category: category,
                  selected: category.id == selectedId,
                  // An ellipsis replaces the end of a word that cannot fit.
                  maxLines:
                      wordWidths[category.id]! + _CategoryTile.sidePadding >
                          tileWidth
                      ? 1
                      : 2,
                  onTap: onSelected == null
                      ? null
                      : () => onSelected!(category.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatefulWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.maxLines,
    required this.onTap,
    super.key,
  });

  /// Left and right together.
  static const sidePadding = 8.0;

  final TransactionCategory category;
  final bool selected;
  final int maxLines;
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
        child: Material(
          color: widget.selected
              ? selectedRowFill(colors, colors.surface)
              : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            focusNode: _focus,
            onTap: widget.onTap == null ? null : _select,
            borderRadius: radius,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _CategoryTile.sidePadding / 2,
                    vertical: 8,
                  ),
                  child: Column(
                    spacing: 4,
                    children: [
                      CategoryAvatar(
                        iconKey: widget.category.iconKey,
                        colorArgb: widget.category.colorArgb,
                      ),
                      Text(
                        widget.category.name,
                        maxLines: widget.maxLines,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: widget.onTap == null
                              ? theme.disabledColor
                              : widget.selected
                              ? colors.onPrimaryContainer
                              : theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.selected)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: colors.primary,
                      child: Icon(
                        Icons.check,
                        size: 12,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
