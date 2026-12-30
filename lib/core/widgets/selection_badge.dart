import 'package:material_ui/material_ui.dart';

/// The 20px primary circle with a check that marks a selected or valid item.
class SelectionBadge extends StatelessWidget {
  const SelectionBadge({this.semanticLabel, super.key});

  /// Null when the item itself already announces its state.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: 10,
      backgroundColor: colors.primary,
      child: Icon(
        Icons.check,
        size: 12,
        color: colors.onPrimary,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
