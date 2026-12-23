import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../db/database_helper.dart';
import '../models/appointment.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DatabaseHelper.instance.getAppointmentsForDay(_selectedDay);
    final days = await DatabaseHelper.instance.getDaysWithAppointments();
    setState(() {
      _appts = list;
      _daysWithAppts = days;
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
            calendarFormat: CalendarFormat.month,
            eventLoader: (day) {
              final d = DateTime(day.year, day.month, day.day);
              return _daysWithAppts.contains(d) ? [true] : [];
            },
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focusedDay) {
                final d = DateTime(day.year, day.month, day.day);
                final hasAppt = _daysWithAppts.contains(d);
                return Container(
                  margin: const EdgeInsets.all(4),
                  alignment: Alignment.center,
                  decoration: hasAppt
                      ? BoxDecoration(
                          color: Colors.brown.withOpacity(0.25),
                          shape: BoxShape.circle,
                        )
                      : null,
                  child: Text(
                    '${day.day}',
                    style: TextStyle(
                      color: hasAppt ? Colors.brown.shade800 : null,
                      fontWeight: hasAppt ? FontWeight.bold : null,
                    ),
                  ),
                );
              },
              todayBuilder: (context, day, focusedDay) {
                final d = DateTime(day.year, day.month, day.day);
                final hasAppt = _daysWithAppts.contains(d);
                return Container(
                  margin: const EdgeInsets.all(4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hasAppt
                        ? Colors.brown.withOpacity(0.4)
                        : Colors.brown.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${day.day}',
                    style: const TextStyle(
                        color: Colors.brown, fontWeight: FontWeight.bold),
                  ),
                );
              },
              selectedBuilder: (context, day, focusedDay) {
                final d = DateTime(day.year, day.month, day.day);
                final hasAppt = _daysWithAppts.contains(d);
                return Container(
                  margin: const EdgeInsets.all(4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hasAppt ? Colors.brown : Colors.brown.shade300,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${day.day}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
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
                          leading: CircleAvatar(child: Text(df.format(a.start))),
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
