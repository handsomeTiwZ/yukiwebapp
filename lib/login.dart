import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:yuki_web_app/main.dart';
import 'register_page.dart';
import 'SetupProfilePage.dart';
import 'jobs.dart';
import 'admin_jobs.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- 1. ฟังก์ชัน Google Sign-In (นำกลับมาแล้ว) ---
  Future<void> _handleGoogleSignIn() async {
    try {
      setState(() => _isLoading = true);
      GoogleAuthProvider googleProvider = GoogleAuthProvider();
      final userCredential =
          await FirebaseAuth.instance.signInWithPopup(googleProvider);

      if (userCredential.user != null && mounted) {
        // หลังจาก Login ด้วย Google ให้ไปเช็ค Role หรือตั้งค่าโปรไฟล์
        _checkRoleAndNavigate(userCredential.user!.uid);
      }
    } catch (e) {
      _showError("Google Sign-In Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. ฟังก์ชัน Email/Password Login ---
  Future<void> _handleLogin() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showError("กรุณากรอกอีเมลและรหัสผ่าน");
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (userCredential.user != null && mounted) {
        _checkRoleAndNavigate(userCredential.user!.uid);
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "เข้าสู่ระบบล้มเหลว");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 3. ฟังก์ชันเช็ค Role และเปลี่ยนหน้า (Logic กลาง) ---
  Future<void> _checkRoleAndNavigate(String uid) async {
    DataSnapshot snapshot =
        await FirebaseDatabase.instance.ref("users/$uid").get();

    if (snapshot.exists) {
      Map data = snapshot.value as Map;
      String role = data['role'] ?? 'General';

      Widget nextScreen;
      if (role == 'Admin') {
        nextScreen = const AdminManageRequestsPage();
      } else if (role == 'Staff') {
        nextScreen = const AssignedJobsPage();
      } else {
        nextScreen = const MainWebScreen();
      }

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => nextScreen),
          (route) => false,
        );
      }
    } else {
      // ถ้า Login สำเร็จแต่ยังไม่มีข้อมูลใน DB ให้ไปหน้า SetupProfile
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const SetupProfilePage()),
        );
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/login_bg.jpg'),
            fit: BoxFit.cover,
            opacity: 0.5,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: screenWidth > 600 ? 450 : screenWidth * 0.9,
              ),
              padding: const EdgeInsets.all(32.0),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'YUKI ENGINEERING',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: screenWidth > 600 ? 48 : 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                      color: const Color.fromARGB(255, 0, 255, 17),
                      shadows: [
                        Shadow(
                            offset: const Offset(2, 2),
                            blurRadius: 4,
                            color: Colors.black.withOpacity(0.8)),
                        const Shadow(
                            offset: Offset(0, 0),
                            blurRadius: 15,
                            color: Color.fromARGB(255, 0, 255, 17)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  _buildInput(_emailController, 'อีเมล', Icons.email_outlined),
                  const SizedBox(height: 16),
                  _buildInput(
                      _passwordController, 'รหัสผ่าน', Icons.lock_outline,
                      obscure: true),
                  const SizedBox(height: 32),

                  // ปุ่ม Login หลัก
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 0, 255, 17)
                            .withOpacity(0.8),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.black)
                          : const Text('เข้าสู่ระบบ',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                  ),

                  const SizedBox(height: 16),
                  const Text("หรือ", style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),

                  // --- ปุ่ม Google Login (เอากลับมาไว้ตรงนี้) ---
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _handleGoogleSignIn,
                      icon: const Icon(Icons.account_circle,
                          color: Colors.white, size: 28),
                      label: const Text('เข้าสู่ระบบด้วย Google',
                          style: TextStyle(color: Colors.white, fontSize: 18)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white38),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const RegisterPage())),
                    child: const Text('ยังไม่มีบัญชี? ลงทะเบียนที่นี่',
                        style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput(
      TextEditingController controller, String label, IconData icon,
      {bool obscure = false}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        prefixIcon: Icon(icon, color: Colors.white70),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Colors.white24)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide:
                const BorderSide(color: Color.fromARGB(255, 0, 255, 17))),
      ),
    );
  }
}
