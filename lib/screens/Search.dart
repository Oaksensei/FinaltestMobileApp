//ห้นา 5

import 'package:flutter/material.dart';

import '../helpers/app_database.dart';
import '../helpers/app_menu_drawer.dart';
import '../helpers/common_app_bar.dart';

class Searchfilterincidentscreen extends StatefulWidget {
  const Searchfilterincidentscreen({super.key});

  @override
  State<Searchfilterincidentscreen> createState() => _SearchfilterincidentscreenState();
}

class _SearchfilterincidentscreenState extends State<Searchfilterincidentscreen> {
  final TextEditingController searchControl = TextEditingController();
  final List<String> severityOptions = ['All', 'High', 'Medium', 'Low'];

  String selectedSeverity = 'All';
  List<Map<String, Object?>> rows = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    searchdata();
  }

  @override
  void dispose() {
    searchControl.dispose();
    super.dispose();
  }

  Future<void> searchdata() async {
    await Appdatabase.instance.initializeIfNeeded();
    final keyword = searchControl.text.trim();
    final severity = selectedSeverity == 'All' ? null : selectedSeverity;
    final rows = await Appdatabase.instance.searchIncidents(keyword: keyword, severity: severity);
    if (!mounted) {
      return;
    }
    setState(() {
      this.rows = rows;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const Appmenudrawer(),
      appBar: commonAppBar(context, 'Search'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchControl,
                    decoration: const InputDecoration(
                      labelText: 'ค้นหาชื่อผู้แจ้ง/รายละเอียด',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (_) => searchdata(),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('severity_$selectedSeverity'),
                    initialValue: selectedSeverity,
                    items: severityOptions
                        .map((value) => DropdownMenuItem<String>(value: value, child: Text(value)))
                        .toList(),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        selectedSeverity = value;
                      });
                      searchdata();
                    },
                    decoration: const InputDecoration(labelText: 'Severity'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : rows.isEmpty
                    ? const Center(child: Text('No records found'))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          return ListTile(
                            title: Text('${row['reporter_name']} • ${row['severity']}'),
                            subtitle: Text(
                              '${row['description']}\n${row['station_name']} • ${row['type_name']}',
                            ),
                            isThreeLine: true,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
