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
  String _selectedCategory = "ยอดขาย";

  @override
  Widget build(BuildContext context) {
    // ดึงข้อมูล jobs แยก
    return StreamBuilder(
      stream: FirebaseDatabase.instance.ref('jobs').onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> jobsSnapshot) {
        // ดึงข้อมูล users แยก
        return StreamBuilder(
          stream: FirebaseDatabase.instance.ref('users').onValue,
          builder: (context, AsyncSnapshot<DatabaseEvent> usersSnapshot) {
            // แสดง loading เฉพาะตอนยังไม่มี snapshot เลย
            if (jobsSnapshot.connectionState == ConnectionState.waiting &&
                usersSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            Map jobs = {};
            Map users = {};

            if (jobsSnapshot.hasData &&
                jobsSnapshot.data!.snapshot.value != null) {
              jobs = jobsSnapshot.data!.snapshot.value as Map;
            }
            if (usersSnapshot.hasData &&
                usersSnapshot.data!.snapshot.value != null) {
              users = usersSnapshot.data!.snapshot.value as Map;
            }

            Map data = {
              'jobs': jobs,
              'users': users,
            };

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // --- แถวของ Stat Cards ---
                  Row(
                    children: [
                      StatCard(
                        title: 'ยอดขายรวม',
                        value: _calculateTotalRevenue(jobs),
                        color: Colors.teal,
                        icon: Icons.account_balance_wallet,
                        isSelected: _selectedCategory == "ยอดขาย",
                        onTap: () =>
                            setState(() => _selectedCategory = "ยอดขาย"),
                      ),
                      const SizedBox(width: 12),
                      StatCard(
                        title: 'ออเดอร์เดือนนี้',
                        value: '${_countMonthlyOrders(jobs)} รายการ',
                        color: Colors.purple[300]!,
                        icon: Icons.trending_up,
                        isSelected: _selectedCategory == "ออเดอร์",
                        onTap: () =>
                            setState(() => _selectedCategory = "ออเดอร์"),
                      ),
                      const SizedBox(width: 12),
                      StatCard(
                        title: 'จำนวนงานรวม',
                        value: '${jobs.length}',
                        color: Colors.orange,
                        icon: Icons.shopping_cart,
                        isSelected: _selectedCategory == "งาน",
                        onTap: () =>
                            setState(() => _selectedCategory = "งาน"),
                      ),
                      const SizedBox(width: 12),
                      StatCard(
                        title: 'จำนวนสมาชิก',
                        value: '${users.length}',
                        color: Colors.red[400]!,
                        icon: Icons.people,
                        isSelected: _selectedCategory == "สมาชิก",
                        onTap: () =>
                            setState(() => _selectedCategory = "สมาชิก"),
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
      },
    );
  }

  Widget _buildActiveView(Map data) {
    switch (_selectedCategory) {
      case "ยอดขาย":
        return RevenueView(jobs: data['jobs'] ?? {});
      case "ออเดอร์":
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
