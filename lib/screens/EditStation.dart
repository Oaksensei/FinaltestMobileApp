// หน้า 3

import 'package:flutter/material.dart';

import '../helpers/app_database.dart';
import '../helpers/app_menu_drawer.dart';
import '../helpers/common_app_bar.dart';

class Addpollingstationscreen extends StatefulWidget {
  const Addpollingstationscreen({super.key});

  @override
  State<Addpollingstationscreen> createState() => _AddpollingstationscreenState();
}

class _AddpollingstationscreenState extends State<Addpollingstationscreen> {
  final TextEditingController nameControl = TextEditingController();
  final TextEditingController zoneControl = TextEditingController();
  final TextEditingController provinceControl = TextEditingController();
  final List<String> allowPrefix = ['โรงเรียน', 'วัด', 'เต็นท์', 'ศาลา', 'หอประชุม'];

  List<Map<String, Object?>> stations = [];
  int? selectedStationId;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadstations();
  }

  @override
  void dispose() {
    nameControl.dispose();
    zoneControl.dispose();
    provinceControl.dispose();
    super.dispose();
  }

  Future<void> loadstations() async {
    await Appdatabase.instance.initializeIfNeeded();
    final rows = await Appdatabase.instance.getAllStations();
    if (!mounted) {
      return;
    }
    setState(() {
      stations = rows;
      loading = false;
    });
  }

  void selectstation(Map<String, Object?> station) {
    setState(() {
      selectedStationId = station['station_id'] as int;
      nameControl.text = station['station_name'] as String;
      zoneControl.text = station['zone'] as String? ?? '';
      provinceControl.text = station['province'] as String? ?? '';
    });
  }

  Future<void> saveedit() async {
    final stationId = selectedStationId;
    if (stationId == null) {
      showdialog('ยังไม่ได้เลือกหน่วย', 'กรุณาเลือกหน่วยจากรายการก่อนแก้ไข');
      return;
    }

    final newName = nameControl.text.trim();
    final validPrefix = allowPrefix.any((prefix) => newName.startsWith(prefix));
    if (!validPrefix) {
      showdialog(
        'รูปแบบชื่อไม่ถูกต้อง',
        'ชื่อหน่วยต้องขึ้นต้นด้วย: ${allowPrefix.join(', ')}',
      );
      return;
    }

    final isDuplicate = await Appdatabase.instance.isDuplicateStationName(newName, stationId);
    if (isDuplicate) {
      showdialog('ชื่อซ้ำ', 'ชื่อหน่วยที่แก้ไขซ้ำกับหน่วยอื่นในระบบ');
      return;
    }

    final complaintCount = await Appdatabase.instance.countIncidentsByStation(stationId);
    if (complaintCount > 0) {
      if (!mounted) {
        return;
      }
      final confirm = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('ยืนยันการแก้ไข'),
              content: Text(
                'หน่วยนี้มีประวัติร้องเรียน $complaintCount เรื่อง ยืนยันการแก้ไขข้อมูลหรือไม่?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('ยกเลิก'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('ยืนยัน'),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirm) {
        return;
      }
    }

    await Appdatabase.instance.updateStation(
      stationId: stationId,
      stationName: newName,
      zone: zoneControl.text.trim(),
      province: provinceControl.text.trim(),
    );

    await loadstations();
    if (!mounted) {
      return;
    }
    final updated = stations.where((s) => s['station_id'] == stationId).toList();
    if (updated.isNotEmpty) {
      selectstation(updated.first);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('บันทึกการแก้ไขเรียบร้อย')),
    );
  }

  void showdialog(String title, String content) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ตกลง'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const Appmenudrawer(),
      appBar: commonAppBar(context, 'Edit Station'),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                Expanded(
                  child: Card(
                    margin: const EdgeInsets.all(12),
                    child: ListView.builder(
                      itemCount: stations.length,
                      itemBuilder: (context, index) {
                        final station = stations[index];
                        final stationId = station['station_id'] as int;
                        final selected = stationId == selectedStationId;
                        return ListTile(
                          selected: selected,
                          title: Text(station['station_name'] as String),
                          subtitle: Text('${station['zone']} - ${station['province']}'),
                          onTap: () => selectstation(station),
                        );
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        TextField(
                          controller: nameControl,
                          decoration: const InputDecoration(labelText: 'station_name'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: zoneControl,
                          decoration: const InputDecoration(labelText: 'zone'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: provinceControl,
                          decoration: const InputDecoration(labelText: 'province'),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: saveedit,
                            child: const Text('บันทึกการแก้ไข'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
