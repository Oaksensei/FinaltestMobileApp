// หน้า 2

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../helpers/app_database.dart';
import '../helpers/app_menu_drawer.dart';
import '../helpers/app_state.dart';
import '../helpers/common_app_bar.dart';
import '../helpers/election_ai_service.dart';
import '../models/ai_result.dart';

class Addincidentreportscreen extends StatefulWidget {
  const Addincidentreportscreen({super.key});

  @override
  State<Addincidentreportscreen> createState() =>
      _AddincidentreportscreenState();
}

class _AddincidentreportscreenState extends State<Addincidentreportscreen> {
  final formKey = GlobalKey<FormState>();
  final reportControl = TextEditingController();
  final desControl = TextEditingController();
  final pick = ImagePicker();

  List<Map<String, Object?>> station = [];
  List<Map<String, Object?>> violation = [];
  int? selectStationId;
  int? selectTypeId;
  String? imagePath;
  String aiResult = 'N/A';
  double aiConfidence = 0.0;
  bool save = false;

  @override
  void initState() {
    super.initState();
    loaddropdown();
  }

  @override
  void dispose() {
    reportControl.dispose();
    desControl.dispose();
    super.dispose();
  }

  Future<void> loaddropdown() async {
    await Appdatabase.instance.initializeIfNeeded();
    final stations = await Appdatabase.instance.getAllStations();
    final violations = await Appdatabase.instance.getAllViolations();
    if (!mounted) {
      return;
    }
    setState(() {
      station = stations;
      violation = violations;
      selectStationId = stations.isNotEmpty
          ? stations.first['station_id'] as int
          : null;
      selectTypeId = violations.isNotEmpty
          ? violations.first['type_id'] as int
          : null;
    });
  }

  Future<void> pickimage(ImageSource source) async {
    final picked = await pick.pickImage(source: source, imageQuality: 80);
    if (picked == null) {
      return;
    }
    setState(() {
      imagePath = picked.path;
    });
    await runAIonimage(picked.path);
  }

  Future<void> runAIonimage(String path) async {
    final Airesult result = await Electionaiservice.instance.analyze(path);
    if (!mounted) {
      return;
    }

    int? newTypeId = selectTypeId;
    if (result.suggestedViolationName != null) {
      final matched = violation.where((item) {
        final typeName = (item['type_name'] as String).toLowerCase();
        return typeName.contains(result.suggestedViolationName!.toLowerCase());
      }).toList();
      if (matched.isNotEmpty) {
        newTypeId = matched.first['type_id'] as int;
      }
    }

    setState(() {
      aiResult = result.label;
      aiConfidence = result.confidence;
      selectTypeId = newTypeId;
    });
  }

  Future<void> saveincident() async {
    if (!formKey.currentState!.validate()) {
      return;
    }
    if (selectStationId == null || selectTypeId == null) {
      showSnack('กรุณาเลือกหน่วยเลือกตั้งและความผิด');
      return;
    }

    setState(() {
      save = true;
    });

    final now = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
    final payload = <String, Object?>{
      'station_id': selectStationId,
      'type_id': selectTypeId,
      'reporter_name': reportControl.text.trim(),
      'description': desControl.text.trim(),
      'evidence_photo': imagePath,
      'timestamp': now,
      'ai_result': aiResult,
      'ai_confidence': aiConfidence,
    };

    try {
      try {
        await Appdatabase.instance.insertIncident(payload);
      } catch (error) {
        if (!mounted) {
          return;
        }
          showSnack('บันทึกออฟไลน์ไม่สำเร็จ: $error');
        return;
      }

      String onlineStatus = 'บันทึกออฟไลน์สำเร็จ';
      if (Appstate.firebaseReady) {
        try {
          final evidenceForCloud = normalizePhoto(imagePath);
          final cloudPayload = Map<String, Object?>.from(payload)
            ..['evidence_photo'] = evidenceForCloud;
          await FirebaseFirestore.instance
              .collection('incident_reports')
              .add(cloudPayload);
          onlineStatus = 'บันทึกสำเร็จ (Offline + Online)';
        } on FirebaseException catch (error) {
          if (error.code == 'permission-denied') {
            onlineStatus = 'บันทึกออฟไลน์สำเร็จ แต่ Online ถูกปฏิเสธสิทธิ์์';
          } else {
            onlineStatus = 'บันทึกออฟไลน์สำเร็จ แต่ Online ไม่สำเร็จ';
          }
        } catch (_) {
          onlineStatus = 'บันทึกออฟไลน์สำเร็จ แต่ Online ไม่สำเร็จ';
        }
      }

      if (!mounted) {
        return;
      }

      showSnack(onlineStatus);
      formKey.currentState!.reset();
      setState(() {
        imagePath = null;
        aiResult = 'N/A';
        aiConfidence = 0.0;
      });
    } finally {
      if (mounted) {
        setState(() {
          save = false;
        });
      }
    }
  }

  Object? normalizePhoto(String? source) {
    if (source == null || source.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(source);
    final isHttp =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    return isHttp ? source : 'OFFLINE_ONLY';
  }

  void showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const Appmenudrawer(),
      appBar: commonAppBar(context, 'Report'),
      body: station.isEmpty || violation.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: reportControl,
                      decoration: const InputDecoration(
                        labelText: 'ชื่อผู้แจ้ง',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'กรุณากรอกชื่อผู้แจ้ง';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: desControl,
                      decoration: const InputDecoration(
                        labelText: 'รายละเอียดเหตุการณ์',
                      ),
                      minLines: 2,
                      maxLines: 4,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'กรุณากรอกรายละเอียด';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      key: ValueKey('station_$selectStationId'),
                      initialValue: selectStationId,
                      items: station
                          .map(
                            (item) => DropdownMenuItem<int>(
                              value: item['station_id'] as int,
                              child: Text(item['station_name'] as String),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectStationId = value;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'หน่วยเลือกตั้ง',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      key: ValueKey('type_$selectTypeId'),
                      initialValue: selectTypeId,
                      items: violation
                          .map(
                            (item) => DropdownMenuItem<int>(
                              value: item['type_id'] as int,
                              child: Text(item['type_name'] as String),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectTypeId = value;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'ประเภทความผิด',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => pickimage(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera),
                          label: const Text('กล้อง'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () => pickimage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library),
                          label: const Text('คลังภาพ'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      height: 180,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: imagePath == null
                          ? const Center(child: Text('ยังไม่ได้เลือกรูปภาพ'))
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(imagePath!),
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        title: Text('ผลการตรวจสอบ: $aiResult'),
                        subtitle: Text(
                          'ความมั่นใจ: ${(aiConfidence * 100).toStringAsFixed(2)}%',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: save ? null : saveincident,
                        child: save
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('บันทึก (Offline + Online)'),
                      ),
                    ),
                    if (!Appstate.firebaseReady)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Firebase ยังไม่พร้อม: แอปจะบันทึกออฟไลน์ให้ก่อน',
                          style: TextStyle(color: Colors.orange),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
