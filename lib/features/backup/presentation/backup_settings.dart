import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../../../core/widgets/confirm_delete.dart';
import '../../../core/widgets/device_locale.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../../profiles/domain/profile.dart';
import '../../transactions/domain/transaction_csv.dart';
import '../../transactions/domain/transaction_filter.dart';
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
    final contents = await ref.read(backupFilesProvider).pick();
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
          title: 'Replace on this device?',
          message:
              '${replaced.map((name) => '"$name"').join(', ')} will be '
              'replaced with the backup. This cannot be undone.',
          confirmLabel: 'Replace',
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
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          skipped.isEmpty
              ? 'Backup restored.'
              : 'Backup restored without ${skipped.join(', ')}, which '
                    '${skipped.length == 1 ? 'is' : 'are'} damaged.',
        ),
      ),
    );
    return true;
  } on Object catch (error) {
    showErrorSnackBar(messenger, 'restore the backup', error);
    return false;
  }
}

/// The Profile tab's file rows, under "Backup" and "Spreadsheet" headings.
class BackupSettings extends ConsumerStatefulWidget {
  const BackupSettings({
    required this.profile,
    required this.onRestore,
    super.key,
  });

  /// The profile whose transactions the CSV export saves.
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

  Future<void> _export() async {
    setState(() => _exporting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final now = DateTime.now();
      final contents = await ref.read(backupRepositoryProvider).export(now);
      final saved = await ref
          .read(backupFilesProvider)
          .save(
            'expense-tracker-backup-${DateFormat('yyyy-MM-dd').format(now)}.json',
            contents,
            mimeType: 'application/json',
          );
      if (saved) {
        messenger.showSnackBar(const SnackBar(content: Text('Backup saved.')));
      }
    } on Object catch (error) {
      showErrorSnackBar(messenger, 'back up your data', error);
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
    try {
      final page = await transactions
          .watchPage(profile.id, TransactionFilter())
          .first;
      if (page.items.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('No transactions to export.')),
        );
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
        'expense-tracker-$name-'
        '${DateFormat('yyyy-MM-dd', 'en_US').format(DateTime.now())}.csv',
        transactionsCsv(
          page.items,
          categories: await categories.watchCategories(profile.id).first,
          currencyCode: profile.currencyCode,
          currencyScale: profile.currencyScale,
          decimalSeparator: separator,
        ),
        mimeType: 'text/csv',
      );
      if (saved) {
        final count = page.items.length;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Exported $count transaction${count == 1 ? '' : 's'}.',
            ),
          ),
        );
      }
    } on Object catch (error) {
      showErrorSnackBar(messenger, 'export the transactions', error);
    } finally {
      if (mounted) setState(() => _exportingCsv = false);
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
    final busy = _exporting || _restoring || _exportingCsv;
    final headingStyle = Theme.of(context).textTheme.titleMedium;
    Widget section(String title, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(title, style: headingStyle),
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Column(children: rows),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section('Backup', [
          ListTile(
            key: const Key('export-backup'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: const Icon(Icons.file_upload_outlined),
            title: const Text('Back up data'),
            subtitle: Text(
              _exporting
                  ? 'Saving…'
                  : 'Save everything to a file. The file is not encrypted.',
            ),
            enabled: !busy,
            onTap: _export,
          ),
          const Divider(height: 1),
          ListTile(
            key: const Key('restore-backup'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: const Icon(Icons.restore),
            title: const Text('Restore backup'),
            subtitle: Text(
              _restoring
                  ? 'Restoring…'
                  : 'Get your data back from a backup file.',
            ),
            enabled: !busy && widget.onRestore != null,
            onTap: _restore,
          ),
        ]),
        const SizedBox(height: 16),
        section('Spreadsheet', [
          ListTile(
            key: const Key('export-csv'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: const Icon(Icons.table_chart_outlined),
            title: const Text('Export transactions'),
            subtitle: Text(
              _exportingCsv
                  ? 'Exporting…'
                  : 'Open "${widget.profile.name}" transactions in a '
                        'spreadsheet.',
            ),
            enabled: !busy,
            onTap: _exportCsv,
          ),
        ]),
      ],
    );
  }
}
