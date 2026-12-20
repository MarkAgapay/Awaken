import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../data/models/activity.dart';
import '../../data/models/system_settings.dart';
import '../../data/models/system_trial.dart';

/// Offline-safe local notification manager styled in the authoritative System voice.
///
/// Supports Daily System Directive reminders, per-activity weekday-scheduled
/// reminders, permission requests, and instant test notifications on Android & iOS.
class LocalNotificationService {
  LocalNotificationService();

  static const int _dailyDirectiveNotificationId = 100;
  static const int _testNotificationId = 101;
  static const int _trialDeadlineNotificationId = 102;
  static const String _channelId = 'project_awakening_system_reminders';
  static const String _channelName = 'System Directives & Reminders';
  static const String _channelDescription =
      'Daily System directives and scheduled habit or task reminders.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      _configureLocalTimezone();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Gracefully continue if running on an unsupported host environment.
    }
  }

  /// Requests OS notification permission on Android 13+ and iOS.
  Future<bool> requestPermissions() async {
    await initialize();
    if (!_initialized) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Sends an immediate test System alert so players can verify device delivery.
  Future<bool> sendTestSystemAlert() async {
    final granted = await requestPermissions();
    if (!_initialized || !granted) return false;

    try {
      await _plugin.show(
        id: _testNotificationId,
        title: '[ SYSTEM NOTIFICATION ]',
        body: 'System reminder channel verified. Directives are online.',
        notificationDetails: _notificationDetails(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Schedules or cancels a single warning reminder before an active
  /// voluntary System Trial expires.
  Future<void> syncTrialReminder(SystemTrial? activeTrial) async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancel(id: _trialDeadlineNotificationId);
      if (activeTrial == null ||
          !activeTrial.isActive ||
          activeTrial.expiresAt == null) {
        return;
      }

      final now = DateTime.now();
      final expiresAt = activeTrial.expiresAt!;
      if (!expiresAt.isAfter(now)) return;

      final remaining = expiresAt.difference(now);
      DateTime? reminderTime;
      if (remaining > const Duration(hours: 25)) {
        reminderTime = expiresAt.subtract(const Duration(hours: 24));
      } else if (remaining > const Duration(hours: 2)) {
        reminderTime = expiresAt.subtract(const Duration(hours: 1));
      }
      if (reminderTime == null) return;

      await _plugin.zonedSchedule(
        id: _trialDeadlineNotificationId,
        title: '[ SYSTEM TRIAL · DEADLINE APPROACHING ]',
        body:
            '${activeTrial.title}: ${activeTrial.objectiveRequirementText} before time expires.',
        scheduledDate: tz.TZDateTime.from(reminderTime, tz.local),
        notificationDetails: _notificationDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Safe no-op on platforms without scheduled notification support.
    }
  }

  /// Cancels stale schedules and re-registers all enabled daily & activity reminders.
  Future<void> syncSchedules({
    required SystemSettings settings,
    required List<Activity> activities,
  }) async {
    await initialize();
    if (!_initialized) return;

    try {
      await _plugin.cancelAll();

      final details = _notificationDetails();

      if (settings.dailyReminderEnabled) {
        final scheduled = _nextInstanceOfTime(
          settings.dailyReminderHour,
          settings.dailyReminderMinute,
        );
        await _plugin.zonedSchedule(
          id: _dailyDirectiveNotificationId,
          title: '[ SYSTEM DIRECTIVE ]',
          body:
              'Daily protocol active. Complete your real-life objectives to acquire XP.',
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }

      var slotIndex = 0;
      for (final activity in activities) {
        if (activity.status != ActivityStatus.active || !activity.hasReminder) {
          continue;
        }
        final hour = activity.reminderHour!;
        final minute = activity.reminderMinute!;
        final baseId = 1000 + (slotIndex * 10);
        slotIndex += 1;

        if (!activity.isHabit || activity.isScheduledEveryDay) {
          await _plugin.zonedSchedule(
            id: baseId,
            title: '[ SYSTEM · OBJECTIVE ]',
            body: '${activity.title} (+${activity.xpReward} XP)',
            scheduledDate: _nextInstanceOfTime(hour, minute),
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } else {
          final days = activity.scheduledWeekdays.toSet().toList()..sort();
          for (final weekday in days) {
            await _plugin.zonedSchedule(
              id: baseId + weekday,
              title: '[ SYSTEM · HABIT ]',
              body: '${activity.title} (+${activity.xpReward} XP)',
              scheduledDate: _nextInstanceOfWeekdayTime(weekday, hour, minute),
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            );
          }
        }
      }
    } catch (_) {
      // Never block app flow if OS restricts background scheduling.
    }
  }

  NotificationDetails _notificationDetails() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return const NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );
  }

  void _configureLocalTimezone() {
    final targetOffset = DateTime.now().timeZoneOffset;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == targetOffset) {
        tz.setLocalLocation(location);
        return;
      }
    }
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime(int weekday, int hour, int minute) {
    var scheduled = _nextInstanceOfTime(hour, minute);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
