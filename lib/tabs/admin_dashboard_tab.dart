import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '/views/job_all_view.dart';
import '/widgets/stat_card.dart';
import '/views/order_view.dart';
import '/views/user_management_view.dart';
import '/views/revenue_view.dart';

class AdminDashboardTab extends StatefulWidget {
  const AdminDashboardTab({super.key});

  @override
  State<AdminDashboardTab> createState() => _AdminDashboardTabState();
}

class _AdminDashboardTabState extends State<AdminDashboardTab> {
  String _selectedCategory = "ยอดขาย"; // สถานะเริ่มต้น (ต้องสอดคล้องกับ switch)

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseDatabase.instance.ref().onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Center(child: CircularProgressIndicator());
        }

        Map data = snapshot.data!.snapshot.value as Map;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // --- แถวของ Stat Cards ---
              Row(
                children: [
                  StatCard(
                    title: 'ยอดขายรวม',
                    value: _calculateTotalRevenue(data['jobs'] ?? {}),
                    color: Colors.teal,
                    icon: Icons.account_balance_wallet,
                    isSelected: _selectedCategory == "ยอดขาย",
                    onTap: () => setState(() => _selectedCategory = "ยอดขาย"),
                  ),
                  const SizedBox(width: 12),
                  StatCard(
                    title: 'ออเดอร์เดือนนี้',
                    value: '${_countMonthlyOrders(data['jobs'] ?? {})} รายการ',
                    color: Colors.purple[300]!,
                    icon: Icons.trending_up,
                    isSelected: _selectedCategory == "ออเดอร์",
                    onTap: () => setState(() => _selectedCategory = "ออเดอร์"),
                  ),
                  const SizedBox(width: 12),
                  StatCard(
                    title: 'จำนวนงานรวม',
                    value: '${(data['jobs'] as Map?)?.length ?? 0}',
                    color: Colors.orange,
                    icon: Icons.shopping_cart,
                    isSelected: _selectedCategory == "งาน",
                    onTap: () => setState(() => _selectedCategory = "งาน"),
                  ),
                  const SizedBox(width: 12),
                  StatCard(
                    title: 'จำนวนสมาชิก',
                    value: '${(data['users'] as Map?)?.length ?? 0}',
                    color: Colors.red[400]!,
                    icon: Icons.people,
                    isSelected: _selectedCategory == "สมาชิก",
                    onTap: () => setState(() => _selectedCategory = "สมาชิก"),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // --- ส่วนแสดงผลเนื้อหา (Dynamic View) ---
              _buildActiveView(data),
            ],
          ),
        );
      },
    );
  }

  // ในไฟล์ admin_dashboard_tab.dart
  Widget _buildActiveView(Map data) {
    switch (_selectedCategory) {
      case "ยอดขาย":
        return const RevenueView(
            jobs: {}); // *** แก้ไขบรรทัดนี้เพื่อส่งข้อมูล jobs ทั้งหมดเข้าไปด้วย ***
      case "ออเดอร์":
        // *** แก้ไขบรรทัดนี้เพื่อส่งข้อมูล users ทั้งหมดเข้าไปด้วย ***
        return OrderView(
            jobs: data['jobs'] ?? {}, allUsers: data['users'] ?? {});
      case "งาน":
        return JobAllView(jobs: data['jobs'] ?? {});
      case "สมาชิก":
        return UserManagementView(users: data['users'] ?? {});
      default:
        return const Center(child: Text('กรุณาเลือกหัวข้อด้านบน'));
    }
  }

  String _calculateTotalRevenue(Map jobs) {
    double total = 0;
    jobs.forEach((k, v) {
      if (v['status'] == 'เสร็จสิ้น') {
        total += double.tryParse(v['quotationPrice']?.toString() ?? '0') ?? 0;
      }
    });
    return '${total.toStringAsFixed(0)} ฿';
  }

  int _countMonthlyOrders(Map jobs) {
    int count = 0;
    DateTime now = DateTime.now();
    jobs.forEach((k, v) {
      if (v['completedAt'] != null) {
        DateTime date = DateTime.fromMillisecondsSinceEpoch(v['completedAt']);
        if (date.month == now.month && date.year == now.year) count++;
      }
    });
    return count;
  }
}
