import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:yuki_web_app/widgets/pdf_service.dart';

class SalesSummaryReport extends StatefulWidget {
  const SalesSummaryReport({super.key});

  @override
  State<SalesSummaryReport> createState() => _SalesSummaryReportState();
}

class _SalesSummaryReportState extends State<SalesSummaryReport> {
  DateTimeRange? _selectedDateRange;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DatabaseEvent>(
      stream: FirebaseDatabase.instance.ref('jobs').onValue,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!.snapshot.value as Map;

        // 1. จัดการข้อมูลและกรองเฉพาะงานที่เสร็จสิ้น
        List reportData = data.entries
            .where((e) => e.value['status'] == 'เสร็จสิ้น')
            .map((e) {
          var val = Map<String, dynamic>.from(e.value);
          val['id'] = e.key;
          val['date'] =
              DateTime.fromMillisecondsSinceEpoch(val['completedAt'] ?? 0);
          return val;
        }).toList();

        // กรองตามช่วงวันที่
        if (_selectedDateRange != null) {
          reportData = reportData.where((item) {
            return item['date'].isAfter(_selectedDateRange!.start
                    .subtract(const Duration(days: 1))) &&
                item['date'].isBefore(
                    _selectedDateRange!.end.add(const Duration(days: 1)));
          }).toList();
        }

        // คำนวณยอดรวม
        double totalAmount = reportData.fold(
            0.0,
            (sum, item) =>
                sum +
                (double.tryParse(item['quotationPrice']?.toString() ?? '0') ??
                    0));

        String dateRangeDisplay = _selectedDateRange == null
            ? 'ข้อมูลทั้งหมด'
            : '${DateFormat('dd/MM/yyyy').format(_selectedDateRange!.start)} - ${DateFormat('dd/MM/yyyy').format(_selectedDateRange!.end)}';

        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(dateRangeDisplay),
              const SizedBox(height: 30),
              _buildTable(reportData, totalAmount),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: () => PdfService.exportSalesPdf(
                    data: reportData,
                    total: totalAmount,
                    dateRange: dateRangeDisplay,
                  ),
                  icon: const Icon(Icons.print),
                  label: const Text('พิมพ์ PDF'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(String range) {
    return Column(
      children: [
        const Text('บริษัท ยูกิ เอ็นจิเนียริ่ง จำกัด',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('สรุปยอดขาย: $range', style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _selectDate,
          icon: const Icon(Icons.calendar_month),
          label: const Text('เลือกช่วงวันที่'),
        ),
      ],
    );
  }

  Widget _buildTable(List data, double total) {
    if (data.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: const Center(
          child: Text('ไม่พบข้อมูลงานใดๆ ในช่วงวันที่กำหนด',
              style: TextStyle(fontSize: 16)),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: MaterialStateProperty.all(Colors.grey.shade200),
        columns: const [
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('สถานที่')),
          DataColumn(label: Text('ประเภทงาน')),
          DataColumn(label: Text('จำนวนเงิน')),
        ],
        rows: [
          ...data.map((item) => DataRow(cells: [
                DataCell(Text(item['id'].toString().substring(0, 5))),
                DataCell(Text(item['location'] ?? '-')),
                DataCell(Text(item['jobType'] ?? '-')),
                DataCell(Text(
                    '${NumberFormat('#,###').format(double.tryParse(item['quotationPrice']?.toString() ?? '0'))} ฿')),
              ])),
          DataRow(cells: [
            const DataCell(Text('')),
            const DataCell(Text('')),
            const DataCell(Text('ยอดรวมสุทธิ',
                style: TextStyle(fontWeight: FontWeight.bold))),
            DataCell(Text('${NumberFormat('#,###').format(total)} ฿',
                style: const TextStyle(fontWeight: FontWeight.bold))),
          ])
        ],
      ),
    );
  }

  Widget _cell(String text, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Text(text,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontWeight: isHeader ? FontWeight.bold : FontWeight.normal)),
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _selectedDateRange = picked);
  }
}
