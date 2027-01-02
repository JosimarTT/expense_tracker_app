import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/text_width.dart';

/// The dashboard's tabs, in bottom bar order. The names match the artwork.
enum DashboardTab {
  home,
  transactions,
  stats,
  settings;

  String label(AppLocalizations l10n) => switch (this) {
    home => l10n.tabHome,
    transactions => l10n.tabTransactions,
    stats => l10n.tabStats,
    settings => l10n.tabSettings,
  };
}

class DashboardBottomBar extends StatelessWidget {
  const DashboardBottomBar({
    required this.selected,
    required this.onSelected,
    required this.onAdd,
    super.key,
  });
  final DashboardTab selected;
  final ValueChanged<DashboardTab> onSelected;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The Add button and its padding take 62; the tabs share the rest.
            final slot = (constraints.maxWidth - 62) / 4;
            final style = Theme.of(context).textTheme.labelSmall
                ?.copyWith(fontWeight: FontWeight.w700);
            final showLabels = DashboardTab.values.every(
              (tab) =>
                  textWidth(context, tab.label(context.l10n), style) <= slot,
            );
            Widget destination(DashboardTab tab) =>
                _destination(context, tab, showLabels);
            return Row(
              children: [
                destination(DashboardTab.home),
                destination(DashboardTab.transactions),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SizedBox(
                    width: 54,
                    height: 54,
                    child: IconButton.filled(
                      key: const Key('add-transaction'),
                      tooltip: context.l10n.addTransaction,
                      onPressed: onAdd,
                      icon: const Icon(Icons.add, size: 28),
                    ),
                  ),
                ),
                destination(DashboardTab.stats),
                destination(DashboardTab.settings),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _destination(BuildContext context, DashboardTab tab, bool showLabel) {
    final label = tab.label(context.l10n);
    final theme = Theme.of(context);
    final active = selected == tab;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/images/nav/${tab.name}${active ? '_selected' : ''}.svg',
            width: 28,
            height: 28,
            theme: SvgTheme(currentColor: theme.colorScheme.onSurface),
            colorMapper: _AccentMapper(theme.colorScheme.primary),
            excludeFromSemantics: true,
          ),
          if (showLabel) ...[
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: active ? FontWeight.w700 : null,
              ),
            ),
          ],
        ],
      ),
    );
    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        label: label,
        child: InkWell(
          key: ValueKey('dashboard-tab-${tab.index}'),
          borderRadius: BorderRadius.circular(20),
          onTap: () => onSelected(tab),
          child: showLabel
              ? content
              : Tooltip(
                  message: label,
                  excludeFromSemantics: true,
                  child: content,
                ),
        ),
      ),
    );
  }
}

/// Replaces the honey fill of the selected icons with the palette's accent.
@immutable
class _AccentMapper extends ColorMapper {
  const _AccentMapper(this.accent);

  final Color accent;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => color == AppPalette.honey.primary ? accent : color;

  // Part of the picture cache key.
  @override
  bool operator ==(Object other) =>
      other is _AccentMapper && other.accent == accent;

  @override
  int get hashCode => accent.hashCode;
}
