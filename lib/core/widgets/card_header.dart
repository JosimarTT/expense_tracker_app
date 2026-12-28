import 'package:material_ui/material_ui.dart';

/// Title row of a card with an action beside the title.
///
/// The title brings 12px of its own above and below, leaving room for the
/// action's 48px touch target. Use 4px of card padding above it and 4px of gap
/// below it, so the title keeps the usual 16px spacing.
class CardHeader extends StatelessWidget {
  const CardHeader({required this.title, this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      ?action,
    ],
  );
}
