import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String _cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'YOUR_CLOUDINARY_CLOUD_NAME',
  );
  static const String _uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'YOUR_UNSIGNED_PRESET',
  );

  /// Uploads file bytes using auto/upload (Handles PDFs, Word docs, and images perfectly)
  static Future<String?> uploadBytes(Uint8List bytes, String filename) async {
    if (_cloudName == 'YOUR_CLOUDINARY_CLOUD_NAME') {
      return 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400';
    }

    try {
      // auto/upload automatically routes PDFs/docs to raw and images to image storage
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/auto/upload');

      var request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['secure_url'] as String?; // Returns the exact valid Cloudinary URL
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }
}