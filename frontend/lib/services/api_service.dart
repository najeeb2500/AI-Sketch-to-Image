import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  // For local web testing, use localhost (127.0.0.1).
  // static const String _baseUrl = 'https://najeeb004-sketch-to-image1.hf.space';
 
  //google colab
  static const String _baseUrl = 'https://unagglomerative-incorruptibly-kelli.ngrok-free.dev';

  Future<String?> generateImage({
    required String sketchBase64,
    required String prompt,
    String? negativePrompt,
  }) async {
    try { 
      final response = await http.post(
        Uri.parse('$_baseUrl/generate'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'sketch_base64': sketchBase64,
          'prompt': prompt,
          'negative_prompt': negativePrompt ?? 'ugly, bad anatomy, bad proportions, worst quality, low quality',
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['generated_image_base64'];
      } else {
        throw Exception('Failed to generate image: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('API Error: $e');
    }
  }

  Future<bool> checkHealth() async {
     try {
       final response = await http.get(Uri.parse('$_baseUrl/health'));
       return response.statusCode == 200;
     } catch (e) {
       return false;
     }
  }
}
