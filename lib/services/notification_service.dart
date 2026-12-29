import 'package:flutter/foundation.dart';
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
  static const _channelId = 'daily_channel';
  static const _channelName = 'Ежедневное напоминание';
  bool _inited = false;

  String _debugInfo = '';
  String get debugInfo => _debugInfo;

  Future<void> init() async {
    if (_inited) return;

    tzdata.initializeTimeZones();

    String tzName = '';
    try {
      tzName = await FlutterTimezone.getLocalTimezone();
    } catch (e) {
      debugPrint('TZ getLocalTimezone error: $e');
    }

    if (tzName.isEmpty || tzName == 'UTC' || tzName == 'Etc/UTC') {
      tzName = 'Europe/Minsk';
    }
    try {
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (e) {
      debugPrint('TZ getLocation($tzName) error: $e');
      tz.setLocalLocation(tz.getLocation('Europe/Minsk'));
    }
    debugPrint('TZ set: raw="$tzName", local="${tz.local.name}"');

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: android),
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: 'Список записей на день',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    _inited = true;
  }

  Future<String> getReminderTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('reminder_time') ?? '08:00';
  }

  Future<void> setReminderTime(String hhmm) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reminder_time', hhmm);
    await scheduleDaily(hhmm: hhmm);
  }

  Future<void> scheduleDaily({String? hhmm}) async {
    if (!_inited) await init();

    final t = hhmm ?? await getReminderTime();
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

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final exactGranted =
        await androidPlugin?.canScheduleExactNotifications() ?? false;

    String? err;
    try {
      await _plugin.zonedSchedule(
        _dailyId,
        'Записи на сегодня',
        await _buildBody(),
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Список записей на день',
            importance: Importance.max,
            priority: Priority.max,
            styleInformation: BigTextStyleInformation(''),
            playSound: true,
            enableVibration: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      err = e.toString();
      debugPrint('zonedSchedule error: $e');
    }

    final pending = await _plugin.pendingNotificationRequests();

    _debugInfo =
        'tz: ${tz.local.name}\n'
        'reminder: $t\n'
        'now: $now\n'
        'scheduled: $scheduled\n'
        'exactGranted: $exactGranted\n'
        'pending: ${pending.length} ${pending.map((e) => e.id).toList()}'
        '${err != null ? '\nerror: $err' : ''}';
    debugPrint(_debugInfo);
  }

  Future<void> refreshDebug() async {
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

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final exactGranted =
        await androidPlugin?.canScheduleExactNotifications() ?? false;
    final pending = await _plugin.pendingNotificationRequests();

    _debugInfo =
        'tz: ${tz.local.name}\n'
        'reminder: $t\n'
        'now: $now\n'
        'scheduled: $scheduled\n'
        'exactGranted: $exactGranted\n'
        'pending: ${pending.length} ${pending.map((e) => e.id).toList()}';
    debugPrint(_debugInfo);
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
