import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/repositories/card_repository.dart';
import 'constants.dart';
import 'preferences_service.dart';

class NotificationService {
  NotificationService(this._cards, this._prefs);

  final CardRepository _cards;
  final PreferencesService _prefs;

  final _plugin = FlutterLocalNotificationsPlugin();
  static const _channelId = 'studydeck_reminder';
  static const _notificationId = 1;

  static Future<void> initializeTimezone() async {
    tz_data.initializeTimeZones();
  }

  Future<void> initialize() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings);

    const channel = AndroidNotificationChannel(
      _channelId,
      'Study reminders',
      description: 'Daily reminder for due flashcards',
      importance: Importance.defaultImportance,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    if (_prefs.reminderEnabled) {
      await scheduleDailyReminder();
    }
  }

  Future<void> scheduleDailyReminder() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    await _plugin.cancel(_notificationId);

    final due = await _cards.dueNow();
    final count = due.length;
    final body = count == 0
        ? 'No cards due — great job!'
        : '$count card${count == 1 ? '' : 's'} due for review';

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      _prefs.reminderHour,
      _prefs.reminderMinute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      'Study reminders',
      channelDescription: 'Daily reminder for due flashcards',
    );

    await _plugin.zonedSchedule(
      _notificationId,
      AppConstants.appName,
      body,
      scheduled,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelReminder() => _plugin.cancel(_notificationId);

  Future<void> updateFromPrefs() async {
    if (_prefs.reminderEnabled) {
      await scheduleDailyReminder();
    } else {
      await cancelReminder();
    }
  }
}
