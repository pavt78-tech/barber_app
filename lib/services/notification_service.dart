import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/appointment.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  static const _dailyId = 1000;
  bool _inited = false;

  Future<void> init() async {
    if (_inited) return;

    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Minsk'));
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: android),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestExactAlarmsPermission();

    _inited = true;
  }

  Future<String> getReminderTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('reminder_time') ?? '08:00';
  }

  Future<void> setReminderTime(String hhmm) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reminder_time', hhmm);
    await scheduleDaily();
  }

  Future<void> scheduleDaily() async {
    if (!_inited) await init();

    final t = await getReminderTime();
    final parts = t.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local, now.year, now.month, now.day, hour, minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.cancel(_dailyId);
    await _plugin.zonedSchedule(
      _dailyId,
      'Записи на сегодня',
      await _buildBody(),
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_channel',
          'Ежедневное напоминание',
          channelDescription: 'Список записей на день',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(''),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<String> _buildBody() async {
    final list = await DatabaseHelper.instance.getAppointmentsForDay(DateTime.now());
    if (list.isEmpty) return 'На сегодня записей нет';
    final df = DateFormat('HH:mm');
    return list
        .map((Appointment a) => '${df.format(a.start)} — ${a.clientName}')
        .join('\n');
  }

  Future<void> reschedule() => scheduleDaily();
}
