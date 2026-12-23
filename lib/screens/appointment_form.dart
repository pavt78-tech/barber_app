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
  final _noteCtrl = TextEditingController();
  final _speech = SpeechToText();

  TimeOfDay? _time;
  String? _activeField; // 'name' | 'note' | null
  bool _speechReady = false;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final a = widget.existing!;
      _nameCtrl.text = a.clientName;
      _noteCtrl.text = a.note;
      _time = TimeOfDay(hour: a.start.hour, minute: a.start.minute);
    }
  }

  Future<bool> _ensureSpeech() async {
    if (_speechReady) return true;
    _speechReady = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _activeField = null);
        }
      },
      onError: (err) {
        if (mounted) setState(() => _activeField = null);
      },
    );
    return _speechReady;
  }

  Future<void> _toggleVoice(String field) async {
    if (_activeField == field) {
      await _speech.stop();
      if (mounted) setState(() => _activeField = null);
      return;
    }

    final ok = await _ensureSpeech();
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Голосовой ввод недоступен')),
        );
      }
      return;
    }

    setState(() => _activeField = field);

    final ctrl = field == 'name' ? _nameCtrl : _noteCtrl;
    final baseText = ctrl.text;

    await _speech.listen(
      localeId: 'ru-RU',
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (r) {
        if (!mounted) return;
        final spoken = r.recognizedWords;
        ctrl.text = baseText.isEmpty ? spoken : '$baseText $spoken';
        ctrl.selection =
            TextSelection.collapsed(offset: ctrl.text.length);
      },
    );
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
      widget.day.year,
      widget.day.month,
      widget.day.day,
      _time!.hour,
      _time!.minute,
    );

    final appt = Appointment(
      id: widget.existing?.id,
      clientName: _nameCtrl.text.trim(),
      clientPhone: widget.existing?.clientPhone ?? '',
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
  void dispose() {
    _speech.stop();
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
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
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Имя клиента',
              suffixIcon: IconButton(
                icon: Icon(
                  _activeField == 'name' ? Icons.stop : Icons.mic,
                ),
                onPressed: () => _toggleVoice('name'),
              ),
            ),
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
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Заметка',
              suffixIcon: IconButton(
                icon: Icon(
                  _activeField == 'note' ? Icons.stop : Icons.mic,
                ),
                onPressed: () => _toggleVoice('note'),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('Сохранить')),
        ],
      ),
    );
  }
}
