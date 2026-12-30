import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/error_snack_bar.dart';
import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../transactions/domain/financial_transaction.dart';
import 'category_avatar.dart';
import 'category_editor_dialog.dart';
import '../domain/category.dart';
import '../domain/profile.dart';

class CategoryManagerPage extends ConsumerStatefulWidget {
  const CategoryManagerPage({required this.profile, this.scrollTo, super.key});

  final LocalProfile profile;

  /// The group to scroll to when the page opens.
  final TransactionType? scrollTo;

  @override
  ConsumerState<CategoryManagerPage> createState() =>
      _CategoryManagerPageState();
}

class _CategoryManagerPageState extends ConsumerState<CategoryManagerPage> {
  bool _showArchived = false;
  final _scrollTarget = GlobalKey();
  bool _scrolled = false;
  String get profileId => widget.profile.id;

  /// Names of the category's completed or unfinished schedules, or null after
  /// reporting that they could not be read.
  Future<List<String>?> _scheduleNames(
    TransactionCategory category, {
    required bool completed,
  }) async {
    try {
      final schedules = await ref
          .read(scheduleRepositoryProvider)
          .watchSchedules(profileId)
          .first;
      return [
        for (final schedule in schedules)
          if (schedule.categoryId == category.id &&
              (schedule.nextDate == null) == completed)
            schedule.name,
      ];
    } on Object catch (error) {
      if (mounted) {
        showErrorSnackBar(
          ScaffoldMessenger.of(context),
          'check schedules',
          error,
        );
      }
      return null;
    }
  }

  Future<void> _archive(TransactionCategory category) async {
    final archived = !category.isArchived;
    if (archived) {
      final affected = await _scheduleNames(category, completed: false);
      if (affected == null || !mounted) return;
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
        showErrorSnackBar(
          ScaffoldMessenger.of(context),
          '${archived ? 'archive' : 'restore'} category',
          error,
        );
      }
    }
  }

  Future<void> _edit(TransactionCategory? category) async {
    await showAdaptiveForm<void>(
      context: context,
      builder: (_) =>
          CategoryEditorDialog(profile: widget.profile, category: category),
    );
    ref.invalidate(categoriesProvider(profileId));
  }

  Future<void> _delete(TransactionCategory category) async {
    final completed = await _scheduleNames(category, completed: true);
    if (completed == null || !mounted) return;
    final confirmed = await confirmDelete(
      context,
      title: 'Delete category permanently?',
      message:
          'Permanently delete "${category.name}"? This cannot be undone. '
          '${completed.isEmpty ? '' : 'Its completed schedules will also be deleted: ${completed.join(', ')}. '}'
          'Previously deleted records linked to this category will also be permanently removed.',
      confirmLabel: 'Delete permanently',
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(categoryRepositoryProvider)
          .delete(profileId: profileId, categoryId: category.id);
      ref.invalidate(categoriesProvider(profileId));
    } on Object catch (error) {
      if (mounted) {
        showErrorSnackBar(
          ScaffoldMessenger.of(context),
          'delete category',
          error,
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
    return Scaffold(
      appBar: AppBar(title: const Text('Manage categories')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: switch (categories) {
                    AsyncData(:final value) when value.isEmpty => const Center(
                      child: Text('No categories yet.'),
                    ),
                    AsyncData() => _list(sorted),
                    AsyncError(:final error) => Center(
                      child: Text(
                        'Could not load categories: ${errorMessage(error)}',
                      ),
                    ),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    onPressed: () => _edit(null),
                    icon: const Icon(Icons.add),
                    label: const Text('Add category'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Once, after the categories have first been laid out.
  void _scrollToTarget() {
    if (_scrolled || widget.scrollTo == null) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _scrollTarget.currentContext;
      if (target != null) Scrollable.ensureVisible(target);
    });
  }

  Widget _list(List<TransactionCategory> sorted) {
    final theme = Theme.of(context);
    _scrollToTarget();
    // Not lazy, so that a group out of view can be scrolled to.
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: const Text('Show archived'),
              value: _showArchived,
              onChanged: (value) => setState(() => _showArchived = value),
            ),
          ),
          for (final archived in [false, if (_showArchived) true]) ...[
            if (archived && sorted.any((category) => category.isArchived))
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text('Archived', style: theme.textTheme.titleMedium),
              ),
            for (final type in TransactionType.values)
              ..._group(archived, type, [
                for (final category in sorted)
                  if (category.type == type && category.isArchived == archived)
                    category,
              ]),
          ],
        ],
      ),
    );
  }

  List<Widget> _group(
    bool archived,
    TransactionType type,
    List<TransactionCategory> categories,
  ) => [
    if (categories.isNotEmpty) ...[
      Padding(
        key: !archived && type == widget.scrollTo ? _scrollTarget : null,
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(
          type.label,
          key: ValueKey(
            'category-group-${archived ? 'archived' : 'active'}-${type.name}',
          ),
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
      for (final (index, category) in categories.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        _card(category),
      ],
    ],
  ];

  Widget _card(TransactionCategory category) {
    final theme = Theme.of(context);
    // Muted text and icons are too faint on the tint of an active category.
    final onTint = category.isArchived
        ? null
        : theme.textTheme.bodyLarge?.color;
    final buttonStyle = IconButton.styleFrom(foregroundColor: onTint);
    return Card(
      margin: EdgeInsets.zero,
      color: category.isArchived
          ? null
          : CategoryAvatar.rowTint(theme.colorScheme, category.colorArgb),
      child: ListTile(
        key: ValueKey('managed-category-${category.id}'),
        // The icon button's own padding completes the 16px inset.
        contentPadding: const EdgeInsets.only(left: 16, right: 4),
        subtitleTextStyle: theme.textTheme.bodyMedium?.copyWith(color: onTint),
        leading: CategoryAvatar(
          iconKey: category.iconKey,
          colorArgb: category.colorArgb,
        ),
        title: Text(category.name),
        subtitle: category.type == TransactionType.expense
            ? Text(category.defaultBudgetBucket == 'needs' ? 'Needs' : 'Wants')
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit ${category.name}',
              style: buttonStyle,
              onPressed: category.isArchived || category.isSystem
                  ? null
                  : () => _edit(category),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip:
                  '${category.isArchived ? 'Restore' : 'Archive'} ${category.name}',
              style: buttonStyle,
              onPressed: category.isSystem ? null : () => _archive(category),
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
                    .canDelete(profileId: profileId, categoryId: category.id),
                builder: (context, snapshot) => snapshot.hasError
                    ? Tooltip(
                        message:
                            'Could not check category references: ${errorMessage(snapshot.error!)}',
                        child: const Icon(Icons.error_outline),
                      )
                    : IconButton(
                        tooltip: snapshot.data == true
                            ? 'Delete ${category.name} permanently'
                            : 'Transactions or unfinished schedules prevent permanent deletion',
                        onPressed: snapshot.data == true
                            ? () => _delete(category)
                            : null,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
