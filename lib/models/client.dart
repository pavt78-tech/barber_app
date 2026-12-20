class Client {
  final int? id;
  final String name;
  final String phone;

  Client({this.id, required this.name, this.phone = ''});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
      };

  factory Client.fromMap(Map<String, dynamic> m) => Client(
        id: m['id'],
        name: m['name'],
        phone: m['phone'] ?? '',
      );
}
