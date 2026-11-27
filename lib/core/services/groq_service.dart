import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class GroqService {
  // Securely read API key from terminal environment (--dart-define) at compile time
  static const String _apiKey = String.fromEnvironment(
    'GROQ_API_KEY',
    defaultValue: 'YOUR_GROQ_API_KEY',
  );

  static const String _endpoint = 'https://api.groq.com/openai/v1/chat/completions';

  static Future<String> sendMessage(String prompt) async {
    if (_apiKey == 'YOUR_GROQ_API_KEY') {
      return 'Mock AI response: Run app with flutter run --dart-define=GROQ_API_KEY=your_key';
    }

    // List of models to try in order (Primary, then Fallback)
    List<String> modelsToTry = ['openai/gpt-oss-120b', 'openai/gpt-oss-20b'];

    for (String modelName in modelsToTry) {
      try {
        final response = await http.post(
          Uri.parse(_endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_apiKey',
          },
          body: jsonEncode({
            'model': modelName,
            'messages': [
              {'role': 'system', 'content': 'You are SmartCampus AI study assistant helping university students.'},
              {'role': 'user', 'content': prompt}
            ],
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          return data['choices'][0]['message']['content'] ?? 'No response';
        } else {
          debugPrint('Model $modelName returned status ${response.statusCode}, trying fallback...');
        }
      } catch (e) {
        debugPrint('Exception with model $modelName: $e');
      }
    }

    return 'Groq API Error: All AI models failed.';
  }
}
