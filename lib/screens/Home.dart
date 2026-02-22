//หน้า 1

import 'package:flutter/material.dart';

import '../helpers/app_database.dart';
import '../helpers/app_menu_drawer.dart';

class Homescreen extends StatefulWidget {
  const Homescreen({super.key});

  @override
  State<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends State<Homescreen> {
  bool loading = true;
  int totalOffline = 0;
  List<Map<String, Object?>> topStations = [];
  bool createdNewDb = false;

  @override
  void initState() {
    super.initState();
    loaddashboard();
  }

  Future<void> loaddashboard() async {
    setState(() {
      loading = true;
    });
    final created = await Appdatabase.instance.initializeIfNeeded();
    final total = await Appdatabase.instance.countAllIncidents();
    final top = await Appdatabase.instance.getTop3Stations();
    if (!mounted) {
      return;
    }
    setState(() {
      createdNewDb = created;
      totalOffline = total;
      topStations = top;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const Appmenudrawer(),
      appBar: AppBar(title: const Text('Home')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loaddashboard,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      title: const Text('Offline incidents (All)'),
                      subtitle: Text('$totalOffline Listed'),
                      trailing: createdNewDb
                          ? const Chip(label: Text('สร้าง DB ใหม่'))
                          : const Chip(label: Text('ใช้ DB เดิม')),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Top 3 หน่วยเลือกตั้งที่ถูกร้องเรียนมากที่สุด',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          if (topStations.isEmpty)
                            const Text('ยังไม่มีข้อมูลร้องเรียน')
                          else
                            ...topStations.asMap().entries.map((entry) {
                              final index = entry.key + 1;
                              final item = entry.value;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Text(
                                  '$index) ${item['station_name']} - ${item['total']} เรื่อง',
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
