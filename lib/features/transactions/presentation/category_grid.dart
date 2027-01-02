import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/selection_badge.dart';
import '../../../core/widgets/text_width.dart';
import '../../profiles/domain/category.dart';
import '../../profiles/presentation/category_avatar.dart';

/// Categories in a window that scrolls on its own, so that the fields below it
/// stay in view. Each takes one tap to choose.
class CategoryGrid extends StatefulWidget {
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

  @override
  State<CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends State<CategoryGrid> {
  static const _gap = 8.0;
  static const _padding = 12.0;

  /// Three rows of one-line names.
  static const _maxHeight = 3 * 48 + 2 * _gap + 2 * _padding;

  final _scroll = ScrollController();
  final _tiles = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selected = _tiles[widget.selectedId]?.currentContext;
      if (!mounted || selected == null) return;
      // Only this window scrolls, not the form around it.
      _scroll.position.ensureVisible(
        selected.findRenderObject()!,
        alignment: 0.5,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final side =
        theme.inputDecorationTheme.enabledBorder?.borderSide ??
        BorderSide(color: theme.colorScheme.outlineVariant);
    final radius = BorderRadius.circular(20);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.fromBorderSide(side),
        borderRadius: radius,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: _maxHeight),
          child: Scrollbar(
            controller: _scroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(_padding),
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    _rows(context, constraints.maxWidth),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// As many tiles in a row as fit with their whole names. The tiles of every
  /// row but the last share its spare width, so that both edges line up.
  Widget _rows(BuildContext context, double width) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final rows = <List<(TransactionCategory, double)>>[];
    var used = 0.0;
    for (final category in widget.categories) {
      final natural = math.min(
        width,
        _CategoryTile.fixedWidth +
            textWidth(context, category.name, style).ceilToDouble(),
      );
      if (rows.isEmpty || used + _gap + natural > width) {
        rows.add([]);
        used = natural;
      } else {
        used += _gap + natural;
      }
      rows.last.add((category, natural));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _gap,
      children: [
        for (final (index, row) in rows.indexed)
          _row(
            row,
            index == rows.length - 1
                ? 0
                : (width -
                          row.fold(0.0, (sum, tile) => sum + tile.$2) -
                          _gap * (row.length - 1)) /
                      row.length,
          ),
      ],
    );
  }

  // The tiles of a row are as high as its highest.
  Widget _row(List<(TransactionCategory, double)> row, double extra) =>
      IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            for (final (category, natural) in row)
              SizedBox(
                key: _tiles.putIfAbsent(category.id, GlobalKey.new),
                width: natural + extra,
                child: _CategoryTile(
                  key: ValueKey('category-${category.id}'),
                  category: category,
                  selected: category.id == widget.selectedId,
                  onTap: widget.onSelected == null
                      ? null
                      : () => widget.onSelected!(category.id),
                ),
              ),
          ],
        ),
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

  /// Before the icon, which has its own margin, and after the name.
  static const _startPadding = 6.0;
  static const _endPadding = 12.0;

  /// Everything beside the name.
  static const fixedWidth =
      _startPadding + 2 * _iconRadius + _iconGap + _endPadding;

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
                    padding: const EdgeInsets.fromLTRB(
                      _CategoryTile._startPadding,
                      6,
                      _CategoryTile._endPadding,
                      6,
                    ),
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
