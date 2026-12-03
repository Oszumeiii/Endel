import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'package:timezone/timezone.dart' as tz;
import 'settings_data.dart';

class ReminderPermissionDenied implements Exception {}

class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> _pending = Future<void>.value();
  bool get supported =>
      !kIsWeb &&
      const [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      ].contains(defaultTargetPlatform);

  Future<void> initialize() async {
    if (_ready || !supported) return;
    zones.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  Future<bool> requestPermission() async {
    if (!supported) return false;
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  static tz.TZDateTime nextOccurrence(
    tz.TZDateTime now,
    int weekday,
    int minutes,
  ) {
    var result = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    while (result.weekday != weekday || !result.isAfter(now)) {
      result = tz.TZDateTime(
        now.location,
        result.year,
        result.month,
        result.day + 1,
        minutes ~/ 60,
        minutes % 60,
      );
    }
    return result;
  }

  Future<void> sync(SettingsData data, {bool vietnamese = false}) {
    final task = _pending.then((_) => _sync(data, vietnamese: vietnamese));
    _pending = task.catchError((Object _) {});
    return task;
  }

  Future<void> _sync(SettingsData data, {bool vietnamese = false}) async {
    if (!supported) {
      if (data.reminder) {
        throw UnsupportedError('Reminders are unavailable on this platform');
      }
      return;
    }
    await initialize();
    // Only cancel this feature's notifications; media notifications are untouched.
    for (var day = 1; day <= 7; day++) {
      await _plugin.cancel(8100 + day);
    }
    if (!data.reminder) return;
    for (final day in data.days) {
      await _plugin.zonedSchedule(
        8100 + day,
        vietnamese
            ? 'Một khoảng thời gian cho bạn'
            : 'A little time for yourself',
        vietnamese
            ? 'Dành ${data.minutes} phút cùng Resona.'
            : 'Take ${data.minutes} minutes with Resona.',
        nextOccurrence(tz.TZDateTime.now(tz.local), day, data.reminderMinutes),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'listening_reminders',
            'Listening reminders',
            channelDescription: 'Your chosen listening schedule',
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }
}
