import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryUploadResult {
  final String secureUrl;
  final int bytes;
  final String resourceType;

  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.bytes,
    required this.resourceType,
  });
}

class CloudinaryException implements Exception {
  final String message;
  const CloudinaryException(this.message);

  @override
  String toString() => message;
}

/// Handles unsigned image (<= 10MB) and video (<= 50MB) uploads to Cloudinary.
class CloudinaryService {
  static const int maxImageBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxVideoBytes = 50 * 1024 * 1024; // 50 MB

  static bool isSizeValid({required int bytes, required bool isVideo}) {
    final limit = isVideo ? maxVideoBytes : maxImageBytes;
    return bytes > 0 && bytes <= limit;
  }

  Future<CloudinaryUploadResult> uploadUnsigned({
    required XFile file,
    required bool isVideo,
    required String cloudName,
    required String uploadPreset,
  }) async {
    if (cloudName.trim().isEmpty || uploadPreset.trim().isEmpty) {
      throw const CloudinaryException('Cloudinary credentials not configured');
    }

    final bytes = await file.readAsBytes();
    if (!isSizeValid(bytes: bytes.length, isVideo: isVideo)) {
      throw CloudinaryException(
        isVideo
            ? 'Video exceeds 50MB limit'
            : 'Image exceeds 10MB limit',
      );
    }

    final resourceType = isVideo ? 'video' : 'image';
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${cloudName.trim()}/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset.trim()
      ..fields['folder'] = 'zirek_class_chat'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: file.name.isNotEmpty
              ? file.name
              : (isVideo ? 'video.mp4' : 'image.jpg'),
        ),
      );

    final streamed = await request.send();
    final responseBody = await streamed.stream.bytesToString();

    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw CloudinaryException(
        'Cloudinary upload failed (${streamed.statusCode}): $responseBody',
      );
    }

    final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
    final secureUrl = decoded['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw const CloudinaryException('Missing secure_url in Cloudinary reply');
    }

    return CloudinaryUploadResult(
      secureUrl: secureUrl,
      bytes: bytes.length,
      resourceType: resourceType,
    );
  }
}
