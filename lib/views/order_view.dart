import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class OrderView extends StatefulWidget {
  final Map jobs;
  final Map allUsers;
  const OrderView({super.key, required this.jobs, required this.allUsers});

  @override
  State<OrderView> createState() => _OrderViewState();
}

class _OrderViewState extends State<OrderView> {
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    // กรองและแมตช์ข้อมูลชื่อลูกค้า
    List orderList = widget.jobs.entries.where((e) {
      final status = e.value['status']?.toString().toLowerCase();
      return status == 'เสร็จสิ้น' || status == 'completed';
    }) // แสดงเฉพาะงานที่จบแล้ว
        .map((e) {
      var val = Map.from(e.value);

      String fullName = 'ไม่ระบุชื่อ';

      // 1) จาก user ที่ผูกกับ job (userId)
      if (val['userId'] != null && widget.allUsers.containsKey(val['userId'])) {
        final user = widget.allUsers[val['userId']];
        fullName =
            '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.trim();
      }

      // 2) จากข้อมูลใน job
      if (fullName.isEmpty || fullName == '') {
        fullName = val['firstName'] ??
            val['contactName'] ??
            val['clientName'] ??
            'ไม่ระบุชื่อ';
      }

      final price = double.tryParse(val['quotationPrice']?.toString() ?? '') ??
          double.tryParse(val['price']?.toString() ?? '') ??
          0;

      return {
        'id': e.key,
        'customerName': fullName.isNotEmpty ? fullName : 'ไม่ระบุชื่อ',
        'price': price,
        'completedAt': val['completedAt'],
      };
    }).toList();

    if (_searchQuery.isNotEmpty) {
      orderList = orderList
          .where((o) => o['customerName']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()))
          .toList();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildDataTable(orderList),
        ],
      ),
    );
  }

  Widget _buildDataTable(List orders) {
    return SizedBox(
      width: double.infinity,
      child: DataTable(
        headingRowColor: MaterialStateProperty.all(Colors.blueGrey[50]),
        columns: const [
          DataColumn(label: Text('เลขที่')),
          DataColumn(label: Text('ชื่อผู้จ้าง')),
          DataColumn(label: Text('ยอดเงินรวม')),
          DataColumn(label: Text('วันที่เสร็จ')),
        ],
        rows: orders.map((o) {
          DateTime? completedDate;
          if (o['completedAt'] != null) {
            completedDate = DateTime.fromMillisecondsSinceEpoch(
                int.tryParse(o['completedAt'].toString()) ?? o['completedAt']);
          }
          return DataRow(cells: [
            DataCell(Text(o['id'].toString().substring(0, 5))),
            DataCell(Text(o['customerName'].toString())),
            DataCell(Text("${o['price'].toStringAsFixed(0)} ฿")),
            DataCell(Text(completedDate != null
                ? '${completedDate.day}/${completedDate.month}/${completedDate.year}'
                : '-')),
          ]);
        }).toList(),
      ),
    );
  }
}
