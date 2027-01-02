import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../../../app/providers.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/presentation/transaction_type_label.dart';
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
          (l10n, reason) => l10n.checkSchedulesFailed(reason),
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
          title: Text(context.l10n.archiveTitle(category.name)),
          content: SingleChildScrollView(
            child: Text(
              [
                context.l10n.archiveMessage,
                if (affected.isNotEmpty)
                  context.l10n.archiveSchedules(affected.join(', ')),
              ].join('\n\n'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.archive),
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
          (l10n, reason) => archived
              ? l10n.archiveCategoryFailed(reason)
              : l10n.restoreCategoryFailed(reason),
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
      title: context.l10n.deleteCategoryTitle,
      message: [
        context.l10n.deleteCategoryMessage(category.name),
        if (completed.isNotEmpty)
          context.l10n.deleteCategorySchedules(completed.join(', ')),
        context.l10n.deleteCategoryRecords,
      ].join(' '),
      confirmLabel: context.l10n.deletePermanently,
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
          (l10n, reason) => l10n.deleteCategoryFailed(reason),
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
      appBar: AppBar(title: Text(context.l10n.manageCategories)),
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
                    AsyncData(:final value) when value.isEmpty => Center(
                      child: Text(context.l10n.noCategories),
                    ),
                    AsyncData() => _list(sorted),
                    AsyncError(:final error) => Center(
                      child: Text(
                        context.l10n.loadCategoriesFailed(
                          errorMessage(context.l10n, error),
                        ),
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
                    label: Text(context.l10n.addCategory),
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
              title: Text(context.l10n.showArchived),
              value: _showArchived,
              onChanged: (value) => setState(() => _showArchived = value),
            ),
          ),
          for (final archived in [false, if (_showArchived) true]) ...[
            if (archived && sorted.any((category) => category.isArchived))
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(
                  context.l10n.archived,
                  style: theme.textTheme.titleMedium,
                ),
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
          type.label(context.l10n),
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
            ? Text(
                category.defaultBudgetBucket == 'needs'
                    ? context.l10n.needs
                    : context.l10n.wants,
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: context.l10n.editNamed(category.name),
              style: buttonStyle,
              onPressed: category.isArchived || category.isSystem
                  ? null
                  : () => _edit(category),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: category.isArchived
                  ? context.l10n.restoreNamed(category.name)
                  : context.l10n.archiveNamed(category.name),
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
                        message: context.l10n.checkReferencesFailed(
                          errorMessage(context.l10n, snapshot.error!),
                        ),
                        child: const Icon(Icons.error_outline),
                      )
                    : IconButton(
                        tooltip: snapshot.data == true
                            ? context.l10n.deleteNamedPermanently(category.name)
                            : context.l10n.cannotDeleteCategory,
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
