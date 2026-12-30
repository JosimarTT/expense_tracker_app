import 'package:clock/clock.dart';
import 'package:expense_tracker_app/app/today_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  DateTime dayFromNow(int delta) {
    final now = clock.now();
    return DateTime(now.year, now.month, now.day + delta);
  }

  /// Moves the test's clock to [time].
  Future<void> elapseTo(WidgetTester tester, DateTime time) =>
      tester.pump(time.difference(clock.now()));

  testWidgets('moves to the new date at every midnight', (tester) async {
    final today = dayFromNow(0);
    final tomorrow = dayFromNow(1);
    final later = dayFromNow(2);
    final container = ProviderContainer();
    final seen = <DateTime>[];
    container.listen(todayProvider, (_, date) => seen.add(date));

    expect(container.read(todayProvider), today);
    await elapseTo(tester, tomorrow.subtract(const Duration(seconds: 1)));
    expect(seen, isEmpty);
    await elapseTo(tester, tomorrow);
    await elapseTo(tester, later);
    expect(seen, [tomorrow, later]);
    container.dispose();
  });

  testWidgets('waits while paused and catches up on resume', (tester) async {
    final today = dayFromNow(0);
    final later = dayFromNow(2);
    final container = ProviderContainer();
    container.listen(todayProvider, (_, _) {});

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await elapseTo(tester, later);
    expect(container.read(todayProvider), today);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(container.read(todayProvider), later);
    // The timer runs again.
    final next = dayFromNow(1);
    await elapseTo(tester, next);
    expect(container.read(todayProvider), next);
    container.dispose();
  });
}
