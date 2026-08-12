import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/task_model.dart';

/// Wraps `flutter_local_notifications` to schedule "Task Due Soon" reminders.
///
/// Bonus feature: Task Reminder using Local Notification.
///
/// NOTE ON TIME ZONES: for simplicity this demo schedules against `tz.local`,
/// which defaults to UTC unless configured otherwise. For pinpoint-accurate
/// local-time reminders in production, resolve the device's real IANA time
/// zone (e.g. with the `flutter_timezone` package) and call
/// `tz.setLocalLocation()` with it during [init].
class NotificationService {
  NotificationService._internal();
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings =
        InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _plugin.initialize(settings);
    _initialized = true;
  }

  /// Requests notification permission (required on Android 13+ and iOS).
  /// Safe to call even if the platform doesn't need it.
  Future<void> requestPermissions() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  /// Deterministic 32-bit notification id derived from the Firestore doc id.
  int _notificationId(String taskId) => taskId.hashCode & 0x7fffffff;

  /// Schedules a reminder 1 hour before the task's due date/time.
  /// Does nothing if that moment has already passed.
  Future<void> scheduleTaskReminder(TaskModel task) async {
    if (task.id.isEmpty) return;

    final reminderTime = task.dueDate.subtract(const Duration(hours: 1));
    if (reminderTime.isBefore(DateTime.now())) return;

    const androidDetails = AndroidNotificationDetails(
      'task_reminders',
      'Task Reminders',
      channelDescription: 'Reminders for upcoming study task due dates',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _plugin.zonedSchedule(
        _notificationId(task.id),
        'Task Due Soon: ${task.title}',
        '${task.subject} · due in about 1 hour',
        tz.TZDateTime.from(reminderTime, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      // Scheduling can fail if the user denied exact-alarm permission on
      // some Android versions; fail silently so it never blocks task CRUD.
    }
  }

  Future<void> cancelReminder(String taskId) async {
    if (taskId.isEmpty) return;
    await _plugin.cancel(_notificationId(taskId));
  }
}
