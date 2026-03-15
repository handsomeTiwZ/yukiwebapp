import 'package:flutter/material.dart';
import 'package:yuki_web_app/main.dart';
import 'tabs/customer_orders_tab.dart';
import 'tabs/report_tab.dart';
import 'tabs/tech_reports_tab.dart';
import 'tabs/active_status_tab.dart';
import 'tabs/work_history_tab.dart';
import 'tabs/admin_dashboard_tab.dart';

class AdminManageRequestsPage extends StatefulWidget {
  const AdminManageRequestsPage({super.key});

  @override
  State<AdminManageRequestsPage> createState() =>
      _AdminManageRequestsPageState();
}

class _AdminManageRequestsPageState extends State<AdminManageRequestsPage> {
  // ตัวแปรสำหรับเก็บ Index ของหน้าจอที่เลือก
  int _selectedIndex = 0;

  // รายการหน้าจอตามลำดับเมนู
  final List<Widget> _pages = [
    const AdminDashboardTab(),
    const CustomerOrdersTab(),
    const TechnicianReportsTab(),
    const ActiveJobStatusTab(),
    const WorkHistoryTab(),
    const SalesSummaryReport(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.blueGrey),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const MainWebScreen()),
            );
          },
        ),
        title: const Text('จัดการระบบ Yuki Data'),
        backgroundColor: Colors.blueGrey[50],
      ),
      body: Row(
        children: [
          // 1. แถบเมนูด้านซ้าย (NavigationRail)
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            labelType:
                NavigationRailLabelType.all, // แสดงข้อความใต้ไอคอนทั้งหมด
            backgroundColor: Colors.white,
            selectedIconTheme: const IconThemeData(color: Colors.blueGrey),
            selectedLabelTextStyle: const TextStyle(
                color: Colors.blueGrey, fontWeight: FontWeight.bold),
            unselectedIconTheme: const IconThemeData(color: Colors.grey),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.assignment),
                label: Text('ใบคำสั่งลูกค้า'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.engineering),
                label: Text('รายละเอียดช่าง'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.pending_actions),
                label: Text('สถานะดำเนินงาน'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.history),
                label: Text('ประวัติการทำงาน'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.bar_chart),
                label: Text('รายงานยอดขาย'),
              ),
            ],
          ),

          // เส้นแบ่งแนวตั้ง
          const VerticalDivider(thickness: 1, width: 1),

          // 2. ส่วนเนื้อหาที่เปลี่ยนไปตามเมนูที่เลือก
          Expanded(
            child: Container(
              color: Colors.grey[50],
              child: _pages[_selectedIndex],
            ),
          ),
        ],
      ),
    );
  }
}
