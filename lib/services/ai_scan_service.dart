import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AIScanService {
  final String _apiKey;

  AIScanService(this._apiKey);

  Future<Map<String, dynamic>> analyzeToy({String? amazonUrl, Uint8List? photoBytes}) async {

    if (amazonUrl == null && photoBytes == null) {
      throw Exception('おもちゃのURLまたは写真が必要です');
    }

    // 1. Prepare parts
    final List<Map<String, dynamic>> parts = [];
    
    String prompt = "";
    if (photoBytes != null) {
      prompt = """
        I am uploading a photo of a toy. Identify it and respond in JAPANESE.
        1. Identify this toy as accurately as possible.
        2. Find its typical name and category in Japanese.
        3. Based on the toy's characteristics, judge its developmental impact on children (0-10) for:
           creativity, logic, physical, language, social, focus.
        4. List 2-3 associated interests in Japanese.
        
        Return the result in JSON format:
        {
          "name": "おもちゃの名前",
          "category": "カテゴリー",
          "growthBoost": {"creativity": 8.0, "logic": 5.0, "physical": 2.0, "language": 4.0, "social": 3.0, "focus": 6.0},
          "associatedInterests": ["興味1", "興味2"]
        }
      """;
      parts.add({"text": prompt});
      parts.add({
        "inline_data": {
          "mime_type": "image/jpeg",
          "data": base64Encode(photoBytes)
        }
      });
    } else {
      prompt = """
        Analyze this Amazon Japan toy URL: $amazonUrl
        Identify the toy name and category. Judge its developmental impact (0-10) for:
        creativity, logic, physical, language, social, focus.
        List 2-3 associated interests.
        PLEASE RESPOND IN JAPANESE for text fields.
        
        Return in JSON format:
        {
          "name": "おもちゃの名前",
          "category": "カテゴリー",
          "growthBoost": {"creativity": 8.0, "logic": 5.0, "physical": 2.0, "language": 4.0, "social": 3.0, "focus": 6.0},
          "associatedInterests": ["興味1", "興味2"],
          "thumbnailUrl": "URL_TO_IMAGE"
        }
      """;
      parts.add({"text": prompt});
    }

    // 2. Try several models via REST
    final models = [
      'gemini-1.5-flash',
      'gemini-1.5-flash-latest',
      'gemini-1.5-pro',
      'gemini-2.0-flash-exp',
    ];

    Object? lastError;
    for (final model in models) {
      try {
        debugPrint("AIScanService: Attempting REST call to $model...");
        final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$_apiKey');
        
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            "contents": [{ "parts": parts }]
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final String text = data['candidates'][0]['content']['parts'][0]['text'];
          debugPrint("AIScanService: Success with $model!");
          return jsonDecode(_extractJson(text));
        } else {
          debugPrint("AIScanService: Model $model failed with status ${response.statusCode}");
          lastError = Exception("API error ${response.statusCode}: ${response.body}");
          continue;
        }
      } catch (e) {
        debugPrint("AIScanService: Exception during REST call to $model: $e");
        lastError = e;
      }
    }

    throw lastError ?? Exception('All REST API attempts failed');
  }

  String _extractJson(String text) {
    String cleaned = text.replaceAll('```json', '').replaceAll('```', '').trim();
    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start != -1 && end != -1) {
      return cleaned.substring(start, end + 1);
    }
    return cleaned;
  }
}
