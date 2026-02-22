import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../helpers/database_helper.dart';

class ReportIncidentScreen extends StatefulWidget {
  const ReportIncidentScreen({Key? key}) : super(key: key);

  @override
  State<ReportIncidentScreen> createState() => _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends State<ReportIncidentScreen> {
  
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  List<Map<String, dynamic>> _stations = [];
  List<Map<String, dynamic>> _types = [];

  int? _stationId;
  int? _typeId;

  File? _image;
  String _imagePath = "";

  String _aiResult = "";
  double _aiConfidence = 0;
  bool _aiProcessed = false;
  bool _saving = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDropdowns();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDropdowns() async {
    try {
      final helper = DatabaseHelper();
      final stations = await helper.getAllStations();
      final types = await helper.getAllViolationTypes();
      if (mounted) {
        setState(() {
          _stations = stations;
          _types = types;
          _stationId = null;
          _typeId = null;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading dropdowns: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked =
        await ImagePicker().pickImage(source: source, imageQuality: 80);
    if (picked != null) {
      setState(() {
        _image = File(picked.path);
        _imagePath = picked.path;
        _aiProcessed = false;
      });
      await _runAI();
    }
  }

  Future<void> _runAI() async {
    final mockResults = [
      {"label": "wallet", "confidence": 0.88},
      {"label": "purse", "confidence": 0.07},
    ];
    final topLabel = mockResults.first['label'] as String;
    final topConfidence = mockResults.first['confidence'] as double;

    String mappedResult = topLabel;
    int? mappedTypeId;

    if (['wallet', 'purse', 'envelope'].any((l) => topLabel.contains(l))) {
      mappedResult = "ซื้อสิทธิ์ขายเสียง";
      mappedTypeId = 1;
    } else if (['minibus', 'cab', 'bus'].any((l) => topLabel.contains(l))) {
      mappedResult = "ขนคนไปลงคะแนน";
      mappedTypeId = 2;
    } else if (['water bottle', 'cup', 'bottle'].any((l) => topLabel.contains(l))) {
      mappedResult = "แจกสิ่งของ";
      mappedTypeId = 3;
    } else if (['people', 'crowd'].any((l) => topLabel.contains(l))) {
      mappedResult = "ขนคนไปลงคะแนน";
      mappedTypeId = 2;
    } else if (['poster', 'banner', 'sign'].any((l) => topLabel.contains(l))) {
      mappedResult = "ทำลายป้ายหาเสียง";
      mappedTypeId = 4;
    }

    if (mounted) {
      setState(() {
        _aiResult = mappedResult;
        _aiConfidence = topConfidence;
        _aiProcessed = true;
        if (mappedTypeId != null) {
          final exists = _types
              .any((t) => (t['type_id'] as num?)?.toInt() == mappedTypeId);
          if (exists) _typeId = mappedTypeId;
        }
      });
    }
  }

  Future<void> _save() async {
    
    FocusScope.of(context).unfocus();

    if (_nameCtrl.text.isEmpty) { _showSnack('กรุณากรอกชื่อผู้แจ้ง'); return; }
    if (_stationId == null) { _showSnack('กรุณาเลือกหน่วยเลือกตั้ง'); return; }
    if (_typeId == null) { _showSnack('กรุณาเลือกประเภทความผิด'); return; }

    setState(() => _saving = true);
    try {
      final db = await DatabaseHelper().database;
      final ts = DateTime.now().toString().substring(0, 19);

      await db.insert("incident_report", {
        "station_id": _stationId,
        "type_id": _typeId,
        "reporter_name": _nameCtrl.text.trim(),
        "description": _descCtrl.text.trim(),
        "evidence_photo": _imagePath.isNotEmpty ? _imagePath : null,
        "timestamp": ts,
        "ai_result": _aiResult.isNotEmpty ? _aiResult : null,
        "ai_confidence": _aiConfidence,
      });

      try {
        final photoValue = _imagePath.startsWith("http")
            ? _imagePath
            : (_imagePath.isNotEmpty ? "OFFLINE_ONLY" : null);
        await FirebaseFirestore.instance.collection("reports").add({
          "station_id": _stationId,
          "type_id": _typeId,
          "reporter_name": _nameCtrl.text.trim(),
          "description": _descCtrl.text.trim(),
          "evidence_photo": photoValue,
          "timestamp": ts,
          "ai_result": _aiResult.isNotEmpty ? _aiResult : null,
          "ai_confidence": _aiConfidence,
        });
      } catch (e) {
        debugPrint("Firebase error: $e");
      }

      setState(() => _saving = false);
      if (mounted) {
        _showSnack('บันทึกสำเร็จ');
        await Future.delayed(const Duration(seconds: 1));
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _saving = false);
      _showSnack('ข้อผิดพลาด: $e');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('แจ้งเหตุด่วน')),
      
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    
                    TextField(
                      controller: _nameCtrl,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.next,
                      // enableSuggestions และ autocorrect ช่วยรองรับ Thai IME
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'ชื่อผู้แจ้ง *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descCtrl,
                      maxLines: 3,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'รายละเอียด',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: _stations.any((s) =>
                              (s['station_id'] as num?)?.toInt() == _stationId)
                          ? _stationId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'หน่วยเลือกตั้ง *',
                        border: OutlineInputBorder(),
                      ),
                      items: _stations
                          .map((e) => DropdownMenuItem<int>(
                                value: (e['station_id'] as num?)?.toInt(),
                                child:
                                    Text(e['station_name']?.toString() ?? ''),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _stationId = v),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: _types.any((t) =>
                              (t['type_id'] as num?)?.toInt() == _typeId)
                          ? _typeId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'ประเภทความผิด *',
                        border: OutlineInputBorder(),
                      ),
                      items: _types
                          .map((e) => DropdownMenuItem<int>(
                                value: (e['type_id'] as num?)?.toInt(),
                                child: Text(e['type_name']?.toString() ?? ''),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _typeId = v),
                    ),
                    const SizedBox(height: 12),
                    if (_image != null)
                      Image.file(_image!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover)
                    else
                      Container(
                        height: 80,
                        width: double.infinity,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.image_outlined,
                            color: Colors.grey),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('กล้อง'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('คลังภาพ'),
                          ),
                        ),
                      ],
                    ),
                    if (_aiProcessed) ...[
                      const SizedBox(height: 8),
                      Text(
                        'AI: $_aiResult  (${(_aiConfidence * 100).toStringAsFixed(1)}%)',
                        style: const TextStyle(color: Colors.green),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_saving ? 'กำลังบันทึก...' : 'บันทึก'),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}