import 'package:flutter/material.dart';
import '../services/material_service.dart';
import '../services/sync_service.dart';
import 'package:uuid/uuid.dart';
import '../models/progress.dart';
import '../database/database_helper.dart';

class AIQuizScreen extends StatefulWidget {
  final int noteId;
  final String noteTitle;
  const AIQuizScreen({Key? key, required this.noteId, required this.noteTitle}) : super(key: key);

  @override
  _AIQuizScreenState createState() => _AIQuizScreenState();
}

class _AIQuizScreenState extends State<AIQuizScreen> {
  List<dynamic> questions = [];
  int currentIndex = 0;
  int score = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  Future<void> _loadQuiz() async {
    // 1. Try Local First (Faster/Offline)
    var quizData = await DatabaseHelper.instance.getLocalQuiz(widget.noteId);
    
    // 2. If empty, try Remote (Initial view)
    if (quizData.isEmpty) {
       quizData = await MaterialService().fetchQuiz(widget.noteId);
    }

    setState(() {
      questions = quizData;
      isLoading = false;
    });
  }

  void _submitAnswer(String selected) {
    if (selected == questions[currentIndex]['answer']) {
      score++;
    }

    if (currentIndex < questions.length - 1) {
      setState(() => currentIndex++);
    } else {
      _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    // Save progress locally
    final progress = Progress(
      uniqueEventId: const Uuid().v4(),
      lessonId: "ai_note_${widget.noteId}",
      isCompleted: 1,
      quizScore: score,
      isSynced: 0,
    );
    await DatabaseHelper.instance.saveProgress(progress);

    // Background Sync
    SyncService.instance.syncNow();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Quiz Complete!"),
        content: Text("You scored $score out of ${questions.length}"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Back to materials
            },
            child: const Text("OK")
          )
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (questions.isEmpty) return const Scaffold(body: Center(child: Text("No quiz generated for this material yet.")));

    final q = questions[currentIndex];
    return Scaffold(
      appBar: AppBar(title: Text("Quiz: ${widget.noteTitle}")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Question ${currentIndex + 1} of ${questions.length}", style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 10),
            Text(q['question'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            ...(q['options'] as List).map((opt) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 55),
                  backgroundColor: Colors.teal[50],
                  foregroundColor: Colors.teal[900],
                  elevation: 0,
                  side: BorderSide(color: Colors.teal[100]!)
                ),
                onPressed: () => _submitAnswer(opt),
                child: Text(opt.toString()),
              ),
            )).toList()
          ],
        ),
      ),
    );
  }
}
