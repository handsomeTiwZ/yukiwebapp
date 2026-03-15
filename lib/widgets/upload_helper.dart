import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';

class UploadHelper {
  static Future<String?> uploadImage({
    required File? imageFile,
    required Uint8List? webImage,
    required String fileName,
    required String folder,
    required Function(int) onProgress,
  }) async {
    try {
      // ตรวจสอบว่ามีไฟล์หรือไม่
      if (imageFile == null && webImage == null) {
        debugPrint('❌ No image file to upload');
        return null;
      }

      // สร้าง reference ที่ถูกต้อง
      final String storagePath = '$folder/$fileName';
      final Reference ref = FirebaseStorage.instance.ref().child(storagePath);

      debugPrint('📤 Starting upload to: $storagePath');

      UploadTask uploadTask;

      // อัปโหลดตามประเภท (Web หรือ Mobile)
      if (kIsWeb && webImage != null) {
        debugPrint('🌐 Uploading from Web (Uint8List)');
        uploadTask = ref.putData(
          webImage,
          SettableMetadata(
            contentType: 'image/jpeg',
            customMetadata: {'uploadedAt': DateTime.now().toString()},
          ),
        );
      } else if (imageFile != null) {
        debugPrint('📱 Uploading from Mobile (File)');
        uploadTask = ref.putFile(
          imageFile,
          SettableMetadata(
            contentType: 'image/jpeg',
            customMetadata: {'uploadedAt': DateTime.now().toString()},
          ),
        );
      } else {
        debugPrint('❌ No valid image source');
        return null;
      }

      // ติดตามความคืบหน้า
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        int progress =
            ((snapshot.bytesTransferred / snapshot.totalBytes) * 100).toInt();
        debugPrint('📊 Upload progress: $progress%');
        onProgress(progress);
      });

      // รอให้อัปโหลดเสร็จ
      TaskSnapshot snapshot = await uploadTask;
      debugPrint('✅ Upload completed');

      // ดึง Download URL
      String downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint('🔗 Download URL: $downloadUrl');

      return downloadUrl;
    } catch (e) {
      debugPrint('❌ Upload error: $e');
      return null;
    }
  }

  static Future<List<String>> uploadMultipleImages({
    required List<File> imageFiles,
    required List<Uint8List> webImages,
    required String folder,
    required Function(int) onProgress,
  }) async {
    List<String> urls = [];
    int totalFiles = imageFiles.length;

    for (int i = 0; i < totalFiles; i++) {
      try {
        String fileName = '${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

        String? url = await uploadImage(
          imageFile: imageFiles[i],
          webImage: i < webImages.length ? webImages[i] : null,
          fileName: fileName,
          folder: folder,
          onProgress: (progress) {
            // คำนวณ progress ของไฟล์ทั้งหมด
            int overallProgress = ((i * 100 + progress) ~/ totalFiles);
            onProgress(overallProgress);
          },
        );

        if (url != null) {
          urls.add(url);
        }
      } catch (e) {
        debugPrint('❌ Error uploading image $i: $e');
      }
    }

    return urls;
  }
}
