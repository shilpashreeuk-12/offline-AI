import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/lesson.dart';
import '../models/quiz.dart';
import 'quiz_generator.dart';

enum DeviceTier { high, medium, low }

class AIGeneratorService {
  // Bridge to Mac Host inside Emulator
  static const String ollamaUrl = "http://10.0.2.2:11434/api/generate";

  // 3-TIER SYSTEM CORE LOGIC
  static Future<Map<String, dynamic>?> generateQuiz(Lesson lesson) async {
    DeviceTier tier = await _detectDeviceTier();

    if (tier == DeviceTier.high) {
      // Tier 1: Local Full LLM (Gemma 2B)
      return await _generateTier1(lesson);
    } else if (tier == DeviceTier.medium) {
      // Tier 2: Distilled/Fast Inference
      return await _generateTier2(lesson);
    } else {
      // Tier 3: Algorithmic Rule-Based
      return null; // Triggers UI fallback to QuizGenerator.generate()
    }
  }

  static Future<DeviceTier> _detectDeviceTier() async {
    try {
      // Check if local Ollama node is reachable and responsive (High Tier check)
      final resp = await http.get(Uri.parse("http://10.0.2.2:11434")).timeout(const Duration(seconds: 1));
      if (resp.statusCode == 200) return DeviceTier.high;
      return DeviceTier.medium;
    } catch (e) {
      return DeviceTier.low;
    }
  }

  static Future<Map<String, dynamic>?> _generateTier1(Lesson lesson) async {
    // Original Gemma 2B logic
    try {
      final prompt = """
      Generate a JSON quiz for: ${lesson.title}.
      Content: ${lesson.content}
      
      Format:
      {
        "mcqs": [{"question": "..", "options": [".."], "answer": ".."}]
      }
      """;

      final response = await http.post(
        Uri.parse(ollamaUrl),
        body: jsonEncode({
          "model": "gemma:2b",
          "prompt": prompt,
          "stream": false,
          "format": "json"
        }),
      ).timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        return jsonDecode(jsonDecode(response.body)['response']);
      }
    } catch (e) {
       return _generateTier2(lesson); // Fallback to Tier 2
    }
    return null;
  }

  static Future<Map<String, dynamic>?> _generateTier2(Lesson lesson) async {
     // Tier 2: Uses a cached template or a very small local ONNX model (simulated)
     // For this hackathon, Tier 2 provides a "Premium Algorithmic" result
     return null; // Revert to Tier 3 for now until ONNX engine is wired
  }
}
