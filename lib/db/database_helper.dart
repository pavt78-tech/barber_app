import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/appointment.dart';
import '../models/client.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final path = join(await getDatabasesPath(), 'barber.db');
    _db = await openDatabase(path, version: 1, onCreate: _onCreate);
    return _db!;
  }

  Future<void> _onCreate(Database db, int v) async {
    await db.execute('''
      CREATE TABLE clients(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE appointments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_name TEXT NOT NULL,
        client_phone TEXT,
        start INTEGER NOT NULL,
        note TEXT,
        canceled INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  // ---------- Клиенты ----------

  Future<List<Client>> getClients() async {
    final d = await db;
    final rows = await d.query('clients', orderBy: 'name');
    return rows.map((e) => Client.fromMap(e)).toList();
  }

  Future<int> insertClient(Client c) async {
    final d = await db;
    return d.insert('clients', c.toMap());
  }

  Future<void> clearClients() async {
    final d = await db;
    await d.delete('clients');
  }

  // ---------- Записи ----------

  Future<List<Appointment>> getAppointmentsForDay(DateTime day) async {
    final d = await db;
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final rows = await d.query(
      'appointments',
      where: 'start >= ? AND start < ? AND canceled = 0',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'start',
    );
    return rows.map((e) => Appointment.fromMap(e)).toList();
  }

  /// Все даты (без времени), на которые есть активные записи.
  Future<Set<DateTime>> getDaysWithAppointments() async {
    final d = await db;
    final rows = await d.query(
      'appointments',
      columns: ['start'],
      where: 'canceled = 0',
    );
    final result = <DateTime>{};
    for (final row in rows) {
      final dt = DateTime.fromMillisecondsSinceEpoch(row['start'] as int);
      result.add(DateTime(dt.year, dt.month, dt.day));
    }
    return result;
  }

  Future<List<Appointment>> getAllAppointments() async {
    final d = await db;
    final rows = await d.query('appointments', orderBy: 'start');
    return rows.map((e) => Appointment.fromMap(e)).toList();
  }

  Future<int> insertAppointment(Appointment a) async {
    final d = await db;
    return d.insert('appointments', a.toMap());
  }

  Future<void> updateAppointment(Appointment a) async {
    final d = await db;
    await d.update('appointments', a.toMap(), where: 'id=?', whereArgs: [a.id]);
  }

  Future<void> cancelAppointment(int id) async {
    final d = await db;
    await d.update('appointments', {'canceled': 1}, where: 'id=?', whereArgs: [id]);
  }

  Future<void> clearAppointments() async {
    final d = await db;
    await d.delete('appointments');
  }
}
