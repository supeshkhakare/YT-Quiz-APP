import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../model/quiz_model.dart';

class ApiService {
  // Override at build/run time with:
  // flutter run --dart-define=TUBEIQ_API_URL=https://your-api-domain.com
  static const String _envBaseUrl = String.fromEnvironment('TUBEIQ_API_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    return kIsWeb ? 'http://localhost:8000' : 'http://10.0.2.2:8000';
  }

  static Future<ProcessVideoResult> processVideo(String youtubeUrl) async {
    final uri = Uri.parse('$baseUrl/api/process-video');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'video_url': youtubeUrl.trim()}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return ProcessVideoResult.fromJson(data);
    }

    throw Exception(_extractError(response.body, response.statusCode));
  }

  static Future<DoubtAnswer> askDoubt({
    required String videoId,
    required String question,
  }) async {
    final uri = Uri.parse('$baseUrl/api/doubt');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'video_id': videoId,
        'question': question.trim(),
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return DoubtAnswer.fromJson(data);
    }

    throw Exception(_extractError(response.body, response.statusCode));
  }

  static String pdfUrl(String videoId) => '$baseUrl/api/video/$videoId/pdf';

  static Future<Uint8List> downloadSummaryPdf(String videoId) async {
    final uri = Uri.parse(pdfUrl(videoId));
    final response = await http.get(uri);

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }

    throw Exception(_extractError(response.body, response.statusCode));
  }

  static String _extractError(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded['detail'] != null) {
        return decoded['detail'].toString();
      }
    } catch (_) {}
    return 'Request failed ($statusCode)';
  }
}
