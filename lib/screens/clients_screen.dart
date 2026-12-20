import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/client.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});
  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  List<Client> _clients = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
  final list = await DatabaseHelper.instance.getClients();
  setState(() => _clients = list);
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Клиенты')),
      body: _clients.isEmpty
          ? const Center(child: Text('Пока пусто'))
          : ListView.builder(
              itemCount: _clients.length,
              itemBuilder: (_, i) => ListTile(
                leading: const Icon(Icons.person),
                title: Text(_clients[i].name),
                subtitle: Text(_clients[i].phone),
              ),
            ),
    );
  }
}
