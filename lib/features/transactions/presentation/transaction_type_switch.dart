import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/selected_row_fill.dart';
import '../../../core/widgets/text_width.dart';
import '../domain/financial_transaction.dart';
import 'transaction_type_label.dart';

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

  static const _sidePadding = 8.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyle = theme.textTheme.bodyLarge;
    final widest = types
        .map((type) => textWidth(context, type.label(context.l10n), textStyle))
        .reduce(math.max);
    // A tight width fills the form. `expandedInsets` would also make stacked
    // segments ask for an endless height.
    return SizedBox(
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) => SegmentedButton<TransactionType>(
          // Stacked rather than labels broken inside a word.
          direction:
              (widest + 2 * _sidePadding) * types.length > constraints.maxWidth
              ? Axis.vertical
              : Axis.horizontal,
          segments: [
            for (final type in types)
              ButtonSegment(value: type, label: Text(type.label(context.l10n))),
          ],
          selected: {selected},
          // The fill alone marks the selection, so the labels keep their room.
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
}
