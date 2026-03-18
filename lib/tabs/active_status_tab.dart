import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class ActiveJobStatusTab extends StatelessWidget {
  const ActiveJobStatusTab({super.key});

  // ฟังก์ชันนี้ควรถูกเรียกใช้งานจากหน้า "Admin/Dispatcher"
  // ตอนที่กด Assign งานให้ช่างครับ
// ตัวอย่างฟังก์ชันในหน้าที่ใช้กด Assign งาน
  Future<void> confirmAndCreateJob(
      String requestId, Map requestData, String staffName) async {
    // บันทึกข้อมูลลงในโหนด jobs โดยเพิ่มชื่อและ ID ลูกค้าลงไปด้วย
    String customerName = '';
    if (requestData['userId'] != null) {
      final userSnapshot = await FirebaseDatabase.instance
          .ref('users/${requestData['userId']}')
          .get();
      if (userSnapshot.value != null) {
        final userInfo = Map.of(userSnapshot.value as Map);
        customerName =
            '${userInfo['firstName'] ?? ''} ${userInfo['lastName'] ?? ''}'
                .trim();
      }
    }
    if (customerName.isEmpty) {
      customerName = requestData['clientName'] ??
          '${requestData['firstName'] ?? ''} ${requestData['lastName'] ?? ''}'
              .trim() ??
          'ลูกค้าไม่ระบุชื่อ';
    }

    await FirebaseDatabase.instance.ref('jobs').push().set({
      'userId': requestData['userId'], // เชื่อมโยง ID ผู้ใช้
      'clientName': customerName,
      'clientPhone':
          requestData['contactPhone'] ?? requestData['clientPhone'], //
      'jobType': requestData['jobType'], //
      'assignedStaff': staffName, //
      'status': 'Assigned', //
      'createdAt': ServerValue.timestamp,
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseDatabase.instance.ref('jobs').onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Center(child: Text('ไม่มีงานที่กำลังดำเนินการ'));
        }

        Map data = snapshot.data!.snapshot.value as Map;

        // กรองเอาเฉพาะงานที่สถานะเป็น Assigned หรือ กำลังดำเนินการ
        final activeJobs = data.entries
            .where((e) =>
                e.value['status'] == 'Assigned' ||
                e.value['status'] == 'กำลังดำเนินการ' ||
                e.value['status'] ==
                    'เสนอราคาแล้ว') // กรองสถานะงานค้าง [cite: 46, 50, 55]
            .toList();

        if (activeJobs.isEmpty) {
          return const Center(child: Text('ไม่มีงานค้างในระบบ'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: activeJobs.length,
          itemBuilder: (context, index) {
            final job = activeJobs[index].value;
            return Card(
              elevation: 3,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                title: Text('งาน ${job['jobType']}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  'ลูกค้า: ${job['clientName']}\nช่าง: ${job['assignedStaff']}\nสถานะ: ${job['status']}',
                ),
                isThreeLine: true,
              ),
            );
          },
        );
      },
    );
  }
}
