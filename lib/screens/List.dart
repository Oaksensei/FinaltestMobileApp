//ห้น้า 4

import 'dart:io';

import 'package:flutter/material.dart';

import '../helpers/app_database.dart';
import '../helpers/app_menu_drawer.dart';
import '../helpers/common_app_bar.dart';

class Incidentlistscreen extends StatefulWidget {
  const Incidentlistscreen({super.key});

  @override
  State<Incidentlistscreen> createState() => _IncidentlistscreenState();
}

class _IncidentlistscreenState extends State<Incidentlistscreen> {
  bool loading = true;
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    loadrows();
  }

  Future<void> loadrows() async {
    await Appdatabase.instance.initializeIfNeeded();
    final dbRows = await Appdatabase.instance.getIncidentListWithJoins();
    final mutableRows = dbRows
        .map<Map<String, Object?>>((row) => Map<String, Object?>.from(row))
        .toList();
    if (!mounted) {
      return;
    }
    setState(() {
      rows = mutableRows;
      loading = false;
    });
  }

  Future<void> deleterow(int reportId) async {
    final confirm = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('ยืนยันการลบ'),
            content: const Text('คุณแน่ใจหรือไม่ว่าต้องการลบรายการนี้?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('ยกเลิก'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('ลบ'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm) {
      return;
    }

    final removeIndex = rows.indexWhere((row) {
      final value = row['report_id'];
      if (value is num) {
        return value.toInt() == reportId;
      }
      return value?.toString() == reportId.toString();
    });
    if (removeIndex < 0) {
      return;
    }

    final removedRow = rows[removeIndex];
    setState(() {
      rows.removeAt(removeIndex);
    });

    try {
      await Appdatabase.instance.deleteIncident(reportId);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        final rollbackIndex = removeIndex.clamp(0, rows.length);
        rows.insert(rollbackIndex, removedRow);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ลบไม่สำเร็จ: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const Appmenudrawer(),
      appBar: commonAppBar(context, 'List'),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : rows.isEmpty
              ? const Center(child: Text('No records found'))
              : ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    final reportId = (row['report_id'] as num).toInt();
                    final photoPath = row['evidence_photo'] as String?;
                    return ListTile(
                      key: ValueKey(reportId),
                      leading: thumbnail(photoPath),
                      title: Text('${row['station_name']} • ${row['type_name']}'),
                      subtitle: Text('${row['reporter_name']}\n${row['description']}'),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => deleterow(reportId),
                      ),
                    );
                  },
                ),
    );
  }

  Widget thumbnail(String? photoPath) {
    if (photoPath == null || photoPath.isEmpty || photoPath == 'OFFLINE_ONLY') {
      return const CircleAvatar(child: Icon(Icons.image_not_supported));
    }
    final uri = Uri.tryParse(photoPath);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return const CircleAvatar(child: Icon(Icons.link));
    }
    final file = File(photoPath);
    if (file.existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.file(file, width: 56, height: 56, fit: BoxFit.cover),
      );
    }
    return const CircleAvatar(child: Icon(Icons.broken_image));
  }
}
