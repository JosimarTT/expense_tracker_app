import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/errors/user_error.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/device_locale.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../../profiles/domain/profile.dart';
import '../../settings/presentation/settings_section.dart';
import '../../transactions/domain/transaction_csv.dart';
import '../../transactions/domain/transaction_filter.dart';
import '../../transactions/domain/transaction_import.dart';
import '../../transactions/presentation/import_dialog.dart';
import 'restore_dialog.dart';

/// Picks a backup file and restores it. With [everything] it replaces all data;
/// otherwise the user chooses profiles. True when data changed.
///
/// [context] and [ref] must outlive the replaced data.
Future<bool> restoreBackup(
  BuildContext context,
  WidgetRef ref, {
  required bool everything,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final contents = await ref
        .read(backupFilesProvider)
        .pick(unreadable: Problem.notABackup);
    if (contents == null || !context.mounted) return false;
    final repository = ref.read(backupRepositoryProvider);
    final info = await repository.inspect(contents);
    Set<String>? ids;
    if (!everything) {
      if (!context.mounted) return false;
      ids = await showAdaptiveForm<Set<String>>(
        context: context,
        builder: (_) => RestoreDialog(info),
      );
      if (ids == null || !context.mounted) return false;
      final replaced = [
        for (final profile in info.profiles)
          if (ids.contains(profile.id)) ?profile.deviceName,
      ];
      if (replaced.isNotEmpty) {
        final confirmed = await confirmDelete(
          context,
          title: context.l10n.replaceOnDeviceTitle,
          message: context.l10n.replaceOnDeviceMessage(
            replaced.map((name) => '"$name"').join(', '),
          ),
          confirmLabel: context.l10n.replace,
        );
        if (!confirmed) return false;
      }
    }
    await repository.restore(contents, profileIds: ids);
    final skipped = [
      if (everything)
        for (final profile in info.profiles)
          if (profile.isDamaged) '"${profile.name}"',
    ];
    // The restore may have changed the language.
    final l10n = messenger.context.l10n;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          skipped.isEmpty
              ? l10n.backupRestored
              : l10n.backupRestoredWithout(skipped.length, skipped.join(', ')),
        ),
      ),
    );
    return true;
  } on Object catch (error) {
    showErrorSnackBar(
      messenger,
      (l10n, reason) => l10n.restoreBackupFailed(reason),
      error,
    );
    return false;
  }
}

/// Whether the device's region writes the day before the month.
bool _writesDayFirst(BuildContext context) {
  final locale = Intl.verifiedLocale(
    deviceLocale(context),
    DateFormat.localeExists,
    onFailure: (_) => 'en_US',
  );
  final pattern = DateFormat.yMd(locale).pattern!;
  return pattern.indexOf('d') < pattern.indexOf('M');
}

/// The Settings tab's file rows, under "Backup" and "Spreadsheet" headings.
class BackupSettings extends ConsumerStatefulWidget {
  const BackupSettings({
    required this.profile,
    required this.onRestore,
    super.key,
  });

  /// The profile whose transactions the CSV export saves and import changes.
  final LocalProfile profile;

  /// Null while a restore cannot start. Completes when the restore ends.
  final Future<void> Function()? onRestore;

  @override
  ConsumerState<BackupSettings> createState() => _BackupSettingsState();
}

