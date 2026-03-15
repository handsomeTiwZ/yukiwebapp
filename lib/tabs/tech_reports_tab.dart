import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class TechnicianReportsTab extends StatefulWidget {
  const TechnicianReportsTab({super.key});

  @override
  State<TechnicianReportsTab> createState() => _TechnicianReportsTabState();
}

class _TechnicianReportsTabState extends State<TechnicianReportsTab> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  Future<String?> _uploadImage(
    File? imageFile,
    Uint8List? webImage,
    String jobId,
  ) async {
    try {
      String fileName = 'image_${DateTime.now().millisecondsSinceEpoch}.jpg';
      String storagePath = 'jobs/$jobId/quotationImage/$fileName';

      Reference ref = FirebaseStorage.instance.ref().child(storagePath);
      UploadTask uploadTask;

      if (kIsWeb && webImage != null) {
        uploadTask = ref.putData(
          webImage,
          SettableMetadata(contentType: 'image/jpeg'),
        );
      } else if (imageFile != null) {
        uploadTask = ref.putFile(
          imageFile,
          SettableMetadata(contentType: 'image/jpeg'),
        );
      } else {
        return null;
      }

      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseDatabase.instance.ref('jobs').onValue,
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Center(child: Text('ยังไม่มีรายงานจากหน้างาน'));
        }

        Map data = snapshot.data!.snapshot.value as Map;

        final reports = data.entries.where((e) {
          final job = e.value;
          return job['toolsRequired'] != null &&
              job['status'] != 'เสนอราคาแล้ว';
        }).toList();

        if (reports.isEmpty) {
          return const Center(child: Text('ไม่มีงานที่รอเสนอราคา'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final job = reports[index].value;
            final jobId = reports[index].key;

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ExpansionTile(
                leading: const Icon(Icons.build, color: Colors.blueAccent),
                title: Text(
                  'งาน: ${job['jobType']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'สถานะ: ${job['status']} | ช่าง: ${job['assignedStaff']}',
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow(
                            'เครื่องมือที่เบิก:', job['toolsRequired']),
                        _buildInfoRow('วัสดุที่ใช้:', job['materialsUsed']),
                        if (job['workPhotoUrls'] != null)
                          ..._buildPhotoSection(
                              'รูปถ่ายหน้างาน:', job['workPhotoUrls']),
                        const Divider(height: 30),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isUploading
                                  ? Colors.grey
                                  : const Color(0xFF1A3B5D),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _isUploading
                                ? null
                                : () =>
                                    _showQuotationDialog(context, jobId, job),
                            icon: _isUploading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded),
                            label: Text(
                              _isUploading
                                  ? 'กำลังส่ง...'
                                  : 'ตรวจสอบและส่งใบเสนอราคา',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> _buildPhotoSection(String title, dynamic photoUrls) {
    List<String> urls = [];

    if (photoUrls is List) {
      urls = photoUrls.cast<String>();
    } else if (photoUrls is String && photoUrls.isNotEmpty) {
      urls = [photoUrls];
    }

    if (urls.isEmpty) return [];

    return [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: urls.asMap().entries.map((entry) {
          int idx = entry.key;
          return GestureDetector(
            onTap: () => _showFullImage(entry.value),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image, size: 32, color: Colors.grey[400]),
                  const SizedBox(height: 4),
                  Text(
                    'รูป ${idx + 1}',
                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
    ];
  }

  void _showFullImage(String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text('ดูรูปภาพ'),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) => const Icon(Icons.broken_image,
                    size: 100, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuotationDialog(BuildContext context, String jobId, Map jobData) {
    final priceController = TextEditingController();
    File? dialogImageFile;
    Uint8List? dialogWebImage;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (buildContext, setDialogState) {
          return Dialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ส่งใบเสนอราคาให้ลูกค้า',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),
                    TextField(
                      controller: priceController,
                      decoration: const InputDecoration(
                        labelText: 'ยอดเงินรวม (บาท)',
                        prefixIcon: Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 20),
                    const Text('เลือกรูปภาพใบเสนอราคา:',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        final XFile? pickedFile = await _picker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 80,
                          maxWidth: 1024,
                          maxHeight: 1024,
                        );

                        if (pickedFile != null) {
                          if (kIsWeb) {
                            var f = await pickedFile.readAsBytes();
                            setDialogState(() {
                              dialogWebImage = f;
                              dialogImageFile = File(pickedFile.path);
                            });
                          } else {
                            setDialogState(() {
                              dialogImageFile = File(pickedFile.path);
                            });
                          }
                        }
                      },
                      child: Container(
                        height: 100,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: dialogImageFile != null || dialogWebImage != null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.check_circle,
                                      size: 40, color: Colors.green),
                                  const SizedBox(height: 8),
                                  const Text('เลือกรูปแล้ว',
                                      style: TextStyle(
                                          color: Colors.green,
                                          fontWeight: FontWeight.bold)),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.cloud_upload,
                                      size: 40, color: Colors.grey[400]),
                                  const SizedBox(height: 8),
                                  Text('แตะเพื่อเลือกรูปใบเสนอราคา',
                                      style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 12)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(buildContext),
                          child: const Text('ยกเลิก'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(buildContext);
                            _sendQuotation(context, jobId, priceController.text,
                                dialogImageFile, dialogWebImage);
                          },
                          child: const Text('ยืนยันส่ง'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ).then((_) {
      priceController.dispose();
    });
  }

  Future<void> _sendQuotation(BuildContext context, String jobId, String price,
      File? imageFile, Uint8List? webImage) async {
    try {
      if (price.isEmpty) {
        _showSnackBar(context, 'กรุณากรอกราคา');
        return;
      }

      if (imageFile == null && webImage == null) {
        _showSnackBar(context, 'กรุณาเลือกรูปภาพ');
        return;
      }

      setState(() => _isUploading = true);

      String? imageUrl = await _uploadImage(imageFile, webImage, jobId);

      if (imageUrl == null) {
        if (mounted) {
          _showSnackBar(context, 'ไม่สามารถอัปโหลดรูปภาพ');
          setState(() => _isUploading = false);
        }
        return;
      }

      await FirebaseDatabase.instance.ref('jobs/$jobId').update({
        'quotationPrice': price,
        'quotationUrl': imageUrl,
        'status': 'เสนอราคาแล้ว',
        'quoteSentAt': ServerValue.timestamp,
      });

      if (mounted) {
        setState(() => _isUploading = false);
        _showSnackBar(context, 'ส่งใบเสนอราคาเรียบร้อยแล้ว');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
        _showSnackBar(context, 'Error: $e');
      }
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildInfoRow(String title, String? content) {
    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          Text(content ?? 'ไม่มีข้อมูล',
              style: const TextStyle(color: Colors.black87)),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
