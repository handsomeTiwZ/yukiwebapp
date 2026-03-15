import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class CustomerOrdersTab extends StatelessWidget {
  const CustomerOrdersTab({super.key});

  @override
  Widget build(BuildContext context) {
    final DatabaseReference dbRef = FirebaseDatabase.instance.ref();

    return StreamBuilder(
      // ดึงเฉพาะคำขอที่ยังเป็น 'Pending' (รอมอบหมาย)
      stream: dbRef
          .child('service_requests')
          .orderByChild('status')
          .equalTo('Pending')
          .onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (snapshot.hasError)
          return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));

        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox, size: 60, color: Colors.grey),
                SizedBox(height: 10),
                Text('ไม่มีคำขอนัดหมายใหม่จากลูกค้า'),
              ],
            ),
          );
        }

        Map requests = snapshot.data!.snapshot.value as Map;
        // เรียงลำดับตามเวลาที่ส่งมา (เก่าไปใหม่เพื่อให้คิวแรกได้รับการจัดการก่อน)
        final sortedRequests = requests.entries.toList()
          ..sort((a, b) =>
              (a.value['createdAt'] ?? 0).compareTo(b.value['createdAt'] ?? 0));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: sortedRequests.length,
          itemBuilder: (context, index) {
            var reqId = sortedRequests[index].key;
            var reqData = sortedRequests[index].value;

            return Card(
              elevation: 3,
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _statusBadge('ลูกค้าแจ้งนัดใหม่', Colors.orange),
                        Text(
                          _formatTime(reqData['createdAt']),
                          style:
                              const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'บริการ: ${reqData['jobType']}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.blueGrey),
                    ),
                    const SizedBox(height: 8),
                    _infoItem(
                        Icons.info_outline, 'รายละเอียด: ${reqData['detail']}'),
                    _infoItem(Icons.location_on_outlined,
                        'สถานที่: ${reqData['location']}'),
                    _infoItem(Icons.event,
                        'วันที่นัด: ${reqData['preferredDateTime']}'),
                    _infoItem(
                        Icons.phone, 'เบอร์ติดต่อ: ${reqData['contactPhone']}'),
                    const Divider(height: 32),
                    const Text(
                      'มอบหมายงานให้ช่าง:',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                    const SizedBox(height: 12),

                    // ส่วนดึงรายชื่อช่างมาให้ Admin เลือก
                    _buildStaffSelector(context, dbRef, reqId, reqData),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ฟังก์ชันมอบหมายงาน (Update ทั้ง service_requests และสร้าง Job ใหม่)
  Future<void> _assignTask(BuildContext context, DatabaseReference dbRef,
      String reqId, Map reqData, String staffId, String staffName) async {
    try {
      // หา clientName จาก userId (ถ้ามี) เพื่อบันทึกลง jobs
      String customerName = '';
      if (reqData['userId'] != null) {
        final userSnapshot = await dbRef
            .child('users')
            .child(reqData['userId'].toString())
            .get();
        if (userSnapshot.exists && userSnapshot.value != null) {
          final userInfo = Map.of(userSnapshot.value as Map);
          customerName =
              '${userInfo['firstName'] ?? ''} ${userInfo['lastName'] ?? ''}'
                  .trim();
        }
      }

      if (customerName.isEmpty) {
        customerName = reqData['clientName'] ??
            reqData['userEmail'] ??
            'ลูกค้าไม่ระบุชื่อ';
      }

      // 1. สร้างงานในโหนด jobs เพื่อให้ Staff เห็น
      await dbRef.child('jobs').push().set({
        'userId': reqData['userId'],
        'clientName': customerName,
        'staffId': staffId,
        'assignedStaff': staffName,
        'jobType': reqData['jobType'],
        'detail': reqData['detail'],
        'location': reqData['location'],
        'dateTime': reqData['preferredDateTime'],
        'clientPhone': reqData['contactPhone'],
        'status': 'Assigned',
        'assignedAt': ServerValue.timestamp,
      });

      // 2. อัปเดตสถานะใน service_requests เพื่อให้ลูกค้าเห็นการเปลี่ยนแปลง
      await dbRef.child('service_requests').child(reqId).update({
        'status': 'Assigned',
        'assignedStaff': staffName,
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('มอบหมายงานให้ $staffName เรียบร้อย')));
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Widget _buildStaffSelector(BuildContext context, DatabaseReference dbRef,
      String reqId, Map reqData) {
    return StreamBuilder(
      stream:
          dbRef.child('users').orderByChild('role').equalTo('Staff').onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> staffSnapshot) {
        if (!staffSnapshot.hasData ||
            staffSnapshot.data!.snapshot.value == null) {
          return const Text('ไม่พบรายชื่อช่างในระบบ',
              style: TextStyle(color: Colors.red));
        }

        Map staffs = staffSnapshot.data!.snapshot.value as Map;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: staffs.entries.map<Widget>((s) {
            String fullName = "${s.value['firstName']} ${s.value['lastName']}";
            return ActionChip(
              backgroundColor: Colors.blue[50],
              avatar: const Icon(Icons.person, size: 16, color: Colors.blue),
              label: Text(fullName, style: const TextStyle(color: Colors.blue)),
              onPressed: () =>
                  _assignTask(context, dbRef, reqId, reqData, s.key, fullName),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _infoItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  Widget _statusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8)),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return "";
    var date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return "${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}";
  }
}
