import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class UserAppointmentForm extends StatefulWidget {
  const UserAppointmentForm({super.key});

  @override
  State<UserAppointmentForm> createState() => _UserAppointmentFormState();
}

class _UserAppointmentFormState extends State<UserAppointmentForm> {
  final _formKey = GlobalKey<FormState>();
  String _jobType = 'ซ่อมบำรุง';

  // เพิ่มการประกาศ Controller ให้ชัดเจน
  final _detailController = TextEditingController();
  final _locationController = TextEditingController();
  final _dateTimeController = TextEditingController();
  final _contactController = TextEditingController();
  final _contactNameController = TextEditingController();

  // สำคัญ: ต้องล้างข้อมูล Controller เมื่อไม่ได้ใช้งานเพื่อประหยัด RAM
  @override
  void dispose() {
    _detailController.dispose();
    _locationController.dispose();
    _dateTimeController.dispose();
    _contactController.dispose();
    _contactNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      title: const Row(
        children: [
          Icon(Icons.edit_calendar, color: Colors.blueGrey),
          SizedBox(width: 10),
          Text('แจ้งนัดหมายบริการ'),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'ข้อมูลนี้จะถูกส่งไปยังเจ้าหน้าที่เพื่อจัดตารางงาน',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  value: _jobType,
                  decoration: const InputDecoration(
                    labelText: 'ประเภทบริการ',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    'ติดตั้ง',
                    'ซ่อมบำรุง',
                    'โอเวอร์ฮอล คอมเพรสเซอร์',
                    'งานไฟฟ้า',
                    'งานท่อแอร์'
                  ]
                      .map(
                        (label) =>
                            DropdownMenuItem(value: label, child: Text(label)),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _jobType = value!),
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  _detailController,
                  'รายละเอียดสิ่งที่ต้องการให้ทำ',
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  _locationController,
                  'สถานที่ติดตั้ง/หน้างาน',
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  _dateTimeController,
                  'วันที่และเวลาที่ท่านสะดวก',
                  icon: Icons.event,
                  hint: 'เช่น วันจันทร์ที่ 26 ช่วงเช้า',
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  _contactNameController,
                  'ชื่อผู้ติดต่อ',
                  icon: Icons.person,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  _contactController,
                  'เบอร์โทรศัพท์ติดต่อกลับ',
                  icon: Icons.phone,
                  isPhone: true,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueGrey[800],
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          onPressed: _submitForm,
          child: const Text(
            'ส่งข้อมูลนัดหมาย',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    IconData? icon,
    String? hint,
    int maxLines = 1,
    bool isPhone = false,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon != null ? Icon(icon) : null,
        border: const OutlineInputBorder(),
      ),
      validator: (v) =>
          v == null || v.isEmpty ? 'กรุณาระบุข้อมูลในช่องนี้' : null,
    );
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      try {
        final user = FirebaseAuth.instance.currentUser;

        // บันทึกลงโหนด service_requests
        await FirebaseDatabase.instance
            .ref()
            .child('service_requests')
            .push()
            .set({
          'userId': user?.uid,
          'userEmail': user?.email,
          'jobType': _jobType,
          'detail': _detailController.text.trim(),
          'location': _locationController.text.trim(),
          'preferredDateTime': _dateTimeController.text.trim(),
          'contactPhone': _contactController.text.trim(),
          'status': 'Pending', // สถานะเริ่มต้นสำหรับ Admin ตรวจสอบ
          'createdAt': ServerValue.timestamp,
        });

        if (mounted) {
          Navigator.pop(context);
          _showSuccess(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('เกิดข้อผิดพลาด: ${e.toString()}')),
          );
        }
      }
    }
  }

  void _showSuccess(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('สำเร็จ'),
        content: const Text(
          'ระบบบันทึกข้อมูลนัดหมายของท่านเรียบร้อยแล้ว เจ้าหน้าที่จะติดต่อกลับโดยเร็วที่สุด',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('รับทราบ'),
          ),
        ],
      ),
    );
  }
}
