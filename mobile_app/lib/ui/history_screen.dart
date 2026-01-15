import 'package:flutter/material.dart';
import 'package:traffic_violation_system/database/violation_db.dart';
import 'dart:io';
import 'package:intl/intl.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Violation> _violations = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final list = await ViolationDatabase.getAllViolations(); 
    setState(() {
      _violations = list;
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Evidence History")),
      body: _violations.isEmpty
          ? const Center(child: Text("No violations recorded yet."))
          : ListView.builder(
              itemCount: _violations.length,
              itemBuilder: (context, index) {
                final v = _violations[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: ListTile(
                    leading: v.imagePath.isNotEmpty
                        ? Image.file(File(v.imagePath), width: 50, height: 50, fit: BoxFit.cover)
                        : const Icon(Icons.broken_image),
                    title: Text(v.type),
                    subtitle: Text(DateFormat('yyyy-MM-dd HH:mm:ss').format(v.timestamp)),
                    trailing: v.isSynced
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : const Icon(Icons.cloud_off, color: Colors.orange),
                  ),
                );
              },
            ),
    );
  }
}
