import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:yuki_web_app/widgets/pdf_service.dart'; // เปิดใช้งานเมื่อไฟล์พร้อม

class SalesSummaryReport extends StatefulWidget {
  const SalesSummaryReport({super.key});

  @override
  State<SalesSummaryReport> createState() => _SalesSummaryReportState();
}

class _SalesSummaryReportState extends State<SalesSummaryReport> {
  // ตัวแปรสำหรับการกรอง
  late int _selectedYear;
  late DateTime _startDate;
  late DateTime _endDate;

  final List<String> _months = [
    'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
    'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    // ตั้งค่าเริ่มต้นเป็นต้นเดือนถึงสิ้นเดือนปัจจุบัน
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DatabaseEvent>(
      stream: FirebaseDatabase.instance.ref('jobs').onValue,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!.snapshot.value as Map;

        // กรองข้อมูลและคำนวณ
        List reportData = data.entries
            .where((e) => e.value['status'] == 'เสร็จสิ้น' && e.value['completedAt'] != null)
            .map((e) {
          var val = Map<String, dynamic>.from(e.value);
          val['id'] = e.key;
          val['dateTime'] = DateTime.fromMillisecondsSinceEpoch(val['completedAt']);
          return val;
        }).where((item) {
          // กรองตามช่วงวันที่ที่เลือก (รวมเวลา 00:00:00 ของวันเริ่ม และ 23:59:59 ของวันสิ้นสุด)
          final start = DateTime(_startDate.year, _startDate.month, _startDate.day);
          final end = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
          return item['dateTime'].isAfter(start.subtract(const Duration(seconds: 1))) &&
                 item['dateTime'].isBefore(end.add(const Duration(seconds: 1)));
        }).toList();

        // เรียงลำดับตามวันที่ (ใหม่ไปเก่า)
        reportData.sort((a, b) => b['dateTime'].compareTo(a['dateTime']));

        double totalAmount = reportData.fold(0.0, (sum, item) => 
          sum + (double.tryParse(item['quotationPrice']?.toString() ?? '0') ?? 0));

        return Scaffold(
          backgroundColor: Colors.grey[50],
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                _buildFilterHeader(reportData, totalAmount),
                const SizedBox(height: 20),
                Expanded(child: _buildMainTable(reportData, totalAmount)),
              ],
            ),
          ),
        );
      },
    );
  }

  // ส่วนหัวและตัวกรอง (สไตล์เดียวกับ RevenueView)
  Widget _buildFilterHeader(List reportData, double totalAmount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          const Text('บริษัท ยูกิ เอ็นจิเนียริ่ง จำกัด',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal)),
          const Divider(height: 30),
          Wrap(
            spacing: 20,
            runSpacing: 15,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildDropdown<int>(
                label: "ปี:",
                value: _selectedYear,
                items: List.generate(5, (i) => DateTime.now().year - i),
                labelBuilder: (val) => "ปี $val (${val + 543})",
                onChanged: (val) => setState(() {
                   _selectedYear = val!;
                   _startDate = DateTime(_selectedYear, _startDate.month, _startDate.day);
                   _endDate = DateTime(_selectedYear, _endDate.month, _endDate.day);
                }),
              ),
              _buildDateSelector("ตั้งแต่:", _startDate, (newDate) => setState(() => _startDate = newDate)),
              _buildDateSelector("ถึงวันที่:", _endDate, (newDate) => setState(() => _endDate = newDate)),
              
              ElevatedButton.icon(
                onPressed: () {
                  PdfService.exportSalesPdf(
                    data: reportData,
                    total: totalAmount,
                    dateRange: '${DateFormat('dd/MM/yyyy').format(_startDate)} - ${DateFormat('dd/MM/yyyy').format(_endDate)}',
                  );
                },
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('ส่งออก PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ตารางแบบเต็มหน้าจอ
  Widget _buildMainTable(List data, double total) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SizedBox(
                  width: double.infinity,
                  child: DataTable(
                    headingRowColor: MaterialStateProperty.all(Colors.teal[50]),
                    headingTextStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal),
                    dataRowMaxHeight: 60,
                    columns: const [
                      DataColumn(label: Text('วันที่เสร็จงาน')),
                      DataColumn(label: Text('เลขที่งาน (ID)')),
                      DataColumn(label: Text('สถานที่')),
                      DataColumn(label: Text('ประเภทงาน')),
                      DataColumn(label: Text('จำนวนเงิน')),
                    ],
                    rows: data.map((item) {
                      return DataRow(cells: [
                        DataCell(Text(DateFormat('dd/MM/yyyy').format(item['dateTime']))),
                        DataCell(Text(item['id'].toString().length > 8 ? item['id'].substring(0, 8) : item['id'])),
                        DataCell(Text(item['location'] ?? '-')),
                        DataCell(Text(item['jobType'] ?? '-')),
                        DataCell(Text('${NumberFormat('#,###').format(double.tryParse(item['quotationPrice']?.toString() ?? '0'))} ฿')),
                      ]);
                    }).toList(),
                  ),
                ),
              ),
            ),
            // ส่วนสรุปยอดท้ายตาราง
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
              color: Colors.teal[800],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('รวมทั้งสิ้น ${data.length} รายการ', style: const TextStyle(color: Colors.white, fontSize: 16)),
                  Text('ยอดรวมสุทธิ: ${NumberFormat('#,###').format(total)} ฿',
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget ช่วยสร้างตัวเลือกวันที่ (วัน/เดือน)
  Widget _buildDateSelector(String label, DateTime currentDate, Function(DateTime) onChange) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        // เลือกวัน
        _buildDropdown<int>(
          value: currentDate.day,
          items: List.generate(31, (i) => i + 1),
          onChanged: (day) => onChange(DateTime(currentDate.year, currentDate.month, day!)),
        ),
        const SizedBox(width: 5),
        // เลือกเดือน
        _buildDropdown<int>(
          value: currentDate.month,
          items: List.generate(12, (i) => i + 1),
          labelBuilder: (m) => _months[m - 1],
          onChanged: (month) => onChange(DateTime(currentDate.year, month!, currentDate.day)),
        ),
      ],
    );
  }

  // Dropdown Template
  Widget _buildDropdown<T>({
    required T value,
    required List<T> items,
    required ValueChanged<T?> onChanged,
    String label = "",
    String Function(T)? labelBuilder,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.teal[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.teal[100]!),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items.map((i) => DropdownMenuItem<T>(
            value: i,
            child: Text(labelBuilder != null ? labelBuilder(i) : i.toString(), 
                style: const TextStyle(fontSize: 14)),
          )).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}