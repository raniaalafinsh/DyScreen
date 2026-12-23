// Sends a handwriting image to Django and translates failures into readable messages.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AnalysisFailure implements Exception {
  const AnalysisFailure(this.message);
  final String message;
}

Future<Map<String, dynamic>> analyzeHandwriting(Uint8List photo) async {
  const configuredUrl = String.fromEnvironment('DYSCREEN_API_URL');
  final baseUrl = configuredUrl.isNotEmpty
      ? configuredUrl
      : kIsWeb
      ? Uri.base.origin
      : 'http://127.0.0.1:8000';
  final client = http.Client();
  try {
    final request =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/api/analyze/'))
          ..files.add(
            http.MultipartFile.fromBytes('photo', photo, filename: 'sample'),
          );
    final response = await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(minutes: 2));
    if (response.statusCode == 422 &&
        (jsonDecode(response.body) as Map<String, dynamic>)['error'] ==
            'insufficient_handwriting') {
      throw const AnalysisFailure(
        'Not enough handwriting detected. Upload a clear photo of a handwritten paragraph.',
      );
    }
    if (response.statusCode == 502) {
      throw const AnalysisFailure(
        'The Django server is unavailable. Start the backend and try again.',
      );
    }
    if (response.statusCode == 400 || response.statusCode == 413) {
      throw const AnalysisFailure(
        'Choose a readable JPG or PNG under 10 MB and 20 million pixels.',
      );
    }
    if (response.statusCode != 200) {
      throw const AnalysisFailure(
        'Analysis failed on the server. Check the Django terminal for details.',
      );
    }
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    final score = result['model_score'];
    if (score is! num ||
        !score.isFinite ||
        score < 0 ||
        score > 1 ||
        result['metrics'] is! Map ||
        result['annotated_image'] is! String ||
        result['heatmap_image'] is! String) {
      throw const FormatException('Incomplete analysis response');
    }
    return result;
  } on TimeoutException {
    throw const AnalysisFailure(
      'Analysis timed out. Wait a moment and try again.',
    );
  } on http.ClientException {
    throw const AnalysisFailure(
      'Cannot connect to Django. Check the backend address and keep the server running.',
    );
  } on FormatException {
    throw const AnalysisFailure(
      'The server returned an unreadable result. Check the Django terminal.',
    );
  } finally {
    client.close();
  }
}
