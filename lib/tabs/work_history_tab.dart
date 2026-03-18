import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart'; // อย่าลืมเพิ่ม intl: ^0.19.0 ใน pubspec.yaml

class WorkHistoryTab extends StatefulWidget {
  final String?
      uid; // สำหรับกรองงานเฉพาะช่างคนนั้น (ถ้าเป็น Admin ส่งค่า null มา)
  const WorkHistoryTab({super.key, this.uid});

  @override
  State<WorkHistoryTab> createState() => _WorkHistoryTabState();
}

class _WorkHistoryTabState extends State<WorkHistoryTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive =>
      true; // รักษาข้อมูลในหน้าประวัติไม่ให้หายเมื่อสลับแท็บ

  // --- ส่วนควบคุมการค้นหาและตัวกรอง ---
  String _searchQuery = "";
  String _selectedJobType = "ทั้งหมด";
  final List<String> _jobTypes = [
    "ทั้งหมด",
    'ติดตั้ง',
    'ซ่อมบำรุง',
    'โอเวอร์ฮอล คอมเพรสเซอร์',
    'งานไฟฟ้า',
    'งานท่อแอร์'
  ]; // เพิ่มประเภทงานที่ต้องการกรอง

  @override
  Widget build(BuildContext context) {
    super.build(context); // จำเป็นต้องเรียกสำหรับ KeepAlive

    return Column(
      children: [
        // ส่วนหัวสำหรับการค้นหาและกรองประเภทงาน
        _buildSearchFilterHeader(),

        Expanded(
          child: StreamBuilder(
            // ดึงข้อมูลงานที่สถานะเป็น 'เสร็จสิ้น' เท่านั้น
            stream: FirebaseDatabase.instance
                .ref('jobs')
                .orderByChild('status')
                .equalTo('เสร็จสิ้น')
                .onValue,
            builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
              if (snapshot.hasError)
                return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));

              if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                return const Center(
                    child: Text('ยังไม่มีประวัติการทำงานที่เสร็จสิ้น'));
              }

              Map data = snapshot.data!.snapshot.value as Map;
              List allHistory = data.entries.toList();

              // --- Logic การกรองข้อมูล (Filtering) ---
              final filteredHistory = allHistory.where((entry) {
                final job = entry.value;
                final jobType = job['jobType']?.toString() ?? "";
                final location = job['location']?.toString() ?? "";
                final staffName = job['assignedStaff']?.toString() ?? "";
                final staffId = job['staffId']?.toString() ?? "";

                // 1. กรองตามเจ้าของงาน (กรณีช่างดูประวัติของตัวเอง)
                bool matchesUser = widget.uid == null || staffId == widget.uid;

                // 2. กรองตามประเภทงานที่เลือกจาก ChoiceChip
                bool matchesType = _selectedJobType == "ทั้งหมด" ||
                    jobType == _selectedJobType;

                // 3. ค้นหาแบบ Keyword (ชื่อช่าง หรือ สถานที่หน้างาน)
                bool matchesSearch = location
                        .toLowerCase()
                        .contains(_searchQuery.toLowerCase()) ||
                    staffName
                        .toLowerCase()
                        .contains(_searchQuery.toLowerCase());

                return matchesUser && matchesType && matchesSearch;
              }).toList();

              // เรียงลำดับตามเวลาที่เสร็จสิ้นล่าสุดขึ้นก่อน
              filteredHistory.sort((a, b) => (b.value['completedAt'] ?? 0)
                  .compareTo(a.value['completedAt'] ?? 0));

              if (filteredHistory.isEmpty) {
                return const Center(
                    child: Text('ไม่พบข้อมูลที่ตรงกับการค้นหา'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredHistory.length,
                itemBuilder: (context, index) {
                  final job = filteredHistory[index].value;
                  return _buildHistoryCard(job);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ส่วน UI สำหรับช่องค้นหาและตัวเลือกประเภทงาน
  Widget _buildSearchFilterHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)
        ],
      ),
      child: Column(
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'ค้นหาชื่อช่าง หรือ สถานที่หน้างาน...',
              prefixIcon: const Icon(Icons.search, color: Colors.blueGrey),
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _jobTypes.map((type) {
                final isSelected = _selectedJobType == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(type),
                    selected: isSelected,
                    onSelected: (selected) =>
                        setState(() => _selectedJobType = type),
                    selectedColor: Colors.blueGrey[800],
                    labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black,
                        fontSize: 12),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ส่วนการแสดงผล Card ประวัติงานแต่ละใบ
  Widget _buildHistoryCard(Map job) {
    String dateStr = "ไม่ระบุวันที่";
    if (job['completedAt'] != null) {
      var date = DateTime.fromMillisecondsSinceEpoch(job['completedAt']);
      dateStr = DateFormat('dd/MM/yyyy HH:mm').format(date);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.green,
          child: Icon(Icons.check, color: Colors.white, size: 20),
        ),
        title: Text(job['jobType'] ?? 'งานทั่วไป',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
            'เสร็จเมื่อ: $dateStr\nช่าง: ${job['assignedStaff']}\nสถานที่: ${job['location']}'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right, size: 18),
        onTap: () {
          // สามารถเพิ่ม Navigator เพื่อเปิดหน้าดูรายละเอียดรายงานสรุปผลงานได้ที่นี่
        },
      ),
    );
  }
}
