import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:url_launcher/url_launcher.dart';
import 'EvaluationPage.dart';

class CheckStatusPage extends StatelessWidget {
  const CheckStatusPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('สถานะการนัดหมายของคุณ'),
        backgroundColor: Colors.blueGrey[50],
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance
            .ref('service_requests')
            .orderByChild('userId')
            .equalTo(user?.uid)
            .onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
            final data = snapshot.data!.snapshot.value as Map;
            // เรียงลำดับงานล่าสุดขึ้นก่อน
            final requests = data.entries.toList()
              ..sort((a, b) => (b.value['createdAt'] ?? 0)
                  .compareTo(a.value['createdAt'] ?? 0));

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              itemBuilder: (context, index) {
                final req = requests[index].value;
                final reqId = requests[index].key;

                return StreamBuilder(
                  stream: FirebaseDatabase.instance.ref('jobs').onValue,
                  builder: (context, AsyncSnapshot<DatabaseEvent> jobSnapshot) {
                    Map? jobData;
                    String? jobKey;

                    if (jobSnapshot.hasData &&
                        jobSnapshot.data!.snapshot.value != null) {
                      Map allJobs = jobSnapshot.data!.snapshot.value as Map;
                      try {
                        // ค้นหางานที่เชื่อมโยงกับคำขอนี้ โดยเช็คจากเบอร์โทรหรือ requestId
                        final entry = allJobs.entries.firstWhere(
                          (e) =>
                              (e.value['clientPhone'] == req['contactPhone'] ||
                                  e.key == reqId) &&
                              e.value['status'] != 'เสร็จสิ้น',
                        );
                        jobKey = entry.key;
                        jobData = entry.value;
                      } catch (e) {
                        jobData = null;
                      }
                    }

                    // กำหนดสถานะปัจจุบัน: ถ้ามีในโหนด jobs ให้ใช้ค่าจาก jobs ถ้าไม่มีให้ใช้จากคำขอ (Pending)
                    String currentStatus =
                        jobData?['status'] ?? req['status'] ?? 'Pending';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        children: [
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _getStatusColor(currentStatus)
                                  .withOpacity(0.2),
                              child: Icon(Icons.history,
                                  color: _getStatusColor(currentStatus)),
                            ),
                            title: Text(
                                '${req['jobType']} - ${req['location']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(
                                'สถานะ: ${_getDisplayStatus(currentStatus)}\nนัดหมาย: ${req['preferredDateTime']}'),
                            isThreeLine: true,
                          ),

                          // แสดงส่วนใบเสนอราคาเมื่อแอดมินส่งมาแล้ว
                          if (jobData != null &&
                              jobData['status'] == 'เสนอราคาแล้ว')
                            _buildQuotationSection(context, jobKey!, jobData)
                          else if (jobData != null &&
                              jobData['status'] == 'ลูกค้าอนุมัติแล้ว')
                            _buildConfirmedSection(),

                          // แสดงปุ่มประเมินเมื่อสถานะเป็นเสร็จสิ้น
                          if (currentStatus == 'Completed' ||
                              currentStatus == 'เสร็จสิ้น')
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => EvaluationPage(
                                          jobId: jobKey ?? reqId,
                                          jobType: req['jobType'],
                                          staffName:
                                              jobData?['assignedStaff'] ??
                                                  'ช่างผู้ให้บริการ',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.star_rate,
                                      color: Colors.white),
                                  label: const Text('ประเมินการบริการ',
                                      style: TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.amber[800]),
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return const Center(child: Text('ไม่พบประวัติการนัดหมาย'));
        },
      ),
    );
  }

  Widget _buildQuotationSection(BuildContext context, String jobKey, Map job) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('ค่าบริการที่เสนอ:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Text('${job['quotationPrice']} บาท',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _launchURL(job['quotationUrl']),
                  icon: const Icon(Icons.picture_as_pdf, size: 18),
                  label: const Text('ดูใบเสนอราคา'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _confirmJob(context, jobKey),
                  style:
                      ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  child: const Text('อนุมัติเริ่มงาน',
                      style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmedSection() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.green[50], borderRadius: BorderRadius.circular(8)),
      child: const Text('✅ คุณอนุมัติเริ่มงานแล้ว รอกระบวนการทำงานจากช่าง',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
    );
  }

  Future<void> _confirmJob(BuildContext context, String jobKey) async {
    try {
      await FirebaseDatabase.instance.ref('jobs/$jobKey').update({
        'status': 'ลูกค้าอนุมัติแล้ว',
        'confirmedAt': ServerValue.timestamp,
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ส่งการยืนยันให้ช่างเรียบร้อยแล้ว')));
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Future<void> _launchURL(String? url) async {
    if (url == null || url.isEmpty) return;
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) throw 'Could not launch $url';
  }

  // --- แก้ไขจุดแสดงผลภาษาไทยให้ครบถ้วน ---
  String _getDisplayStatus(String status) {
    switch (status) {
      case 'Pending':
        return 'รอแอดมินตรวจสอบ';
      case 'Assigned':
        return 'ได้รับมอบหมายงานแล้ว';
      case 'เสนอราคาแล้ว':
        return 'แอดมินส่งใบเสนอราคาแล้ว';
      case 'ลูกค้าอนุมัติแล้ว':
        return 'กำลังเตรียมการเข้าดำเนินการ';
      case 'เสร็จสิ้น':
      case 'Completed':
        return 'ดำเนินการเสร็จสิ้น';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    if (status == 'Pending') return Colors.orange;
    if (status == 'Assigned' || status == 'เสนอราคาแล้ว') return Colors.blue;
    if (status == 'Completed' ||
        status == 'เสร็จสิ้น' ||
        status == 'ลูกค้าอนุมัติแล้ว') return Colors.green;
    return Colors.grey;
  }
}
