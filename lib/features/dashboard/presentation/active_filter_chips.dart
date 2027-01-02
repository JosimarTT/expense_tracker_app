import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../profiles/presentation/category_avatar.dart';
import '../../transactions/presentation/transaction_scope_provider.dart';
import '../../transactions/presentation/transaction_type_icon.dart';
import '../../transactions/presentation/transaction_type_label.dart';

/// One removable chip per active type, category and search, then "Clear".
/// Takes no space without any chip to show.
class ActiveFilterChips extends ConsumerWidget {
  const ActiveFilterChips({
    required this.profileId,
    required this.onSearchRemoved,
    this.showType = true,
    super.key,
  });

  final String profileId;

  /// Closes the search field, which also clears the search text.
  final VoidCallback onSearchRemoved;

  /// Off where type pills already show and change the type.
  final bool showType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(
      transactionScopeProvider(profileId).select((scope) => scope.filter),
    );
    final type = showType ? filter.type : null;
    if (type == null && filter.categoryIds.isEmpty && filter.query.isEmpty) {
      return const SizedBox.shrink();
    }
    final notifier = ref.read(transactionScopeProvider(profileId).notifier);
    final categories = [
      ...?ref
          .watch(categoriesProvider(profileId))
          .value
          ?.where((category) => filter.categoryIds.contains(category.id)),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    Widget chip(String label, Widget avatar, VoidCallback onRemoved) =>
        InputChip(
          shape: const StadiumBorder(),
          avatar: avatar,
          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          deleteIcon: const Icon(Icons.close, size: 18),
          deleteButtonTooltipMessage: context.l10n.removeFilter(label),
          onDeleted: onRemoved,
        );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (type != null)
            chip(
              type.label(context.l10n),
              TransactionTypeIcon(type: type),
              () => notifier.setType(null),
            ),
          for (final category in categories)
            chip(
              category.name,
              CategoryIcon(iconKey: category.iconKey, size: 20),
              () => notifier.setCategories(
                filter.categoryIds.difference({category.id}),
              ),
            ),
          if (filter.query.isNotEmpty)
            chip(
              '“${filter.query}”',
              const Icon(Icons.search),
              onSearchRemoved,
            ),
          TextButton(
            onPressed: () {
              notifier.clearFilters();
              onSearchRemoved();
            },
            child: Text(
              context.l10n.clear,
              semanticsLabel: context.l10n.clearFilters,
            ),
          ),
        ],
      ),
    );
  }
}
