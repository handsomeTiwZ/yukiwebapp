import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:yuki_web_app/SetupProfilePage.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.blueGrey),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          image: const DecorationImage(
            image: AssetImage('assets/images/regis.jpg'),
            fit: BoxFit.cover,
            opacity: 0.4, // ปรับความโปร่งใสของภาพพื้นหลัง
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                children: [
                  // ส่วนหัว
                  const Text(
                    'สร้างบัญชีใหม่',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 0, 0, 0),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('กรุณากรอกข้อมูลเพื่อเริ่มต้นใช้งาน',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54)),
                  const SizedBox(height: 40),

                  // --- ช่องกรอกข้อมูล ---
                  _buildTextField(
                    _nameController,
                    'ชื่อผู้ใช้',
                    Icons.person_outline,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    _emailController,
                    'อีเมล',
                    Icons.email_outlined,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    _passwordController,
                    'รหัสผ่าน',
                    Icons.lock_outline,
                    isPassword: true,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    _confirmPasswordController,
                    'ยืนยันรหัสผ่านอีกครั้ง',
                    Icons.lock_reset,
                    isPassword: true,
                  ),

                  const SizedBox(height: 32),

                  // --- ปุ่มสมัครสมาชิก ---
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      // ในปุ่ม ElevatedButton ของหน้าสมัครสมาชิก
                      onPressed: () async {
                        try {
                          // 1. สร้างบัญชีใน Firebase Auth
                          final userCredential = await FirebaseAuth.instance
                              .createUserWithEmailAndPassword(
                            email: _emailController.text,
                            password: _passwordController.text,
                          );

                          // 2. ถ้าสำเร็จ (ไม่มี error) ให้เปลี่ยนหน้าไป Setup Profile ทันที
                          if (userCredential.user != null) {
                            if (!mounted) return; // เช็คความปลอดภัยของ Context
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SetupProfilePage(),
                              ),
                            );
                          }
                        } catch (e) {
                          // ถ้ามี Error เช่น อีเมลซ้ำ หรือ รหัสผ่านง่ายไป
                          print("Error: $e");
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueGrey[800],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        'สมัครสมาชิก',
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('มีบัญชีอยู่แล้ว?'),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'เข้าสู่ระบบ',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ฟังก์ชันช่วยสร้าง TextField ให้โค้ดสะอาดขึ้น
  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
