import 'dart:convert';
import 'package:http/http.dart' as http;

class CloudinaryService {
  final String _cloudName = 'dy6onluzv';
  final String _uploadPreset = 'flutter_upload';

  Future<String?> uploadBase64Image(String base64String) async {
    try {
      final url = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
      );

      // Remove data:image prefix if already exists
      String cleanBase64 = base64String;

      if (cleanBase64.contains(',')) {
        cleanBase64 = cleanBase64.split(',').last;
      }

      final response = await http.post(
        url,
        body: {
          'upload_preset': _uploadPreset,
          'file': 'data:image/png;base64,$cleanBase64',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['secure_url'];
      } else {
        print(
          'Cloudinary Error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }
    } catch (e) {
      print('Cloudinary Exception: $e');
      return null;
    }
  }
}