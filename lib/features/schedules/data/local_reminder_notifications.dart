import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/due_reminder.dart';

/// The plugin starts on first use, so nothing native runs while reminders are
/// off.
class LocalReminderNotifications implements ReminderNotifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();
  Future<void>? _started;

  @override
  Stream<String> get taps => _taps.stream;

  Future<void> _start() =>
      _started ??= _initialize().onError<Object>((error, stack) {
        _started = null;
        Error.throwWithStackTrace(error, stack);
      });

  Future<void> _initialize() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // Permission is asked only when the user turns reminders on.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => _tap(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _tap(launch?.notificationResponse?.payload);
    }
  }

  void _tap(String? profileId) {
    if (profileId != null) _taps.add(profileId);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> allowed() async {
    await _start();
    return switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        await _android?.areNotificationsEnabled() ?? false,
      TargetPlatform.iOS =>
        (await _ios?.checkPermissions())?.isEnabled ?? false,
      _ => false,
    };
  }

  @override
  Future<bool> requestPermission() async {
    await _start();
    return switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        await _android?.requestNotificationsPermission() ?? false,
      TargetPlatform.iOS =>
        await _ios?.requestPermissions(alert: true, sound: true) ?? false,
      _ => false,
    };
  }

  @override
  Future<void> replaceAll(
    List<ReminderNotice> notices, {
    required String channelName,
    required String channelDescription,
  }) async {
    await _start();
    await _plugin.cancelAll();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'due_reminders',
        channelName,
        channelDescription: channelDescription,
        // Renames an existing channel after a language change.
        channelAction: AndroidNotificationChannelAction.update,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final (id, reminder) in notices.indexed) {
      // An absolute instant, so the device's time zone name is not needed.
      final at = tz.TZDateTime.from(reminder.at, tz.UTC);
      // The plugin rejects a time that has passed since the list was built.
      if (!at.isAfter(DateTime.now())) continue;
      await _plugin.zonedSchedule(
        id: id,
        title: reminder.title,
        body: reminder.body,
        scheduledDate: at,
        payload: reminder.profileId,
        notificationDetails: details,
        // Exact alarms would need another permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