class _BackupSettingsState extends ConsumerState<BackupSettings> {
  bool _exporting = false;
  bool _restoring = false;
  bool _exportingCsv = false;
  bool _importingCsv = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final now = DateTime.now();
      final contents = await ref.read(backupRepositoryProvider).export(now);
      final saved = await ref
          .read(backupFilesProvider)
          .save(
            'llamita-backup-${DateFormat('yyyy-MM-dd').format(now)}.json',
            contents,
            mimeType: 'application/json',
          );
      if (saved) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.backupSaved)));
      }
    } on Object catch (error) {
      showErrorSnackBar(
        messenger,
        (l10n, reason) => l10n.backUpFailed(reason),
        error,
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _exportingCsv = true);
    // Read everything first: the tab may close while the export runs.
    final profile = widget.profile;
    final transactions = ref.read(transactionRepositoryProvider);
    final categories = ref.read(categoryRepositoryProvider);
    final files = ref.read(backupFilesProvider);
    final separator = inputDecimalSeparator(deviceLocale(context));
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final page = await transactions
          .watchPage(profile.id, TransactionFilter())
          .first;
      if (page.items.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.nothingToExport)));
        return;
      }
      // Without characters that file names cannot hold, and short enough for
      // one: a profile name has no limit, a file name 255 bytes.
      final name = String.fromCharCodes(
        profile.name
            .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '-')
            .runes
            .take(50),
      ).trim();
      final saved = await files.save(
        'llamita-$name-'
        '${DateFormat('yyyy-MM-dd', 'en_US').format(DateTime.now())}.csv',
        transactionsCsv(
          page.items,
          categories: await categories.watchCategories(profile.id).first,
          currencyCode: profile.currencyCode,
          currencyScale: profile.currencyScale,
          decimalSeparator: separator,
          language: l10n.localeName,
        ),
        mimeType: 'text/csv',
      );
      if (saved) {
        final count = page.items.length;
        messenger.showSnackBar(SnackBar(content: Text(l10n.exported(count))));
      }
    } on Object catch (error) {
      showErrorSnackBar(
        messenger,
        (l10n, reason) => l10n.exportFailed(reason),
        error,
      );
    } finally {
      if (mounted) setState(() => _exportingCsv = false);
    }
  }

  Future<void> _importCsv() async {
    setState(() => _importingCsv = true);
    // Read everything first: the tab may close while the import runs.
    final profile = widget.profile;
    final repository = ref.read(transactionImportRepositoryProvider);
    final files = ref.read(backupFilesProvider);
    var dayFirst = _writesDayFirst(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    // A leftover Undo must not add an old entry to the imported data.
    messenger.clearSnackBars();
    try {
      final contents = await files.pick(unreadable: Problem.notUtf8);
      if (contents == null) return;
      Future<ImportPreview> preview(bool dayFirst) =>
          repository.preview(profile.id, contents, dayFirst: dayFirst);
      final first = await preview(dayFirst);
      if (!mounted) return;
      final choice = await showAdaptiveForm<ImportChoice>(
        context: context,
        builder: (_) => ImportDialog(
          profileName: profile.name,
          preview: first,
          dayFirst: dayFirst,
          reload: preview,
        ),
      );
      if (choice == null) return;
      if (choice.mode == ImportMode.replace) {
        if (!mounted) return;
        final changes = choice.preview.replace;
        final confirmed = await confirmDelete(
          context,
          title: l10n.replaceTransactionsTitle,
          message: l10n.replaceTransactionsMessage(
            profile.name,
            changes.added,
            changes.changed,
            changes.deleted,
          ),
          confirmLabel: l10n.replace,
        );
        if (!confirmed) return;
      }
      final written = await repository.import(
        profile.id,
        contents,
        mode: choice.mode,
        dayFirst: choice.dayFirst,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            choice.mode == ImportMode.add
                ? l10n.importedAdded(written.added)
                : l10n.importedAll(
                    written.added,
                    written.changed,
                    written.deleted,
                  ),
          ),
        ),
      );
    } on Object catch (error) {
      showErrorSnackBar(
        messenger,
        (l10n, reason) => l10n.importFailed(reason),
        error,
      );
    } finally {
      if (mounted) setState(() => _importingCsv = false);
    }
  }

  Future<void> _restore() async {
    setState(() => _restoring = true);
    try {
      await widget.onRestore!();
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _exporting || _restoring || _exportingCsv || _importingCsv;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: context.l10n.sectionBackup,
          rows: [
            ListTile(
              key: const Key('export-backup'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.file_upload_outlined),
              title: Text(context.l10n.backUpData),
              subtitle: Text(
                _exporting
                    ? context.l10n.savingEllipsis
                    : context.l10n.backUpHint,
              ),
              enabled: !busy,
              onTap: _export,
            ),
            ListTile(
              key: const Key('restore-backup'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.restore),
              title: Text(context.l10n.restoreBackup),
              subtitle: Text(
                _restoring ? context.l10n.restoring : context.l10n.restoreHint,
              ),
              enabled: !busy && widget.onRestore != null,
              onTap: _restore,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SettingsSection(
          title: context.l10n.sectionSpreadsheet,
          rows: [
            ListTile(
              key: const Key('export-csv'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.table_chart_outlined),
              title: Text(context.l10n.exportTransactions),
              subtitle: Text(
                _exportingCsv
                    ? context.l10n.exporting
                    : context.l10n.exportHint(widget.profile.name),
              ),
              enabled: !busy,
              onTap: _exportCsv,
            ),
            ListTile(
              key: const Key('import-csv'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(Icons.post_add),
              title: Text(context.l10n.importTitle),
              subtitle: Text(
                _importingCsv
                    ? context.l10n.importing
                    : context.l10n.importHint(widget.profile.name),
              ),
              enabled: !busy,
              onTap: _importCsv,
            ),
          ],
        ),
      ],
    );
  }
}
