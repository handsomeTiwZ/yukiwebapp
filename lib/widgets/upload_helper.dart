import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class UploadHelper {
  /// แปลงรูปภาพเป็น base64 data URI string แล้ว return กลับ
  /// (ไม่ใช้ Firebase Storage แล้ว — เก็บ base64 ลง Realtime Database แทน)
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

      debugPrint('📤 Converting image to base64: $folder/$fileName');

      Uint8List bytes;

      if (kIsWeb && webImage != null) {
        debugPrint('🌐 Using Web image (Uint8List)');
        bytes = webImage;
      } else if (imageFile != null) {
        debugPrint('📱 Reading Mobile file');
        bytes = await imageFile.readAsBytes();
      } else {
        debugPrint('❌ No valid image source');
        return null;
      }

      // แปลงเป็น base64
      onProgress(50);
      final base64String = await compute(_bytesToBase64, bytes);
      onProgress(100);

      debugPrint('✅ Base64 conversion completed (${base64String.length} chars)');
      return base64String;
    } catch (e) {
      debugPrint('❌ Base64 conversion error: $e');
      return null;
    }
  }

  static Future<List<String>> uploadMultipleImages({
    required List<File> imageFiles,
    required List<Uint8List> webImages,
    required String folder,
    required Function(int) onProgress,
  }) async {
    List<String> base64Images = [];
    int totalFiles = imageFiles.length;

    for (int i = 0; i < totalFiles; i++) {
      try {
        String fileName = '${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

        String? base64 = await uploadImage(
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

        if (base64 != null) {
          base64Images.add(base64);
        }
      } catch (e) {
        debugPrint('❌ Error converting image $i: $e');
      }
    }

    return base64Images;
  }

  /// Helper: แปลง bytes เป็น base64 data URI (ทำใน isolate ผ่าน compute)
  static String _bytesToBase64(Uint8List bytes) {
    final base64Data = base64Encode(bytes);
    return 'data:image/jpeg;base64,$base64Data';
  }
}
