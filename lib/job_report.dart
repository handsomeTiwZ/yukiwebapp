import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class JobReportPage extends StatefulWidget {
  final String jobId;
  final Map jobData;

  const JobReportPage({super.key, required this.jobId, required this.jobData});

  @override
  State<JobReportPage> createState() => _JobReportPageState();
}

class _JobReportPageState extends State<JobReportPage> {
  final _toolController = TextEditingController();
  final _materialController = TextEditingController();
  List<File> _imageFiles = [];
  List<Uint8List> _webImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _toolController.text = widget.jobData['toolsRequired'] ?? '';
    _materialController.text = widget.jobData['materialsUsed'] ?? '';
  }

  @override
  void dispose() {
    _toolController.dispose();
    _materialController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final List<XFile>? pickedFiles = await _picker.pickMultiImage(
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (pickedFiles != null && pickedFiles.isNotEmpty) {
        for (var pickedFile in pickedFiles) {
          if (kIsWeb) {
            final bytes = await pickedFile.readAsBytes();
            if (mounted) {
              setState(() {
                _webImages.add(bytes);
                _imageFiles.add(File(pickedFile.path));
              });
            }
          } else {
            if (mounted) {
              setState(() {
                _imageFiles.add(File(pickedFile.path));
              });
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
        );
      }
    }
  }

  Future<List<String>> _uploadImages(String jobId) async {
    List<String> urls = [];
    int totalImages = _imageFiles.length;

    for (int i = 0; i < totalImages; i++) {
      try {
        String fileName =
            'image_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
        String storagePath = 'jobs/$jobId/workPhotos/$fileName';

        Reference ref = FirebaseStorage.instance.ref().child(storagePath);
        UploadTask uploadTask;

        if (kIsWeb && i < _webImages.length) {
          uploadTask = ref.putData(
            _webImages[i],
            SettableMetadata(contentType: 'image/jpeg'),
          );
        } else if (i < _imageFiles.length) {
          uploadTask = ref.putFile(
            _imageFiles[i],
            SettableMetadata(contentType: 'image/jpeg'),
          );
        } else {
          continue;
        }

        TaskSnapshot snapshot = await uploadTask;
        String url = await snapshot.ref.getDownloadURL();
        urls.add(url);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
          );
        }
      }
    }

    return urls;
  }

  Future<void> _sendToAdmin() async {
    if (_toolController.text.isEmpty || _materialController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('กรุณากรอกข้อมูลเครื่องมือและวัสดุให้ครบถ้วน')),
      );
      return;
    }

    if (_imageFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเลือกรูปภาพอย่างน้อย 1 รูป')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      List<String> imageUrls = await _uploadImages(widget.jobId);

      if (imageUrls.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ไม่สามารถอัปโหลดรูปภาพได้')),
          );
        }
        setState(() => _isSaving = false);
        return;
      }

      await FirebaseDatabase.instance.ref('jobs/${widget.jobId}').update({
        'toolsRequired': _toolController.text.trim(),
        'materialsUsed': _materialController.text.trim(),
        'workPhotoUrls': imageUrls,
        'updatedAt': ServerValue.timestamp,
      });

      if (mounted) {
        setState(() => _isSaving = false);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ ส่งข้อมูลสำเร็จ')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ เกิดข้อผิดพลาด: $e')),
        );
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _imageFiles.removeAt(index);
      if (kIsWeb && index < _webImages.length) {
        _webImages.removeAt(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => !_isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('รายงานรายละเอียดหน้างาน'),
          backgroundColor: Colors.blueGrey[50],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('🛠 เครื่องมือที่ใช้/เบิก'),
              _buildTextField(
                _toolController,
                'เช่น เกจวัดน้ำยา, เครื่องแวคคั่ม, ชุดเชื่อม',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('📦 วัสดุ/อุปกรณ์ที่ใช้ไป'),
              _buildTextField(
                _materialController,
                'เช่น น้ำยา R32 (2kg), ท่อทองแดง 4 เมตร, เทปพันสายไฟ',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle(
                  '📸 รูปถ่ายหน้างาน (${_imageFiles.length} รูป)'),
              _buildImagePicker(),
              const SizedBox(height: 40),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return Column(
      children: [
        if (_imageFiles.isNotEmpty)
          Container(
            height: 120,
            margin: const EdgeInsets.only(bottom: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _imageFiles.length,
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: kIsWeb && index < _webImages.length
                              ? MemoryImage(_webImages[index])
                              : FileImage(_imageFiles[index]) as ImageProvider,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 12,
                      child: GestureDetector(
                        onTap: () => _removeImage(index),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        GestureDetector(
          onTap: _isSaving ? null : _pickImage,
          child: Container(
            height: 80,
            width: double.infinity,
            decoration: BoxDecoration(
              color: _isSaving ? Colors.grey[200] : Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_photo_alternate,
                    size: 32, color: Colors.grey[400]),
                const SizedBox(height: 4),
                Text(
                  _isSaving ? 'กำลังอัปโหลด...' : 'แตะเพื่อเพิ่มรูปภาพ',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.blueGrey,
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      enabled: !_isSaving,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: _isSaving ? Colors.grey : Colors.blueGrey[800],
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _isSaving ? null : _sendToAdmin,
        icon: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.send, color: Colors.white),
        label: Text(
          _isSaving ? 'กำลังส่งข้อมูล...' : 'ส่งข้อมูลให้แอดมิน',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    );
  }
}
