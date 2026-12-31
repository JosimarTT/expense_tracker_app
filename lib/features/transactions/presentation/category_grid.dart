import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/selection_badge.dart';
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

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    // Under this a tile holds too little of a name. The room for it grows like
    // the name's font: Android scales large sizes much less than small ones.
    final fontSize = style!.fontSize!;
    final minTileWidth =
        _CategoryTile.fixedWidth +
        50 * MediaQuery.textScalerOf(context).scale(fontSize) / fontSize;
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
        final columns = (width - _gap * 2) / 3 < minTileWidth ? 2 : 3;
        final tileWidth = (width - _gap * (columns - 1)) / columns;
        Widget tile(TransactionCategory category) => _CategoryTile(
          key: ValueKey('category-${category.id}'),
          category: category,
          selected: category.id == selectedId,
          // An ellipsis replaces the end of a word that cannot fit.
          maxLines:
              wordWidths[category.id]! + _CategoryTile.fixedWidth > tileWidth
              ? 1
              : 2,
          onTap: onSelected == null ? null : () => onSelected!(category.id),
        );
        return Column(
          spacing: _gap,
          children: [
            for (var row = 0; row < categories.length; row += columns)
              // The tiles of a row are as high as its highest.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    for (var index = row; index < row + columns; index++)
                      Expanded(
                        child: index < categories.length
                            ? tile(categories[index])
                            : const SizedBox.shrink(),
                      ),
                  ],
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

  static const _sidePadding = 4.0;
  static const _iconRadius = 16.0;
  static const _iconGap = 6.0;

  /// Everything beside the name.
  static const fixedWidth = 2 * _sidePadding + 2 * _iconRadius + _iconGap;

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
                    padding: const EdgeInsets.symmetric(
                      horizontal: _CategoryTile._sidePadding,
                      vertical: 6,
                    ),
                    child: Row(
                      spacing: _CategoryTile._iconGap,
                      children: [
                        CategoryAvatar(
                          iconKey: widget.category.iconKey,
                          colorArgb: widget.category.colorArgb,
                          radius: _CategoryTile._iconRadius,
                        ),
                        Expanded(
                          child: Text(
                            widget.category.name,
                            maxLines: widget.maxLines,
                            overflow: TextOverflow.ellipsis,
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
