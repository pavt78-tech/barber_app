class Appointment {
  final int? id;
  final String clientName;
  final String clientPhone;
  final DateTime start;
  final String note;
  final bool canceled;

  Appointment({
    this.id,
    required this.clientName,
    this.clientPhone = '',
    required this.start,
    this.note = '',
    this.canceled = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'client_name': clientName,
        'client_phone': clientPhone,
        'start': start.millisecondsSinceEpoch,
        'note': note,
        'canceled': canceled ? 1 : 0,
      };

  factory Appointment.fromMap(Map<String, dynamic> m) => Appointment(
        id: m['id'],
        clientName: m['client_name'],
        clientPhone: m['client_phone'] ?? '',
        start: DateTime.fromMillisecondsSinceEpoch(m['start']),
        note: m['note'] ?? '',
        canceled: m['canceled'] == 1,
      );
}
