import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class EditStationScreen extends StatefulWidget {
  const EditStationScreen({Key? key}) : super(key: key);

  @override
  State<EditStationScreen> createState() => _EditStationScreenState();
}

class _EditStationScreenState extends State<EditStationScreen> {
  List<Map<String, dynamic>> _stations = [];
  Map<String, dynamic>? _selected;
  final _ctrl = TextEditingController();
  bool _saving = false;

  final List<String> _allowedPrefixes = [
    'โรงเรียน', 'วัด', 'เต็นท์', 'ศาลา', 'หอประชุม',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = await DatabaseHelper().database;
    final stations = await db.query("polling_station");
    if (!mounted) return;
    setState(() {
      _stations = stations;
      if (_selected != null) {
        final selectedId = (_selected?['station_id'] as num?)?.toInt();
        final match = stations.where(
            (s) => (s['station_id'] as num?)?.toInt() == selectedId);
        _selected = match.isNotEmpty ? match.first : null;
      }
    });
  }

  bool _validatePrefix(String name) =>
      _allowedPrefixes.any((p) => name.startsWith(p));

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_selected == null) return;

    final newName = _ctrl.text.trim();
    if (newName.isEmpty) {
      _showDialog('⚠️ กรุณากรอกชื่อหน่วยเลือกตั้ง');
      return;
    }
    if (!_validatePrefix(newName)) {
      _showDialog('❌ ชื่อต้องขึ้นต้นด้วย:\nโรงเรียน, วัด, เต็นท์, ศาลา, หอประชุม');
      return;
    }

    final db = await DatabaseHelper().database;
    final selectedId = (_selected?['station_id'] as num?)?.toInt();
    if (selectedId == null) return;

    final dup = await db.rawQuery(
      'SELECT * FROM polling_station WHERE station_name=? AND station_id!=?',
      [newName, selectedId],
    );
    if (dup.isNotEmpty) {
      _showDialog('❌ ชื่อซ้ำในระบบ');
      return;
    }

    final countResult = await db.rawQuery(
      'SELECT COUNT(*) as total FROM incident_report WHERE station_id=?',
      [selectedId],
    );
    final count = ((countResult.isNotEmpty
            ? (countResult.first['total'] as num?)?.toInt()
            : 0) ?? 0);

    if (count > 0) {
      final confirmed = await _showConfirmDialog(
          'หน่วยนี้มีประวัติร้องเรียน $count เรื่อง\nยืนยันแก้ไข?');
      if (!confirmed) return;
    }

    setState(() => _saving = true);
    await db.update("polling_station", {"station_name": newName},
        where: "station_id=?", whereArgs: [selectedId]);
    if (!mounted) return;
    setState(() => _saving = false);
    await _load();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('บันทึกสำเร็จ')));
  }

  void _showDialog(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ตกลง')),
        ],
      ),
    );
  }

  Future<bool> _showConfirmDialog(String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('คำเตือน'),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('ยกเลิก')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('ยืนยัน')),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text('แก้ไขหน่วยเลือกตั้ง')),
        body: Column(
          children: [
            Expanded(
              child: ListView.separated(
                itemCount: _stations.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final s = _stations[i];
                  final sId = (s['station_id'] as num?)?.toInt();
                  final selectedId =
                      (_selected?['station_id'] as num?)?.toInt();
                  final isSelected = sId != null && sId == selectedId;

                  return ListTile(
                    selected: isSelected,
                    title: Text(s['station_name'] ?? ''),
                    subtitle: Text(
                        '${s['zone'] ?? ''} | ${s['province'] ?? ''}'),
                    onTap: () {
                      setState(() {
                        _selected = s;
                        _ctrl.text = s['station_name'] ?? '';
                      });
                    },
                  );
                },
              ),
            ),
            if (_selected != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border:
                      Border(top: BorderSide(color: Colors.grey.shade300)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'แก้ไข: ${_selected?['station_name'] ?? ''}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    
                    TextField(
                      controller: _ctrl,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.done,
                      enableSuggestions: false,
                      autocorrect: false,
                      onSubmitted: (_) => _save(),
                      decoration: const InputDecoration(
                        labelText: 'ชื่อหน่วยเลือกตั้ง',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child:
                            Text(_saving ? 'กำลังบันทึก...' : 'บันทึก'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}