import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class SearchFilterScreen extends StatefulWidget {
  const SearchFilterScreen({Key? key}) : super(key: key);

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final _searchCtrl = TextEditingController();
  String? _severity;
  List<Map<String, dynamic>> _data = [];
  bool _hasSearched = false;
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    setState(() => _searching = true);
    final results = await DatabaseHelper()
        .searchIncidents(_searchCtrl.text.trim(), _severity ?? '');
    setState(() {
      _data = results;
      _hasSearched = true;
      _searching = false;
    });
  }

  void _clear() {
    setState(() {
      _searchCtrl.clear();
      _severity = null;
      _data = [];
      _hasSearched = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text('ค้นหา & กรองข้อมูล')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // Thai-compatible search box
                  TextField(
                    controller: _searchCtrl,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.search,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: 'ค้นหา (ชื่อผู้แจ้ง / รายละเอียด)',
                      hintText: 'พิมพ์คำค้นหา...',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _search(),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    value: _severity,
                    decoration: const InputDecoration(
                      labelText: 'ระดับความรุนแรง',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.filter_list),
                    ),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('ทั้งหมด')),
                      ...['High', 'Medium', 'Low'].map((e) =>
                          DropdownMenuItem(value: e, child: Text(e))),
                    ],
                    onChanged: (v) => setState(() => _severity = v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _clear,
                          child: const Text('ล้าง'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _searching ? null : _search,
                          child: Text(
                              _searching ? 'กำลังค้นหา...' : 'ค้นหา'),
                        ),
                      ),
                    ],
                  ),
                  if (_hasSearched)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'พบ ${_data.length} รายการ',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 13),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: !_hasSearched
                  ? const Center(
                      child: Text(
                        'กรอกคำค้นหาหรือเลือกตัวกรอง\nแล้วกดปุ่มค้นหา',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : _data.isEmpty
                      ? const Center(
                          child: Text(
                            'ไม่พบข้อมูล (No records found)',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _data.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final item = _data[i];
                            final severity =
                                item['severity'] as String? ?? '';
                            return ListTile(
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
                                  if ((item['description'] ?? '')
                                      .isNotEmpty)
                                    Text(
                                      item['description'],
                                      style: const TextStyle(
                                          fontSize: 12),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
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
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}