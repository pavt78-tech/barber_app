import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../services/notification_service.dart';
import '../services/schedule_service.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../services/backup_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _time = '08:00';
  String _scheduleType = 'none';
  DateTime? _scheduleStart;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await NotificationService.instance.getReminderTime();
    final type = await ScheduleService.instance.getType();
    final start = await ScheduleService.instance.getStart();
    setState(() {
      _time = t;
      _scheduleType = type;
      _scheduleStart = start;
    });
  }

  Future<void> _pickReminderTime() async {
    final parts = _time.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (t == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Время не выбрано')),
        );
      }
      return;
    }
    final s =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    try {
      await NotificationService.instance.setReminderTime(s);
      final check = await NotificationService.instance.getReminderTime();
      setState(() => _time = s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Сохранили: $s, в prefs: $check')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  Future<void> _chooseSchedule() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('График работы'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, '5_2'),
            child: const Text('5 дневка (Пн–Пт)'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, '3_3'),
            child: const Text('3 через 3'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, '2_2'),
            child: const Text('2 через 2'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'none'),
            child: const Text('Не задано'),
          ),
        ],
      ),
    );

    if (result == null) return;

    if (result == '5_2') {
      await ScheduleService.instance.setSchedule('5_2', null);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('График: 5 дневка')),
        );
      }
      return;
    }

    if (result == 'none') {
      await ScheduleService.instance.clear();
      await _load();
      return;
    }

    DateTime focused = DateTime.now();
    DateTime? picked;
    final chosen = await showDialog<DateTime>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) {
          return AlertDialog(
            title: const Text('Первый рабочий день'),
            content: SizedBox(
              width: 320,
              height: 380,
              child: TableCalendar(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2100, 1, 1),
                focusedDay: focused,
                locale: 'ru_RU',
                calendarFormat: CalendarFormat.month,
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
                selectedDayPredicate: (d) => isSameDay(d, picked),
                onDaySelected: (selected, f) {
                  setLocal(() {
                    picked = selected;
                    focused = f;
                  });
                },
                onPageChanged: (f) => focused = f,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Отмена'),
              ),
              TextButton(
                onPressed: () {
                  if (picked != null) Navigator.pop(context, picked);
                },
                child: const Text('Выбрать'),
              ),
            ],
          );
        },
      ),
    );

    if (chosen == null) return;

    await ScheduleService.instance.setSchedule(result, chosen);
    await _load();
    if (mounted) {
      final label = result == '3_3' ? '3 через 3' : '2 через 2';
      final df = DateFormat('d MMMM yyyy', 'ru_RU');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('График: $label, старт ${df.format(chosen)}')),
      );
    }
  }

  String _scheduleLabel() {
    switch (_scheduleType) {
      case '5_2':
        return '5 дневка (Пн–Пт)';
      case '3_3':
        return '3 через 3';
      case '2_2':
        return '2 через 2';
      default:
        return 'Не задано';
    }
  }

  Future<void> _exportData() async {
    try {
      final path = await BackupService.instance.saveBackupToFile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              path == null
                  ? 'Не удалось сохранить файл'
                  : 'Сохранено: $path',
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка экспорта: $e')),
        );
      }
    }
  }

  Future<void> _importData() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) return;
      final file = File(result.files.single.path!);
      final json = await file.readAsString();
      final count = await BackupService.instance.importJson(json);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Восстановлено записей: $count')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка импорта: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('d MMMM yyyy', 'ru_RU');
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Напоминание утром'),
            subtitle: Text('Ежедневно в $_time — список записей на день'),
            trailing: const Icon(Icons.edit),
            onTap: _pickReminderTime,
          ),
          ListTile(
            leading: const Icon(Icons.work_outline),
            title: const Text('График основной работы'),
            subtitle: Text(
              _scheduleType == '3_3' || _scheduleType == '2_2'
                  ? '${_scheduleLabel()}${_scheduleStart != null ? ', старт ${df.format(_scheduleStart!)}' : ''}'
                  : _scheduleLabel(),
            ),
            trailing: const Icon(Icons.arrow_drop_down),
            onTap: _chooseSchedule,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Экспорт данных'),
            subtitle: const Text('Сохранить копию в файл barber_backup.json'),
            onTap: _exportData,
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Импорт данных'),
            subtitle: const Text('Восстановить записи из barber_backup.json'),
            onTap: _importData,
          ),
        ],
      ),
    );
  }
}
