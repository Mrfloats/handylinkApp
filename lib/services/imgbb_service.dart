import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ImgbbService {
  // Put your real ImgBB API key here
  static const String _apiKey = 'dbbbb45c19fd6948a78bf9d5f03835fa';

  /// Upload image to ImgBB and return image URL
  Future<String> uploadImage(File imageFile) async {
    try {
      if (_apiKey.isEmpty) {
        throw Exception('ImgBB API key is missing.');
      }

      final Uri url = Uri.parse(
        'https://api.imgbb.com/1/upload?key=$_apiKey',
      );

      final request = http.MultipartRequest('POST', url);

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
        ),
      );

      final response = await request.send();

      final responseData = await response.stream.bytesToString();

      final Map<String, dynamic> jsonResponse = json.decode(responseData);

      if (response.statusCode == 200 && jsonResponse['success'] == true) {
        return jsonResponse['data']['display_url'];
      } else {
        throw Exception(
          jsonResponse['error']?['message'] ?? 'Image upload failed',
        );
      }
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }
}