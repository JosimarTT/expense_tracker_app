import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/l10n.dart';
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
  List<DueReminder> _reminders = const [];

  /// The language of the scheduled reminders.
  Locale? _locale;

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
      _reminders = plan.reminders;
      _update();
    }, fireImmediately: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    final changed = _locale != null && _locale != locale;
    _locale = locale;
    if (changed && _enabled) _update();
  }

  /// [reminder] in the app's language.
  ReminderNotice _word(AppLocalizations l10n, DueReminder reminder) {
    final names = reminder.names;
    final single = names.length == 1;
    final body = single ? l10n.dueTodayBody : names.join(', ');
    return ReminderNotice(
      profileId: reminder.profileId,
      at: reminder.at,
      title: single
          ? l10n.dueTodayOne(names.single)
          : l10n.dueTodayMany(names.length),
      body: switch (reminder.profileName) {
        final profile? => '$profile · $body',
        null => body,
      },
    );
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

  void _update() {
    final reminders = _reminders;
    // Worded in a later turn: the first update starts in [initState], where the
    // language cannot be read yet.
    _updates = _updates.then((_) async {
      if (!mounted) return;
      final l10n = context.l10n;
      try {
        await _notifications.replaceAll(
          [for (final reminder in reminders) _word(l10n, reminder)],
          channelName: l10n.dueReminders,
          channelDescription: l10n.dueChannelDescription,
        );
      } on Object catch (error) {
        if (mounted) {
          showErrorSnackBar(
            ScaffoldMessenger.of(context),
            (l10n, reason) => l10n.updateRemindersFailed(reason),
            error,
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
