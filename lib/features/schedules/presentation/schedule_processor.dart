import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/today_provider.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/l10n/l10n.dart';
import '../../profiles/domain/profile.dart';
import 'schedules_page.dart';

class ScheduleProcessor extends ConsumerStatefulWidget {
  const ScheduleProcessor({
    required this.profiles,
    required this.child,
    super.key,
  });
  final List<LocalProfile> profiles;
  final Widget child;

  @override
  ConsumerState<ScheduleProcessor> createState() => _ScheduleProcessorState();
}

class _ScheduleProcessorState extends ConsumerState<ScheduleProcessor>
    with WidgetsBindingObserver {
  bool _running = false;
  bool _again = false;

  /// Each failure, by profile ID; worded when shown.
  Map<String, Object> _failedPosting = {};
  Map<String, Object> _failedSavings = {};

  Future<void> _review(LocalProfile profile) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => SchedulesPage(profile: profile)),
    );
    if (mounted) await _process();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Not paused while another page covers the dashboard, unlike ref.listen.
    ref.listenManual(todayProvider, (_, _) => _process());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _process();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(ScheduleProcessor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = oldWidget.profiles.map((profile) => profile.id).toSet();
    if (widget.profiles.any((profile) => !oldIds.contains(profile.id))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _process();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _process();
  }

  Future<void> _process() async {
    if (_running) {
      _again = true;
      return;
    }
    setState(() {
      _running = true;
      _failedPosting = {};
      _failedSavings = {};
    });
    do {
      _again = false;
      final failures = <String, Object>{};
      final savingsFailures = <String, Object>{};
      final repository = ref.read(scheduleRepositoryProvider);
      for (final profile in [...widget.profiles]) {
        try {
          await repository.postDueAutomatic(profile.id, clock.now());
        } on Object catch (error) {
          failures[profile.id] = error;
        }
        try {
          await ref
              .read(savingsRepositoryProvider)
              .recalculateUnusedMoney(profile.id, clock.now());
        } on Object catch (error) {
          savingsFailures[profile.id] = error;
        }
      }
      if (!mounted) return;
      setState(() {
        _failedPosting = failures;
        _failedSavings = savingsFailures;
      });
    } while (_again && mounted);
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (_running) const LinearProgressIndicator(),
      for (final profile in widget.profiles)
        if (_failedSavings[profile.id] case final error?)
          MaterialBanner(
            content: Text(
              context.l10n.savingsNotUpdated(
                profile.name,
                errorMessage(context.l10n, error),
              ),
            ),
            actions: [
              TextButton(
                onPressed: _running ? null : _process,
                child: Text(context.l10n.retrySavings),
              ),
            ],
          ),
      for (final profile in widget.profiles)
        if (_failedPosting[profile.id] case final error?)
          MaterialBanner(
            content: Text(
              context.l10n.postingNeedsAttention(
                profile.name,
                errorMessage(context.l10n, error),
              ),
            ),
            actions: [
              TextButton(
                onPressed: _running ? null : () => _review(profile),
                child: Text(context.l10n.reviewSchedules),
              ),
            ],
          ),
      Expanded(child: widget.child),
    ],
  );
}
