import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import '../models/appointment.dart';
import '../models/client.dart';

class BackupService {
  static final BackupService instance = BackupService._();
  BackupService._();

  static const _channel = MethodChannel('com.example.barber_app/backup');

  Future<String> exportJson() async { /* без изменений */ }

  Future<String?> saveBackupToFile() async {
    final json = await exportJson();
    final bytes = Uint8List.fromList(utf8.encode(json));
    try {
      final path = await _channel.invokeMethod<String>('saveToDownloads', {
        'fileName': 'barber_backup.json',
        'bytes': bytes,
      });
      return path;
    } catch (e) {
      return null;
    }
  }

  Future<int> importJson(String jsonStr) async { /* без изменений */ }
}
