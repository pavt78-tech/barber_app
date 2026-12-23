import 'package:shared_preferences/shared_preferences.dart';

class ScheduleService {
  static final ScheduleService instance = ScheduleService._();
  ScheduleService._();

  static const _kType = 'schedule_type'; // none | 5_2 | 3_3 | 2_2
  static const _kStart = 'schedule_start'; // миллисекунды первого рабочего дня

  Future<String> getType() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kType) ?? 'none';
  }

  Future<DateTime?> getStart() async {
    final p = await SharedPreferences.getInstance();
    final ms = p.getInt(_kStart);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setSchedule(String type, DateTime? start) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kType, type);
    if (start != null) {
      final d = DateTime(start.year, start.month, start.day);
      await p.setInt(_kStart, d.millisecondsSinceEpoch);
    } else {
      await p.remove(_kStart);
    }
  }

  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kType);
    await p.remove(_kStart);
  }

  /// Является ли день рабочим согласно выбранному графику.
  Future<bool> isWorkDay(DateTime day) async {
    final type = await getType();
    if (type == 'none') return false;

    final d = DateTime(day.year, day.month, day.day);

    if (type == '5_2') {
      // Пн–Пт рабочие, Сб–Вс выходные
      return d.weekday >= DateTime.monday && d.weekday <= DateTime.friday;
    }

    final start = await getStart();
    if (start == null) return false;

    final diffDays = d.difference(start).inDays;
    if (diffDays < 0) return false;

    if (type == '3_3') {
      return diffDays % 6 < 3;
    }
    if (type == '2_2') {
      return diffDays % 4 < 2;
    }
    return false;
  }

  /// Возвращает множество рабочих дней в диапазоне [from, to] (включительно).
  Future<Set<DateTime>> getWorkDays(DateTime from, DateTime to) async {
    final type = await getType();
    final result = <DateTime>{};
    if (type == 'none') return result;

    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);

    if (type == '5_2') {
      for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
        if (d.weekday >= DateTime.monday && d.weekday <= DateTime.friday) {
          result.add(d);
        }
      }
      return result;
    }

    final first = await getStart();
    if (first == null) return result;

    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      final diff = d.difference(first).inDays;
      if (diff < 0) continue;
      if (type == '3_3' && diff % 6 < 3) {
        result.add(d);
      } else if (type == '2_2' && diff % 4 < 2) {
        result.add(d);
      }
    }
    return result;
  }
}
