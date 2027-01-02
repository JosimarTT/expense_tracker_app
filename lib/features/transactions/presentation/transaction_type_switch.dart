import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/selected_row_fill.dart';
import '../../../core/widgets/text_width.dart';
import '../domain/financial_transaction.dart';
import 'transaction_type_icon.dart';

/// Shows every offered type, so that changing it takes a single tap.
class TransactionTypeSwitch extends StatelessWidget {
  const TransactionTypeSwitch({
    required this.types,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<TransactionType> types;
  final TransactionType selected;

  /// Null disables the switch.
  final ValueChanged<TransactionType>? onChanged;

  static const _sidePadding = 4.0;

  static const _iconGap = 8.0;

  /// The type icon and the gap to its label.
  static const _iconWidth = 24.0 + _iconGap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyle = theme.textTheme.bodyLarge;
    final widest = types
        .map((type) => textWidth(context, type.label, textStyle))
        .reduce(math.max);
    // A tight width fills the form. `expandedInsets` would also make stacked
    // segments ask for an endless height.
    return SizedBox(
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) => SegmentedButton<TransactionType>(
          // Stacked rather than labels broken inside a word.
          direction:
              (widest + _iconWidth + 2 * _sidePadding) * types.length >
                  constraints.maxWidth
              ? Axis.vertical
              : Axis.horizontal,
          segments: [
            for (final type in types)
              ButtonSegment(value: type, label: _label(type)),
          ],
          selected: {selected},
          // `selectedIcon` would replace the side padding with a wider one.
          showSelectedIcon: false,
          onSelectionChanged: onChanged == null
              ? null
              : (selection) {
                  // Closes the keyboard, like the category tiles.
                  FocusManager.instance.primaryFocus?.unfocus();
                  onChanged!(selection.single);
                },
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
            textStyle: textStyle,
            foregroundColor: textStyle?.color,
            selectedForegroundColor: textStyle?.color,
            selectedBackgroundColor: selectedRowFill(colors, colors.surface),
            side: theme.inputDecorationTheme.enabledBorder?.borderSide,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(TransactionType type) => type != selected
      ? Text(type.label)
      : Row(
          mainAxisSize: MainAxisSize.min,
          spacing: _iconGap,
          children: [
            TransactionTypeIcon(type: type),
            Flexible(child: Text(type.label)),
          ],
        );
}
