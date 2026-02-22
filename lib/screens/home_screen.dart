import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _totalReports = 0;
  List<Map<String, dynamic>> _top3 = [];
  bool _loading = true;
  bool _dbCreated = false;
  bool _dbExists = false;

  @override
  void initState() {
    super.initState();
    _initializeAndLoad();
  }

  /// ✅ ฟังก์ชันเริ่มต้น: ตรวจสอบ + สร้าง DB ถ้ายังไม่มี
  Future<void> _initializeAndLoad() async {
    setState(() {
      _loading = true;
      _dbCreated = false;
    });

    final helper = DatabaseHelper();

    // [1] ตรวจสอบว่าไฟล์ DB มีอยู่หรือไม่
    final exists = await helper.databaseExists();
    _dbExists = exists;
    debugPrint('DB file exists: $exists');

    // [2] ถ้าไม่มี → สร้างใหม่ (onCreate จะ insert seed data ให้เอง)
    if (!exists) {
      await helper.database;
      _dbCreated = true;
      debugPrint('New database created with seed data');
    }

    // [3] โหลดข้อมูล Dashboard
    await _loadDashboardData();

    if (mounted) {
      setState(() => _loading = false);
    }

    // [4] แสดง SnackBar ถ้าเพิ่งสร้าง DB ใหม่
    if (_dbCreated && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('สร้างฐานข้อมูลใหม่พร้อมข้อมูลตัวอย่างเรียบร้อย'),
          ),
        );
      });
    }
  }

  /// โหลดข้อมูลสรุป Dashboard
  Future<void> _loadDashboardData() async {
    final helper = DatabaseHelper();

    _totalReports = await helper.countReports();
    _top3 = List<Map<String, dynamic>>.from(await helper.top3());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Election Watch'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _initializeAndLoad,
            tooltip: 'รีเฟรช',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _initializeAndLoad,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // ✅ แสดงสถานะ DB
                  Card(
                    color: _dbExists
                        ? Colors.green.shade50
                        : Colors.orange.shade50,
                    child: ListTile(
                      leading: Icon(
                        _dbExists
                            ? Icons.check_circle
                            : Icons.warning_amber_rounded,
                        color:
                            _dbExists ? Colors.green : Colors.orange,
                      ),
                      title: Text(_dbExists
                          ? 'พบฐานข้อมูลในเครื่อง'
                          : 'ยังไม่มีฐานข้อมูล (สร้างใหม่แล้ว)'),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // สรุปจำนวนรายงาน
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.report_problem),
                      title:
                          const Text('การแจ้งเหตุทั้งหมด (Offline)'),
                      trailing: Text(
                        '$_totalReports',
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    '3 อันดับหน่วยที่ถูกร้องเรียนมากสุด',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  if (_top3.isEmpty)
                    const Text('ยังไม่มีข้อมูล',
                        style: TextStyle(color: Colors.grey))
                  else
                    ...List.generate(_top3.length, (i) {
                      final medals = ['🥇', '🥈', '🥉'];
                      return ListTile(
                        dense: true,
                        leading: Text(medals[i],
                            style:
                                const TextStyle(fontSize: 20)),
                        title:
                            Text(_top3[i]['station_name'] ?? ''),
                        trailing:
                            Text('${_top3[i]['total']} เรื่อง'),
                      );
                    }),

                  const Divider(height: 32),

                  const Text(
                    'เมนูหลัก',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),

                  ListTile(
                    leading: const Icon(Icons.add_alert),
                    title: const Text('แจ้งเหตุ'),
                    trailing:
                        const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(
                            context, '/report')
                        .then((_) => _initializeAndLoad()),
                  ),

                  ListTile(
                    leading:
                        const Icon(Icons.edit_location_alt),
                    title: const Text('แก้ไขหน่วย'),
                    trailing:
                        const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(
                            context, '/edit')
                        .then((_) => _initializeAndLoad()),
                  ),

                  ListTile(
                    leading: const Icon(Icons.list_alt),
                    title: const Text('รายการเหตุ'),
                    trailing:
                        const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(
                            context, '/list')
                        .then((_) => _initializeAndLoad()),
                  ),

                  ListTile(
                    leading: const Icon(Icons.search),
                    title: const Text('ค้นหา'),
                    trailing:
                        const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(
                            context, '/search')
                        .then((_) => _initializeAndLoad()),
                  ),
                ],
              ),
            ),
    );
  }
}