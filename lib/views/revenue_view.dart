import 'package:flutter/material.dart';

class RevenueView extends StatelessWidget {
  final Map jobs;
  const RevenueView({super.key, required this.jobs});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity, // ขยายเต็มความกว้างขอบหน้าจอ
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('กราฟสรุปรายได้',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 30),
          const Center(
            child: Icon(Icons.bar_chart,
                size: 250,
                color: Colors.teal), // ส่วนนี้สามารถนำ fl_chart มาใส่แทนได้
          ),
          const SizedBox(height: 20),
          _buildSummaryTable(),
        ],
      ),
    );
  }

  Widget _buildSummaryTable() {
    return const Column(
      children: [
        Divider(),
        ListTile(
          title: Text('รายได้เฉลี่ยต่อวัน'),
          trailing:
              Text('687.43 ฿', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
