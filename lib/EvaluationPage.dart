import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class EvaluationPage extends StatefulWidget {
  final String jobId;
  final String jobType;
  final String staffName;

  const EvaluationPage({
    super.key, 
    required this.jobId, 
    required this.jobType, 
    required this.staffName
  });

  @override
  State<EvaluationPage> createState() => _EvaluationPageState();
}

class _EvaluationPageState extends State<EvaluationPage> {
  double _rating = 5; // คะแนนเริ่มต้น
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  Future<void> _submitEvaluation() async {
    setState(() => _isSubmitting = true);
    try {
      // บันทึกผลการประเมินลงในโหนด reviews
      await FirebaseDatabase.instance.ref('reviews').push().set({
        'jobId': widget.jobId,
        'jobType': widget.jobType,
        'staffName': widget.staffName,
        'rating': _rating,
        'comment': _commentController.text.trim(),
        'createdAt': ServerValue.timestamp,
      });

      // อัปเดตที่ตัวงานว่าประเมินแล้ว (เลือกทำหรือไม่ก็ได้)
      await FirebaseDatabase.instance.ref('jobs/${widget.jobId}').update({
        'isReviewed': true,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ขอบคุณสำหรับคำแนะนำและคำติชมครับ'))
        );
        Navigator.pop(context); // กลับไปหน้าสถานะ
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('แบบประเมินความพึงพอใจ')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.verified_user, size: 80, color: Colors.green),
            const SizedBox(height: 16),
            const Text('งานบริการเสร็จสิ้นแล้ว!', 
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('ช่างผู้ดูแล: ${widget.staffName}', style: const TextStyle(color: Colors.grey)),
            const Divider(height: 40),
            
            const Text('ความพึงพอใจต่อการบริการ', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 10),
            
            // ส่วนเลือกคะแนน (แบบง่าย)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  icon: Icon(
                    index < _rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 40,
                  ),
                  onPressed: () => setState(() => _rating = index + 1.0),
                );
              }),
            ),
            Text('คะแนน: $_rating / 5', style: const TextStyle(fontWeight: FontWeight.bold)),
            
            const SizedBox(height: 30),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('ข้อเสนอแนะเพิ่มเติม:', style: TextStyle(fontWeight: FontWeight.bold))
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _commentController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'บอกเราหน่อยว่าคุณประทับใจอะไร หรืออยากให้ปรับปรุงตรงไหน...',
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 40),
            
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey[800],
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSubmitting ? null : _submitEvaluation,
                child: _isSubmitting 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('ส่งแบบประเมิน', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}