import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:yuki_web_app/main.dart';
import 'FinalJobReportPage.dart';
import 'job_report.dart';

class AssignedJobsPage extends StatefulWidget {
  const AssignedJobsPage({super.key});

  @override
  State<AssignedJobsPage> createState() => _AssignedJobsPageState();
}

class _AssignedJobsPageState extends State<AssignedJobsPage> {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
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
          title: const Text('งานของฉัน'),
          backgroundColor: Colors.blueGrey[50],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.pending_actions), text: 'งานปัจจุบัน'),
              Tab(icon: Icon(Icons.history), text: 'ประวัติงาน'),
            ],
            labelColor: Colors.blueGrey,
            indicatorColor: Colors.blueGrey,
          ),
        ),
        body: TabBarView(
          children: [
            // เรียกใช้ Widget ย่อยที่เราแยกไว้ พร้อมส่งค่า uid
            JobTabContent(uid: user?.uid, isHistory: false),
            JobTabContent(uid: user?.uid, isHistory: true),
          ],
        ),
      ),
    );
  }
}

// --- Widget ย่อยที่จัดการเรื่องการรักษาข้อมูล (KeepAlive) ---

class JobTabContent extends StatefulWidget {
  final String? uid;
  final bool isHistory;

  const JobTabContent({super.key, this.uid, required this.isHistory});

  @override
  State<JobTabContent> createState() => _JobTabContentState();
}

class _JobTabContentState extends State<JobTabContent>
    with AutomaticKeepAliveClientMixin {
  // สั่งให้รักษาสถานะหน้าจอไว้ ไม่ให้โหลดใหม่เมื่อสลับแท็บ
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context); // จำเป็นต้องเรียก super.build เมื่อใช้ Mixin

    return StreamBuilder(
      stream: FirebaseDatabase.instance
          .ref('jobs')
          .orderByChild('staffId')
          .equalTo(widget.uid)
          .onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (snapshot.hasError)
          return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));

        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return Center(
              child: Text(widget.isHistory
                  ? 'ไม่มีประวัติงานที่เสร็จสิ้น'
                  : 'ไม่มีงานค้างในขณะนี้'));
        }

        Map data = snapshot.data!.snapshot.value as Map;
        List jobs = data.entries.toList();

        // กรองข้อมูลตามสถานะ
        final filteredJobs = jobs.where((entry) {
          final status = entry.value['status'];
          return widget.isHistory
              ? status == 'เสร็จสิ้น'
              : status != 'เสร็จสิ้น';
        }).toList();

        if (filteredJobs.isEmpty) {
          return Center(
              child: Text(widget.isHistory
                  ? 'ยังไม่มีประวัติงาน'
                  : 'ไม่มีงานค้างในขณะนี้'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredJobs.length,
          itemBuilder: (context, index) {
            final job = filteredJobs[index].value;
            final jobId = filteredJobs[index].key;
            final status = job['status'] ?? 'รอดำเนินการ';

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ExpansionTile(
                leading:
                    Icon(Icons.build_circle, color: _getStatusColor(status)),
                title: Text(job['jobType'] ?? 'งานบริการ',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: _buildStatusSubtitle(job, status),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _jobDetail(Icons.location_on_outlined,
                            'สถานที่: ${job['location']}'),
                        _jobDetail(
                            Icons.access_time, 'นัดหมาย: ${job['dateTime']}'),
                        _jobDetail(
                            Icons.info_outline, 'รายละเอียด: ${job['detail']}'),
                        if (job['quotationPrice'] != null)
                          _jobDetail(Icons.attach_money,
                              'ยอดเสนอราคา: ${job['quotationPrice']} บาท'),
                        const SizedBox(height: 16),
                        if (!widget.isHistory)
                          _buildActionButtons(context, jobId!, job, status),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatusSubtitle(dynamic job, String status) {
    if (job['toolsRequired'] != null && status == 'Assigned') {
      return const Text('สถานะ: รอแอดมินตรวจสอบรายงาน',
          style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold));
    }
    if (status == 'เสนอราคาแล้ว') {
      return const Text('สถานะ: เสนอราคาแล้ว (รอลูกค้ายืนยัน)',
          style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold));
    }
    return Text('สถานะ: $status');
  }

// ในส่วน _buildActionButtons ของ AssignedJobsPage
  Widget _buildActionButtons(
      BuildContext context, String jobId, dynamic job, String status) {
    // 1. กรณีส่งรายงานอุปกรณ์แล้วแต่แอดมินยังไม่แจ้งราคา
    if (job['toolsRequired'] != null && status == 'Assigned') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Colors.orange[50], borderRadius: BorderRadius.circular(8)),
        child: const Text('📝 ส่งรายงานแล้ว รอแอดมินดำเนินการต่อ',
            textAlign: TextAlign.center),
      );
    }

    // 2. กรณีแอดมินเสนอราคาแล้ว แต่ลูกค้ายืนยังไม่ยืนยัน
    if (status == 'เสนอราคาแล้ว') {
      return const Center(
          child: Text('--- รอลูกค้ายืนยันเริ่มงาน ---',
              style: TextStyle(color: Colors.blue)));
    }

    // 3. กรณีลูกค้ายืนยันแล้ว -> แสดงปุ่มให้ช่างไปดำเนินการแก้ไขและปิดงาน
    if (status == 'ลูกค้าอนุมัติแล้ว' || status == 'กำลังดำเนินการแก้ไข') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    FinalJobReportPage(jobId: jobId, jobData: job),
              ),
            );
          },
          icon: const Icon(Icons.build, color: Colors.white),
          label: const Text('ดำเนินการแก้ไขและปิดงาน',
              style: TextStyle(color: Colors.white)),
        ),
      );
    }

    // 4. กรณีเริ่มต้น (ยังไม่ได้ส่งรายงานแรก)
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        ElevatedButton.icon(
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => JobReportPage(jobId: jobId, jobData: job),
              )),
          icon: const Icon(Icons.play_arrow),
          label: const Text('เริ่มงาน/ลงพื้นที่'),
        ),
      ],
    );
  }

  Widget _jobDetail(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'กำลังดำเนินการ':
        return Colors.blue;
      case 'เสร็จสิ้น':
        return Colors.green;
      case 'เสนอราคาแล้ว':
        return Colors.lightBlue;
      default:
        return Colors.orange;
    }
  }
}
