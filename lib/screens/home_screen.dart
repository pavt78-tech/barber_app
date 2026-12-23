import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../db/database_helper.dart';
import '../models/appointment.dart';
import '../services/schedule_service.dart';
import 'appointment_form.dart';
import 'clients_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  List<Appointment> _appts = [];
  Set<DateTime> _daysWithAppts = {};
  Set<DateTime> _workDays = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DatabaseHelper.instance.getAppointmentsForDay(_selectedDay);
    final days = await DatabaseHelper.instance.getDaysWithAppointments();

    final first = DateTime(_focusedDay.year, _focusedDay.month, 1)
        .subtract(const Duration(days: 10));
    final last = DateTime(_focusedDay.year, _focusedDay.month + 1, 0)
        .add(const Duration(days: 10));
    final workDays = await ScheduleService.instance.getWorkDays(first, last);

    setState(() {
      _appts = list;
      _daysWithAppts = days;
      _workDays = workDays;
    });
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('HH:mm');
    final dateFmt = DateFormat('d MMMM, EEEE', 'ru_RU');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Записи'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()));
              _load();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2100, 1, 1),
            focusedDay: _focusedDay,
            selectedDayPredicate: (d) => isSameDay(d, _selectedDay),
            locale: 'ru_RU',
            onDaySelected: (selected, focused) {
              setState(() {
                _selectedDay = selected;
                _focusedDay = focused;
              });
              _load();
            },
            onPageChanged: (focused) {
              setState(() => _focusedDay = focused);
              _load();
            },
            calendarFormat: CalendarFormat.month,
            rowHeight: 44,
            daysOfWeekHeight: 28,
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: const TextStyle(fontSize: 12, color: Colors.black87),
              weekendStyle: const TextStyle(fontSize: 12, color: Colors.redAccent),
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            eventLoader: (day) {
              final d = DateTime(day.year, day.month, day.day);
              return _daysWithAppts.contains(d) ? [true] : [];
            },
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focusedDay) {
                final d = DateTime(day.year, day.month, day.day);
                final hasAppt = _daysWithAppts.contains(d);
                final isWork = _workDays.contains(d);

                Color? circleColor;
                Color? textColor;
                if (isWork) {
                  circleColor = Colors.pink.shade100;
                  textColor = Colors.pink.shade900;
                } else if (hasAppt) {
                  circleColor = Colors.lightBlue.shade100;
                  textColor = Colors.lightBlue.shade900;
                }

                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: circleColor != null
                          ? BoxDecoration(
                              color: circleColor,
                              shape: BoxShape.circle,
                            )
                          : null,
                      child: Text(
                        '${day.day}',
                        style: TextStyle(
                          fontSize: 14,
                          color: textColor,
                          fontWeight: (isWork || hasAppt)
                              ? FontWeight.w600
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (hasAppt)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.lightBlue.shade700,
                          shape: BoxShape.circle,
                        ),
                      )
                    else
                      const SizedBox(height: 5),
                  ],
                );
              },
              todayBuilder: (context, day, focusedDay) {
                final d = DateTime(day.year, day.month, day.day);
                final hasAppt = _daysWithAppts.contains(d);
                final isWork = _workDays.contains(d);

                Color circleColor;
                Color textColor;
                if (isWork) {
                  circleColor = Colors.pink.shade100;
                  textColor = Colors.pink.shade900;
                } else if (hasAppt) {
                  circleColor = Colors.lightBlue.shade100;
                  textColor = Colors.lightBlue.shade900;
                } else {
                  circleColor = Colors.brown.withOpacity(0.15);
                  textColor = Colors.brown;
                }

                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: circleColor,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${day.day}',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (hasAppt)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.lightBlue.shade700,
                          shape: BoxShape.circle,
                        ),
                      )
                    else
                      const SizedBox(height: 5),
                  ],
                );
              },
              selectedBuilder: (context, day, focusedDay) {
                final d = DateTime(day.year, day.month, day.day);
                final hasAppt = _daysWithAppts.contains(d);
                final isWork = _workDays.contains(d);

                Color circleColor;
                if (isWork) {
                  circleColor = Colors.pink.shade400;
                } else if (hasAppt) {
                  circleColor = Colors.lightBlue.shade700;
                } else {
                  circleColor = Colors.brown;
                }

                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: circleColor,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${day.day}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (hasAppt)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.lightBlue.shade700,
                          shape: BoxShape.circle,
                        ),
                      )
                    else
                      const SizedBox(height: 5),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              dateFmt.format(_selectedDay),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: _appts.isEmpty
                ? const Center(child: Text('Записей нет'))
                : ListView.builder(
                    itemCount: _appts.length,
                    itemBuilder: (_, i) {
                      final a = _appts[i];
                      return Dismissible(
                        key: ValueKey(a.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.cancel, color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          return await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Отменить запись?'),
                                  content: Text(
                                      '${df.format(a.start)} — ${a.clientName}'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: const Text('Нет'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      child: const Text('Да'),
                                    ),
                                  ],
                                ),
                              ) ??
                              false;
                        },
                        onDismissed: (_) async {
                          await DatabaseHelper.instance.cancelAppointment(a.id!);
                          _load();
                        },
                        child: ListTile(
                          leading: Container(
                            width: 52,
                            height: 52,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Colors.brown,
                              shape: BoxShape.circle,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Text(
                                  df.format(a.start),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          title: Text(a.clientName),
                          subtitle: a.note.isEmpty ? null : Text(a.note),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AppointmentForm(
                                  day: _selectedDay,
                                  existing: a,
                                ),
                              ),
                            );
                            _load();
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AppointmentForm(day: _selectedDay),
            ),
          );
          _load();
        },
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        destinations: const [
          NavigationDestination(icon: Icon(Icons.calendar_today), label: 'Записи'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Клиенты'),
        ],
        onDestinationSelected: (i) {
          if (i == 1) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ClientsScreen()));
          }
        },
        selectedIndex: 0,
      ),
    );
  }
}
