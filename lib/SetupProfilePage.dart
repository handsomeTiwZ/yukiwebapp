import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'main.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class SetupProfilePage extends StatefulWidget {
  const SetupProfilePage({super.key});

  @override
  State<SetupProfilePage> createState() => _SetupProfilePageState();
}

class _SetupProfilePageState extends State<SetupProfilePage> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _gmailController = TextEditingController();
  final _accessCodeController = TextEditingController();
  File? _imageFile;
  Uint8List? _webImage;
  final ImagePicker _picker = ImagePicker();

  bool _isLoading = false;
  bool _isEmployee = false;

  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _gmailController.dispose();
    _accessCodeController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                _buildAvatar(),
                const SizedBox(height: 24),
                const Text(
                  'ตั้งค่าข้อมูลส่วนตัว',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const Text('บันทึกข้อมูลไปยัง Realtime Database'),
                const SizedBox(height: 40),
                Row(
                  children: [
                    Expanded(child: _buildInput("ชื่อ", _firstNameController)),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _buildInput("นามสกุล", _lastNameController)),
                  ],
                ),
                const SizedBox(height: 16),
                _buildInput(
                  "เบอร์โทรศัพท์",
                  _phoneController,
                  icon: Icons.phone_android,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                ),
                const SizedBox(height: 16),
                _buildInput("อีเมล Gmail", _gmailController,
                    icon: Icons.email_outlined),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text("ฉันเป็นบุคลากร หรือ ช่างติดตั้ง",
                      style: TextStyle(fontSize: 14, color: Colors.blueGrey)),
                  value: _isEmployee,
                  activeColor: Colors.blueGrey[800],
                  onChanged: (bool? value) {
                    setState(() {
                      _isEmployee = value ?? false;
                      if (!_isEmployee) {
                        _accessCodeController.clear();
                      }
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                if (_isEmployee) ...[
                  const SizedBox(height: 8),
                  _buildInput(
                    "ระบุรหัสยืนยันตำแหน่ง",
                    _accessCodeController,
                    icon: Icons.lock_person_outlined,
                  ),
                ],
                const SizedBox(height: 40),
                _buildSubmitButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1024,
      maxHeight: 1024,
    );

    if (pickedFile != null) {
      if (kIsWeb) {
        var f = await pickedFile.readAsBytes();
        setState(() {
          _webImage = f;
          _imageFile = File(pickedFile.path);
        });
      } else {
        setState(() {
          _imageFile = File(pickedFile.path);
        });
      }
    }
  }

  Future<String?> _uploadImage(String uid) async {
    try {
      String fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      String storagePath = 'profile_images/$uid/$fileName';

      debugPrint('📤 Uploading profile: $storagePath');

      Reference ref = FirebaseStorage.instance.ref().child(storagePath);
      UploadTask uploadTask;

      if (kIsWeb && _webImage != null) {
        debugPrint('🌐 Web profile upload: ${_webImage!.length} bytes');
        uploadTask = ref.putData(
          _webImage!,
          SettableMetadata(contentType: 'image/jpeg'),
        );
      } else if (_imageFile != null) {
        debugPrint('📱 Mobile profile upload: ${_imageFile!.path}');
        uploadTask = ref.putFile(
          _imageFile!,
          SettableMetadata(contentType: 'image/jpeg'),
        );
      } else {
        return null;
      }

      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint('✅ Profile uploaded: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      debugPrint('❌ Upload error: $e');
      return null;
    }
  }

  Future<String?> _getImageBase64() async {
    try {
      Uint8List bytes;
      if (kIsWeb) {
        if (_webImage == null) return null;
        bytes = _webImage!;
      } else {
        if (_imageFile == null) return null;
        bytes = await _imageFile!.readAsBytes();
      }

      return await compute(_bytesToBase64, bytes);
    } catch (e) {
      debugPrint('Base64 encode error: $e');
      return null;
    }
  }

  static String _bytesToBase64(Uint8List bytes) {
    final base64Data = base64Encode(bytes);
    return 'data:image/jpeg;base64,$base64Data';
  }

  Future<void> _saveToRealtimeDB() async {
    if (_firstNameController.text.isEmpty ||
        _lastNameController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _gmailController.text.isEmpty) {
      _showSnackBar("กรุณากรอกข้อมูลส่วนตัวให้ครบถ้วน");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("ไม่พบผู้ใช้งาน");

      String? imageUrl;
      if (_imageFile != null || _webImage != null) {
        imageUrl = await _uploadImage(user.uid);
      }

      String inputCode = _accessCodeController.text.trim();
      String finalRole = 'General';
      if (inputCode == 'ADMIN1234') {
        finalRole = 'Admin';
      } else if (inputCode == 'STAFF5678') {
        finalRole = 'Staff';
      }

      final String? base64Image = await _getImageBase64();

      await _dbRef.child('users').child(user.uid).set({
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'gmail': _gmailController.text.trim(),
        'role': finalRole,
        'profilePic': imageUrl ?? "",
        'profilePicBase64': base64Image ?? "",
        'updatedAt': ServerValue.timestamp,
      });

      if (mounted) {
        _showSnackBar("✅ ลงทะเบียนสำเร็จ");
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (context) => const MainWebScreen()));
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar("❌ เกิดข้อผิดพลาด: ${e.toString()}");
    }
  }

  Widget _buildAvatar() {
    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        children: [
          CircleAvatar(
            radius: 60,
            backgroundColor: Colors.blueGrey[50],
            backgroundImage: _webImage != null
                ? MemoryImage(_webImage!)
                : (_imageFile != null ? FileImage(_imageFile!) : null)
                    as ImageProvider?,
            child: (_imageFile == null && _webImage == null)
                ? const Icon(Icons.person, size: 80, color: Colors.blueGrey)
                : null,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: CircleAvatar(
              backgroundColor: Colors.blueGrey[800],
              radius: 18,
              child:
                  const Icon(Icons.camera_alt, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput(
    String label,
    TextEditingController controller, {
    IconData? icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon) : null,
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveToRealtimeDB,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueGrey[800],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'เริ่มใช้งานเลย',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
      ),
    );
  }
}
