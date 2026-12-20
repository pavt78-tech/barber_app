import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../db/database_helper.dart';
import '../models/appointment.dart';
import '../models/client.dart';

class AppointmentForm extends StatefulWidget {
  final DateTime day;
  final Appointment? existing;
  const AppointmentForm({super.key, required this.day, this.existing});

  @override
  State<AppointmentForm> createState() => _AppointmentFormState();
}

class _AppointmentFormState extends State<AppointmentForm> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _speech = SpeechToText();

  TimeOfDay? _time;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final a = widget.existing!;
      _nameCtrl.text = a.clientName;
      _phoneCtrl.text = a.clientPhone;
      _noteCtrl.text = a.note;
      _time = TimeOfDay(hour: a.start.hour, minute: a.start.minute);
    }
  }

  Future<void> _voiceInput() async {
    if (!await _speech.initialize()) return;
    setState(() => _listening = true);
    await _speech.listen(
      localeId: 'ru_RU',
      onResult: (r) => _nameCtrl.text = r.recognizedWords,
    );
  }

  Future<void> _stopVoice() async {
    await _speech.stop();
    setState(() => _listening = false);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (t != null) setState(() => _time = t);
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполни имя и время')),
      );
      return;
    }
    final start = DateTime(
      widget.day.year, widget.day.month, widget.day.day,
      _time!.hour, _time!.minute,
    );
    final appt = Appointment(
      id: widget.existing?.id,
      clientName: _nameCtrl.text.trim(),
      clientPhone: _phoneCtrl.text.trim(),
      start: start,
      note: _noteCtrl.text.trim(),
    );

    final clients = await DatabaseHelper.instance.getClients();
    final exists = clients.any(
      (c) => c.name.toLowerCase() == appt.clientName.toLowerCase(),
    );
    if (!exists) {
      await DatabaseHelper.instance.insertClient(
        Client(name: appt.clientName, phone: appt.clientPhone),
      );
    }

    if (widget.existing == null) {
      await DatabaseHelper.instance.insertAppointment(appt);
    } else {
      await DatabaseHelper.instance.updateAppointment(appt);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('d MMMM', 'ru_RU');
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Новая запись' : 'Редактировать'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(df.format(widget.day), style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: 'Имя клиента',
              suffixIcon: IconButton(
                icon: Icon(_listening ? Icons.stop : Icons.mic),
                onPressed: _listening ? _stopVoice : _voiceInput,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Телефон'),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Время начала'),
            trailing: Text(
              _time == null
                  ? 'выбрать'
                  : '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 18),
            ),
            onTap: _pickTime,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(labelText: 'Заметка'),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('Сохранить')),
        ],
      ),
    );
  }
}
