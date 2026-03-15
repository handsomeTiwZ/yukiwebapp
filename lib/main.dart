import 'package:flutter/material.dart';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart'; // เพิ่มสำหรับดึงชื่อ
import 'check_status.dart';
import 'home_page.dart';
import 'login.dart';
import 'EditProfilePage.dart';
import 'jobs.dart';
import 'admin_jobs.dart';
import 'user_appointment_form.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyBAMrb5y8zQSsNKcJaITAld4sSiiiI96d8",
      authDomain: "yuki-ae4bd.firebaseapp.com",
      projectId: "yuki-ae4bd",
      storageBucket: "yuki-ae4bd.firebasestorage.app",
      messagingSenderId: "577520631346",
      appId: "1:577520631346:web:b536d9cd7be81bda0e462b",
      // เพิ่ม databaseURL เพื่อให้ Realtime Database ทำงานได้เสถียร
      databaseURL:
          "https://yuki-ae4bd-default-rtdb.asia-southeast1.firebasedatabase.app/",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Yuki App',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blueGrey),
      home: const MainWebScreen(),
    );
  }
}

class MainWebScreen extends StatefulWidget {
  const MainWebScreen({super.key});

  @override
  State<MainWebScreen> createState() => _MainWebScreenState();
}

class _MainWebScreenState extends State<MainWebScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text(
          'YUKI COOLING SERVICE',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey),
        ),
        actions: [
          StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, authSnapshot) {
              final user = authSnapshot.data;

              // กรณีที่ 1: ยังไม่ได้ล็อกอิน (Guest)
              if (user == null) {
                return TextButton.icon(
                  onPressed: () => _showLoginRequiredDialog(context),
                  icon: const Icon(Icons.edit_calendar, size: 18),
                  label: const Text('นัดหมายบริการ'),
                );
              }

              // กรณีที่ 2: ล็อกอินแล้ว ดึงข้อมูล Role จาก Database
              return StreamBuilder<DatabaseEvent>(
                stream:
                    FirebaseDatabase.instance.ref('users/${user.uid}').onValue,
                builder: (context, AsyncSnapshot<DatabaseEvent> dbSnapshot) {
                  String role = 'General'; // ค่าเริ่มต้น

                  if (dbSnapshot.hasData &&
                      dbSnapshot.data!.snapshot.value != null) {
                    final data = dbSnapshot.data!.snapshot.value as Map;
                    role = data['role']?.toString() ?? 'General';
                  }

                  // ตรวจสอบ Role แบบตรงตัว (Case-sensitive ให้ตรงกับใน Firebase)
                  if (role == 'Admin') {
                    return TextButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (c) => const AdminManageRequestsPage())),
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: const Text('ใบนัดหมายงาน'),
                    );
                  } else if (role == 'Staff') {
                    return TextButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (c) => const AssignedJobsPage())),
                      icon: const Icon(Icons.assignment_turned_in, size: 18),
                      label: const Text('งานที่ได้รับ'),
                    );
                  } else {
                    // สำหรับ General หรือบทบาทอื่นๆ ที่ไม่ใช่ Admin/Staff
                    return Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => showDialog(
                              context: context,
                              builder: (c) => const UserAppointmentForm()),
                          icon: const Icon(Icons.edit_calendar, size: 18),
                          label: const Text('นัดหมายบริการ'),
                        ),
                        const SizedBox(width: 12),
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (c) => const CheckStatusPage())),
                          icon: const Icon(Icons.search, size: 18),
                          label: const Text('ตรวจสอบสถานะ'),
                        ),
                      ],
                    );
                  }
                },
              );
            },
          ),
          _buildAuthSection(context),
          const SizedBox(width: 20),
        ],
      ),
      body: const HomePage(),
    );
  }

  void _showLoginRequiredDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ต้องเข้าสู่ระบบ'),
        content: const Text('กรุณาเข้าสู่ระบบเพื่อส่งคำขอนัดหมาย'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
            child: const Text('เข้าสู่ระบบ'),
          ),
        ],
      ),
    );
  }

  // แยกส่วน Auth เพื่อความสะอาดของโค้ด
  Widget _buildAuthSection(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          return _buildProfileIcon(context, snapshot.data!);
        } else {
          return IconButton(
            icon: const Icon(
              Icons.account_circle,
              size: 30,
              color: Colors.blueGrey,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const LoginPage()),
            ),
          );
        }
      },
    );
  }

  // ปรับปรุงส่วนเมนูโปรไฟล์ให้ดึงข้อมูลจาก Realtime Database มาแสดง
// ค้นหาฟังก์ชัน _buildProfileIcon ในไฟล์ main.dart และแก้ไขตามนี้ครับ
  Widget _buildProfileIcon(BuildContext context, User user) {
    return StreamBuilder(
      stream: FirebaseDatabase.instance
          .ref()
          .child('users')
          .child(user.uid)
          .onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        String displayName = "ผู้ใช้งาน";
        String email = user.email ?? "no-email";
        String? profilePicUrl; // ตัวแปรสำหรับเก็บ URL รูปภาพ
        String? profilePicBase64; // ตัวแปรสำหรับเก็บ Base64 รูปภาพ

        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          displayName =
              "${data['firstName'] ?? ''} ${data['lastName'] ?? ''}".trim();
          profilePicUrl = data['profilePic'];
          profilePicBase64 = data['profilePicBase64'];
          if (displayName.isEmpty) displayName = "ผู้ใช้งาน";
        }

        ImageProvider? profileImage;
        if (profilePicBase64 != null && profilePicBase64.isNotEmpty) {
          try {
            String base64Data = profilePicBase64;
            if (base64Data.startsWith('data:image')) {
              final commaIndex = base64Data.indexOf(',');
              if (commaIndex != -1) {
                base64Data = base64Data.substring(commaIndex + 1);
              }
            }
            profileImage = MemoryImage(base64Decode(base64Data));
          } catch (_) {
            // Ignore invalid base64 and fallback to URL
          }
        }

        if (profileImage == null &&
            profilePicUrl != null &&
            profilePicUrl.isNotEmpty) {
          profileImage = NetworkImage(profilePicUrl);
        }

        return PopupMenuButton<int>(
          // --- เปลี่ยนส่วน Icon ตรงนี้ ---
          icon: CircleAvatar(
            radius: 18,
            backgroundColor: Colors.blueGrey[100],
            // ถ้ามี URL/Base64 ให้ใช้ ImageProvider ถ้าไม่มีให้ใช้ Icon ปกติ
            backgroundImage: profileImage,
            child: profileImage == null
                ? const Icon(Icons.person, size: 20, color: Colors.blueGrey)
                : null,
          ),
          // ----------------------------
          onSelected: (value) async {
            if (value == 1) {
              Navigator.push(context,
                  MaterialPageRoute(builder: (c) => const EditProfilePage()));
            } else if (value == 2) {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (c) => const MainWebScreen()),
                  (route) => false,
                );
              }
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(displayName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.black)),
                  Text(email,
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 1,
              child: Row(children: [
                Icon(Icons.edit, size: 18),
                SizedBox(width: 8),
                Text('แก้ไขโปรไฟล์')
              ]),
            ),
            const PopupMenuItem(
              value: 2,
              child: Row(children: [
                Icon(Icons.logout, size: 18, color: Colors.red),
                SizedBox(width: 8),
                Text('ออกจากระบบ')
              ]),
            ),
          ],
        );
      },
    );
  }
}
