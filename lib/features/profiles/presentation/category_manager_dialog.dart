import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../transactions/domain/entities/financial_transaction.dart';
import '../domain/profile.dart';
import 'category_avatar.dart';
import 'category_editor_dialog.dart';

class CategoryManagerDialog extends ConsumerStatefulWidget {
  const CategoryManagerDialog({required this.profileId, super.key});

  final String profileId;

  @override
  ConsumerState<CategoryManagerDialog> createState() =>
      _CategoryManagerDialogState();
}

class _CategoryManagerDialogState extends ConsumerState<CategoryManagerDialog> {
  bool _showArchived = false;
  String get profileId => widget.profileId;

  Future<void> _archive(TransactionCategory category) async {
    final archived = !category.isArchived;
    if (archived) {
      final List<String> affected;
      try {
        final schedules = await ref
            .read(scheduleRepositoryProvider)
            .watchSchedules(profileId)
            .first;
        affected = [
          for (final schedule in schedules)
            if (schedule.categoryId == category.id && schedule.nextDate != null)
              schedule.name,
        ];
      } on Object catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Could not check schedules: ${errorMessage(error)}',
              ),
            ),
          );
        }
        return;
      }
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Archive "${category.name}"?'),
          content: SingleChildScrollView(
            child: Text(
              'It will no longer appear when adding transactions. '
              'Existing transactions and budget totals will remain unchanged.'
              '${affected.isEmpty ? '' : '\n\nUsed by schedules: ${affected.join(', ')}. '
                        'Their entries cannot post until you restore this category or choose another one for them.'}',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Archive'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    try {
      await ref
          .read(categoryRepositoryProvider)
          .setArchived(
            profileId: profileId,
            categoryId: category.id,
            archived: archived,
          );
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not ${archived ? 'archive' : 'restore'} category: ${errorMessage(error)}',
            ),
          ),
        );
      }
    }
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    TransactionCategory? category,
  ) async {
    await showAdaptiveForm<void>(
      context: context,
      builder: (_) =>
          CategoryEditorDialog(profileId: profileId, category: category),
    );
    ref.invalidate(categoriesProvider(profileId));
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    TransactionCategory category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete category permanently?'),
        content: Text(
          'Permanently delete "${category.name}"? This cannot be undone. '
          'Categories with active transactions or schedules cannot be deleted. '
          'Previously deleted records linked to this category will also be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(categoryRepositoryProvider)
          .delete(profileId: profileId, categoryId: category.id);
      ref.invalidate(categoriesProvider(profileId));
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not delete category: ${errorMessage(error)}'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider(profileId));
    final sorted = [...?categories.asData?.value]
      ..sort((a, b) {
        final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return byName != 0 ? byName : a.id.compareTo(b.id);
      });
    return AlertDialog(
      title: const Text('Manage categories'),
      content: SizedBox(
        width: 480,
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: switch (categories) {
          AsyncData(:final value) when value.isEmpty => const Center(
            child: Text('No categories yet.'),
          ),
          AsyncData() => Column(
            children: [
              SwitchListTile(
                title: const Text('Show archived'),
                value: _showArchived,
                onChanged: (value) => setState(() => _showArchived = value),
              ),
              Expanded(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final archived in [
                      false,
                      if (_showArchived) true,
                    ]) ...[
                      if (archived &&
                          sorted.any((category) => category.isArchived))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            'Archived',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      for (final type in TransactionType.values) ...[
                        if (sorted.any(
                          (category) =>
                              category.type == type &&
                              category.isArchived == archived,
                        ))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Text(
                              type.label,
                              key: ValueKey(
                                'category-group-${archived ? 'archived' : 'active'}-${type.name}',
                              ),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        for (final category in sorted.where(
                          (category) =>
                              category.type == type &&
                              category.isArchived == archived,
                        ))
                          ListTile(
                            key: ValueKey('managed-category-${category.id}'),
                            leading: CategoryAvatar(
                              iconKey: category.iconKey,
                              colorArgb: category.colorArgb,
                            ),
                            title: Text(category.name),
                            subtitle: category.type == TransactionType.expense
                                ? Text(
                                    category.defaultBudgetBucket == 'needs'
                                        ? 'Needs'
                                        : 'Wants',
                                  )
                                : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit ${category.name}',
                                  onPressed:
                                      category.isArchived || category.isSystem
                                      ? null
                                      : () => _edit(context, ref, category),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  tooltip:
                                      '${category.isArchived ? 'Restore' : 'Archive'} ${category.name}',
                                  onPressed: category.isSystem
                                      ? null
                                      : () => _archive(category),
                                  icon: Icon(
                                    category.isArchived
                                        ? Icons.unarchive_outlined
                                        : Icons.archive_outlined,
                                  ),
                                ),
                                if (category.isArchived)
                                  FutureBuilder<bool>(
                                    future: ref
                                        .read(categoryRepositoryProvider)
                                        .canDelete(
                                          profileId: profileId,
                                          categoryId: category.id,
                                        ),
                                    builder: (context, snapshot) =>
                                        snapshot.hasError
                                        ? Tooltip(
                                            message:
                                                'Could not check category references: ${errorMessage(snapshot.error!)}',
                                            child: const Icon(
                                              Icons.error_outline,
                                            ),
                                          )
                                        : IconButton(
                                            tooltip: snapshot.data == true
                                                ? 'Delete ${category.name} permanently'
                                                : 'Active transactions or schedules prevent permanent deletion',
                                            onPressed: snapshot.data == true
                                                ? () => _delete(
                                                    context,
                                                    ref,
                                                    category,
                                                  )
                                                : null,
                                            icon: const Icon(
                                              Icons.delete_forever_outlined,
                                            ),
                                          ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
          AsyncError(:final error) => Center(
            child: Text('Could not load categories: ${errorMessage(error)}'),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton.icon(
          onPressed: () => _edit(context, ref, null),
          icon: const Icon(Icons.add),
          label: const Text('Add category'),
        ),
      ],
    );
  }
}
