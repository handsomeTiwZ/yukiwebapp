import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'main.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _gmailController = TextEditingController();
  File? _imageFile;
  Uint8List? _webImage;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;
  bool _isFetching = true;

  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();
  final User? user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadCurrentUserData();
  }

  Future<void> _loadCurrentUserData() async {
    if (user == null) return;
    try {
      final snapshot = await _dbRef.child('users').child(user!.uid).get();
      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        setState(() {
          _firstNameController.text = data['firstName'] ?? '';
          _lastNameController.text = data['lastName'] ?? '';
          _phoneController.text = data['phone'] ?? '';
          _gmailController.text = data['gmail'] ?? '';
          _isFetching = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading data: $e");
      setState(() => _isFetching = false);
    }
  }

  Future<void> _updateProfile() async {
    setState(() => _isLoading = true);
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final Map<String, Object?> updateData = {
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'gmail': _gmailController.text.trim(),
        'lastUpdated': ServerValue.timestamp,
      };

      if (_imageFile != null || _webImage != null) {
        final String? imageUrl = await _uploadImage(user.uid);
        final String? base64Image = await _getImageBase64();

        if (imageUrl != null && imageUrl.isNotEmpty) {
          updateData['profilePic'] = imageUrl;
        }
        if (base64Image != null && base64Image.isNotEmpty) {
          updateData['profilePicBase64'] = base64Image;
        }
      }

      await _dbRef.child('users').child(user.uid).update(updateData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ อัปเดตข้อมูลสำเร็จ')));

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainWebScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('❌ เกิดข้อผิดพลาด: $e')));
      }
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _gmailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แก้ไขข้อมูลส่วนตัว'),
        automaticallyImplyLeading: false,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: _isFetching
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32.0),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    children: [
                      _buildAvatar(),
                      const SizedBox(height: 32),
                      _buildInput("ชื่อ", _firstNameController),
                      const SizedBox(height: 16),
                      _buildInput("นามสกุล", _lastNameController),
                      const SizedBox(height: 16),
                      _buildInput(
                        "เบอร์โทรศัพท์",
                        _phoneController,
                        icon: Icons.phone_android,
                      ),
                      const SizedBox(height: 16),
                      _buildInput(
                        "อีเมล Gmail",
                        _gmailController,
                        icon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 40),
                      _buildSaveButton(),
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
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon) : null,
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _updateProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueGrey[800],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'บันทึกการเปลี่ยนแปลง',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
      ),
    );
  }
}
