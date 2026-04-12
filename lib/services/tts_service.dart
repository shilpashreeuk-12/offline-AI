import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  static final TTSService instance = TTSService._init();
  final FlutterTts _flutterTts = FlutterTts();

  TTSService._init() {
    _initTTS();
  }

  Future<void> _initTTS() async {
    await _flutterTts.setLanguage("en-IN");
    await _flutterTts.setSpeechRate(0.5); // Slightly faster for better energy
    await _flutterTts.setVolume(1.0);     // 1.0 is the absolute maximum
    await _flutterTts.setPitch(1.1);      // Slightly higher pitch for clarity
  }

  Future<void> speak(String text) async {
    await _initTTS(); // Re-sync settings before speaking
    if (text.isNotEmpty) {
      await _flutterTts.speak(text);
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
  }
}
