import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class FinalJobReportPage extends StatefulWidget {
  final String jobId;
  final Map jobData;

  const FinalJobReportPage({super.key, required this.jobId, required this.jobData});

  @override
  State<FinalJobReportPage> createState() => _FinalJobReportPageState();
}

class _FinalJobReportPageState extends State<FinalJobReportPage> {
  final _solutionController = TextEditingController();
  final _progressImageController = TextEditingController();
  bool _isSaving = false;

  Future<void> _completeJob() async {
    if (_solutionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('กรุณากรอกวิธีการแก้ไขงาน')));
      return;
    }

    setState(() => _isSaving = true);
    try {
      await FirebaseDatabase.instance.ref('jobs/${widget.jobId}').update({
        'status': 'เสร็จสิ้น',
        'repairMethod': _solutionController.text.trim(),
        'progressPhotoUrl': _progressImageController.text.trim(),
        'completedAt': ServerValue.timestamp,
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ปิดงานเสร็จสมบูรณ์เรียบร้อยแล้ว')));
      }
    } catch (e) {
      setState(() => _isSaving = false);
      debugPrint("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('บันทึกการดำเนินงาน')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('งาน: ${widget.jobData['jobType']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(height: 30),
            
            const Text('🛠 วิธีการแก้ไข/ดำเนินการ:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _solutionController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'อธิบายขั้นตอนที่ช่างทำการแก้ไข เช่น ล้างคอยล์เย็น, เติมน้ำยา...',
                border: OutlineInputBorder(),
              ),
            ),
            
            const SizedBox(height: 20),
            const Text('📸 รูปภาพระหว่างดำเนินงาน (Link):', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _progressImageController,
              decoration: const InputDecoration(
                hintText: 'วางลิงก์รูปภาพขณะปฏิบัติงาน',
                prefixIcon: Icon(Icons.image),
                border: OutlineInputBorder(),
              ),
            ),
            
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                onPressed: _isSaving ? null : _completeJob,
                child: _isSaving 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('ปิดงานเสร็จสมบูรณ์', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}