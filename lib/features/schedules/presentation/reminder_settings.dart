import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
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
    setState(() => _saving = true);
    try {
      if (on && !await notifications.requestPermission()) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              "Allow notifications for this app in your phone's settings.",
            ),
          ),
        );
        return;
      }
      await settings.setDueReminders(on);
      if (mounted) ref.invalidate(notificationsAllowedProvider);
    } on Object catch (error) {
      showErrorSnackBar(messenger, 'change due reminders', error);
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
      title: const Text('Due reminders'),
      subtitle: const Text(
        'At 9:00 on the day a planned transaction is due. '
        'Applies to all profiles.',
      ),
      value: on,
      onChanged: _saving ? null : _set,
    );
  }
}
