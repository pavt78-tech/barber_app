import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Локаль и даты нужны сразу — без них календарь не отрисуется
  await initializeDateFormatting('ru_RU', null);

  // Запускаем приложение сразу, не дожидаясь уведомлений
  runApp(const BarberApp());

  // Инициализация уведомлений — в фоне, но ДО первого refreshDebug
  Future(() async {
    await NotificationService.instance.init();
    await NotificationService.instance.scheduleDaily();
  });
}

class BarberApp extends StatelessWidget {
  const BarberApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Барбер',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
