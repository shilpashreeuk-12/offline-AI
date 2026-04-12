import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../services/tts_service.dart';
import 'quiz_screen.dart';
import '../main.dart';

class LessonScreen extends StatefulWidget {
  final Lesson lesson;
  const LessonScreen({Key? key, required this.lesson}) : super(key: key);

  @override
  _LessonScreenState createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  @override
  void dispose() {
    TTSService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isDataSaver = dataSaverNotifier.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lesson.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isDataSaver) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Summary: ${widget.lesson.summary}', style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.teal)),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              widget.lesson.content,
              style: TextStyle(fontSize: isDataSaver ? 16 : 18, height: 1.5),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    TTSService.instance.speak(widget.lesson.content);
                  },
                  icon: const Icon(Icons.volume_up),
                  label: const Text("Listen"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    TTSService.instance.stop();
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => QuizScreen(lesson: widget.lesson)));
                  },
                  icon: const Icon(Icons.quiz),
                  label: const Text("Start Quiz"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
