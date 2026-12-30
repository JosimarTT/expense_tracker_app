import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/widgets/error_snack_bar.dart';
import '../domain/due_reminder.dart';

/// Keeps the phone's due reminders in step with the schedules and reports the
/// profile of a tapped one.
class DueRemindersListener extends ConsumerStatefulWidget {
  const DueRemindersListener({
    required this.onOpenProfile,
    required this.child,
    super.key,
  });

  final ValueChanged<String> onOpenProfile;
  final Widget child;

  @override
  ConsumerState<DueRemindersListener> createState() =>
      _DueRemindersListenerState();
}

class _DueRemindersListenerState extends ConsumerState<DueRemindersListener>
    with WidgetsBindingObserver {
  late final ReminderNotifications _notifications;
  late final StreamSubscription<String> _taps;

  /// Updates run one after another, so an older list never wins.
  Future<void> _updates = Future.value();
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notifications = ref.read(reminderNotificationsProvider);
    _taps = _notifications.taps.listen(widget.onOpenProfile);
    // Not paused while another page covers the dashboard, unlike ref.watch.
    ref.listenManual(dueReminderPlanProvider, (_, plan) {
      if (plan == null) return;
      // Nothing to remove if reminders were never on.
      if (!plan.enabled && !_enabled) return;
      _enabled = plan.enabled;
      _update(plan.reminders);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_taps.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // The permission may have changed in the phone's settings, and reminders
    // already shown are cleared.
    ref.invalidate(notificationsAllowedProvider);
    ref.invalidate(dueReminderPlanProvider);
  }

  void _update(List<DueReminder> reminders) {
    _updates = _updates.then((_) async {
      try {
        await _notifications.replaceAll(reminders);
      } on Object catch (error) {
        if (mounted) {
          showErrorSnackBar(
            ScaffoldMessenger.of(context),
            'update due reminders',
            error,
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
