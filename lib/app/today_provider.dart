import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The local date, updated at midnight while the app is open and on resume.
final todayProvider = NotifierProvider.autoDispose<TodayNotifier, DateTime>(
  TodayNotifier.new,
);

class TodayNotifier extends Notifier<DateTime> with WidgetsBindingObserver {
  Timer? _timer;

  @override
  DateTime build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      _timer?.cancel();
      WidgetsBinding.instance.removeObserver(this);
    });
    final now = clock.now();
    _waitForMidnight(now);
    return DateUtils.dateOnly(now);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Nothing runs in the background.
    if (state == AppLifecycleState.paused) _timer?.cancel();
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _waitForMidnight(DateTime now) {
    _timer?.cancel();
    // A calendar day, not 24 hours, so clock changes do not shift it.
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(midnight.difference(now), _refresh);
  }

  void _refresh() {
    final now = clock.now();
    _waitForMidnight(now);
    state = DateUtils.dateOnly(now);
  }
}
