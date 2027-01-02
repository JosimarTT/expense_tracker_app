import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/error_snack_bar.dart';

/// The settings row for due reminders, which apply to all profiles.
class ReminderSettings extends ConsumerStatefulWidget {
  const ReminderSettings({super.key});

  @override
  ConsumerState<ReminderSettings> createState() => _ReminderSettingsState();
}

class _ReminderSettingsState extends ConsumerState<ReminderSettings> {
  bool _saving = false;

  Future<void> _set(bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    // Read now: the row may be gone once the permission prompt closes.
    final notifications = ref.read(reminderNotificationsProvider);
    final settings = ref.read(settingsRepositoryProvider);
    final l10n = context.l10n;
    setState(() => _saving = true);
    try {
      if (on && !await notifications.requestPermission()) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.allowNotifications)),
        );
        return;
      }
      await settings.setDueReminders(on);
      if (mounted) ref.invalidate(notificationsAllowedProvider);
    } on Object catch (error) {
      showErrorSnackBar(
        messenger,
        (l10n, reason) => l10n.remindersFailed(reason),
        error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = ref.watch(dueRemindersEnabledProvider).value ?? false;
    // Off while the phone blocks notifications.
    final on =
        enabled && (ref.watch(notificationsAllowedProvider).value ?? false);
    return SwitchListTile(
      key: const Key('due-reminders'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      secondary: const Icon(Icons.notifications_outlined),
      title: Text(context.l10n.dueReminders),
      subtitle: Text(context.l10n.dueRemindersHint),
      value: on,
      onChanged: _saving ? null : _set,
    );
  }
}
