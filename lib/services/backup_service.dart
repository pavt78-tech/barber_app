import 'dart:convert';
import 'dart:typed_data';
import 'package:better_download_saver/better_download_saver.dart';
import '../db/database_helper.dart';
import '../models/appointment.dart';
import '../models/client.dart';

class BackupService {
  static final BackupService instance = BackupService._();
  BackupService._();

  Future<String> exportJson() async {
    final appts = await DatabaseHelper.instance.getAllAppointments();
    final clients = await DatabaseHelper.instance.getClients();
    final data = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'appointments': appts
          .map((a) => {
                'client_name': a.clientName,
                'client_phone': a.clientPhone,
                'start': a.start.millisecondsSinceEpoch,
                'note': a.note,
                'canceled': a.canceled,
              })
          .toList(),
      'clients': clients
          .map((c) => {
                'name': c.name,
                'phone': c.phone,
              })
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Сохраняет JSON в публичную папку Download через MediaStore.
  /// Возвращает путь к сохранённому файлу (или null, если не удалось).
  Future<String?> saveBackupToFile() async {
    final json = await exportJson();
    final bytes = Uint8List.fromList(utf8.encode(json));

    final saver = BetterDownloadSaver();
    final savedPath = await saver.saveToDownloads(
      fileName: 'barber_backup.json',
      bytes: bytes,
      mimeType: 'application/json',
    );
    return savedPath;
  }

  /// Импорт из JSON-строки. Возвращает количество восстановленных записей.
  Future<int> importJson(String jsonStr) async {
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;
    final appts = (data['appointments'] as List?) ?? [];
    final clients = (data['clients'] as List?) ?? [];

    await DatabaseHelper.instance.clearAppointments();
    await DatabaseHelper.instance.clearClients();

    for (final c in clients) {
      await DatabaseHelper.instance.insertClient(
        Client(
          name: c['name'] ?? '',
          phone: c['phone'] ?? '',
        ),
      );
    }

    for (final a in appts) {
      await DatabaseHelper.instance.insertAppointment(
        Appointment(
          clientName: a['client_name'] ?? '',
          clientPhone: a['client_phone'] ?? '',
          start: DateTime.fromMillisecondsSinceEpoch(a['start']),
          note: a['note'] ?? '',
          canceled: a['canceled'] == true || a['canceled'] == 1,
        ),
      );
    }

    return appts.length;
  }
}
