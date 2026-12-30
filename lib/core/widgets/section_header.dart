import 'package:material_ui/material_ui.dart';

/// Title of a section, above its cards, with an optional action beside it.
///
/// The title brings 12px of its own above and below, leaving room for the
/// action's 48px touch target. Add 12px above it for the 24px between sections
/// and none below it.
class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        ?action,
      ],
    ),
  );
}
