import 'dart:io';
import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class IncidentListScreen extends StatefulWidget {
  const IncidentListScreen({Key? key}) : super(key: key);

  @override
  State<IncidentListScreen> createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends State<IncidentListScreen> {
  List<Map<String, dynamic>> _data = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() => _loading = true);

      final rows = await DatabaseHelper().getAllIncidents();

      if (mounted) {
        setState(() {
          // ✅ แก้ตรงนี้: ทำให้เป็น mutable list
          _data = List<Map<String, dynamic>>.from(rows);
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading incidents: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(int reportId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: const Text(
            'คุณแน่ใจหรือว่าต้องการลบรายการนี้?\nไม่สามารถกู้คืนได้'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'ลบ',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final db = await DatabaseHelper().database;

      await db.delete(
        "incident_report",
        where: "report_id=?",
        whereArgs: [reportId],
      );

      if (mounted) {
        // ✅ ลบออกจาก List ทันที (ไม่ต้อง reload ทั้งหน้า)
        setState(() {
          _data.removeWhere(
              (e) => int.parse(e['report_id'].toString()) == reportId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ลบรายการสำเร็จ')),
        );
      }
    } catch (e) {
      debugPrint('Error deleting: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('รายการแจ้งเหตุ (${_data.length})'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _data.isEmpty
              ? const Center(
                  child: Text(
                    'ไม่มีรายการแจ้งเหตุ',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.separated(
                  itemCount: _data.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final item = _data[i];
                    final photoPath = item['evidence_photo'] as String?;
                    final reportId =
                        int.parse(item['report_id'].toString());
                    final severity =
                        item['severity'] as String? ?? '';

                    return ListTile(
                      leading: (photoPath != null &&
                              photoPath.isNotEmpty &&
                              photoPath != "OFFLINE_ONLY" &&
                              File(photoPath).existsSync())
                          ? Image.file(
                              File(photoPath),
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            )
                          : const Icon(
                              Icons.image_not_supported_outlined,
                              color: Colors.grey,
                            ),
                      title: Text(
                        item['station_name'] ?? '-',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item['type_name'] ?? '-'}  [$severity]',
                            style:
                                const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'โดย: ${item['reporter_name'] ?? '-'}',
                            style:
                                const TextStyle(fontSize: 12),
                          ),
                          Text(
                            item['timestamp'] ?? '-',
                            style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey),
                          ),
                        ],
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        tooltip: 'ลบรายการ',
                        onPressed: () => _delete(reportId),
                      ),
                    );
                  },
                ),
    );
  }
}