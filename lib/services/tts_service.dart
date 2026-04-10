import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  late FlutterTts flutterTts;
  bool isPlaying = false;

  TtsService() {
    flutterTts = FlutterTts();
    _initTts();
  }

  void _initTts() async {
    await flutterTts.setLanguage("en-US");
    await flutterTts.setSpeechRate(0.45); // Slower, better for rural learning
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);
  }

  Future<void> speak(String text) async {
    await flutterTts.speak(text);
    isPlaying = true;
  }

  Future<void> stop() async {
    await flutterTts.stop();
    isPlaying = false;
  }
}
