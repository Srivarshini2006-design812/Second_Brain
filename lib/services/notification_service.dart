import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/task_model.dart';

typedef TZDateTime = tz.TZDateTime;

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.local);

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Request Android 13+ permission
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  static void _onNotificationTap(NotificationResponse response) {
    // Navigation handled via app state
  }

  static const _channel = AndroidNotificationDetails(
    'second_brain_channel',
    'Second Brain',
    channelDescription: 'Task reminders and alerts',
    importance: Importance.high,
    priority: Priority.high,
    enableVibration: true,
    playSound: true,
  );

  static const _overdueChannel = AndroidNotificationDetails(
    'overdue_channel',
    'Overdue Tasks',
    channelDescription: 'Overdue task alerts',
    importance: Importance.max,
    priority: Priority.max,
    enableVibration: true,
    ongoing: true,
  );

  // ── Immediate notification ─────────────────────────────
  static Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    bool isOverdue = false,
  }) async {
    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: isOverdue ? _overdueChannel : _channel,
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // ── Schedule a one-time notification ──────────────────
  static Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    if (scheduledTime.isBefore(DateTime.now())) return;

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      _toTZDateTime(scheduledTime),
      NotificationDetails(android: _channel),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: null,
    );
  }

  // ── Schedule repeating daily notification ─────────────
  static Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
  }) async {
    final now = DateTime.now();
    var scheduled = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      _toTZDateTime(scheduled),
      NotificationDetails(android: _channel),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // ── Cancel a notification ──────────────────────────────
  static Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  // ── Schedule task reminder ─────────────────────────────
  static Future<void> scheduleTaskReminder(TaskModel task) async {
    if (task.reminderTime == null) return;
    await scheduleOnce(
      id: task.id.hashCode,
      title: '⏰ Reminder: ${task.title}',
      body: task.description.isNotEmpty ? task.description : 'Tap to view task',
      scheduledTime: task.reminderTime!,
    );
  }

  // ── Show overdue alert ─────────────────────────────────
  static Future<void> showOverdueAlert(TaskModel task) async {
    await showImmediate(
      id: task.id.hashCode + 10000,
      title: '🚨 Overdue: ${task.title}',
      body: 'This task is past its deadline!',
      isOverdue: true,
    );
  }

  // ── Show focus reminder ────────────────────────────────
  static Future<void> showFocusReminder(String taskTitle) async {
    await showImmediate(
      id: 99999,
      title: '🧠 Don\'t forget!',
      body: 'You were working on: $taskTitle',
    );
  }

  // ── Escalating reminder ────────────────────────────────
  static Future<void> scheduleEscalating(TaskModel task) async {
    if (task.deadline == null) return;
    final deadline = task.deadline!;
    final now = DateTime.now();

    // 1 hour before
    final oneHour = deadline.subtract(const Duration(hours: 1));
    if (oneHour.isAfter(now)) {
      await scheduleOnce(
        id: task.id.hashCode + 1,
        title: '⚡ 1 hour left: ${task.title}',
        body: 'Deadline approaching fast!',
        scheduledTime: oneHour,
      );
    }

    // 15 mins before
    final fifteenMin = deadline.subtract(const Duration(minutes: 15));
    if (fifteenMin.isAfter(now)) {
      await scheduleOnce(
        id: task.id.hashCode + 2,
        title: '🔥 15 minutes left: ${task.title}',
        body: 'Almost at the deadline!',
        scheduledTime: fifteenMin,
      );
    }
  }

  static TZDateTime _toTZDateTime(DateTime dt) {
    final local = tz.local;
    return TZDateTime.from(dt, local);
  }
}
