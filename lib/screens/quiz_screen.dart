import 'package:flutter/material.dart';
import '../models/lesson.dart';
import '../models/quiz.dart';
import '../services/quiz_generator.dart';
import '../services/ai_generator_service.dart';
import 'package:uuid/uuid.dart';
import 'result_screen.dart';
import '../models/progress.dart';
import '../database/database_helper.dart';

class QuizScreen extends StatefulWidget {
  final Lesson lesson;
  const QuizScreen({Key? key, required this.lesson}) : super(key: key);

  @override
  _QuizScreenState createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<QuizQuestion> questions = [];
  int currentQuestionIndex = 0;
  int score = 0;
  bool isLoaded = false;
  String loadingMessage = "Contacting Local AI Teacher...";

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    // 1. Try to ask Gemma (Tier 1/2)
    try {
      final aiQuizData = await AIGeneratorService.generateQuiz(widget.lesson);
      
      if (aiQuizData != null) {
        List<QuizQuestion> aiQuestions = [];
        
        // Parse MCQs
        if (aiQuizData['mcqs'] != null) {
          for (var q in aiQuizData['mcqs']) {
            List<String> rawOptions = [];
            if (q['options'] is List) {
              rawOptions = List<String>.from(q['options']);
            }
            if (rawOptions.isEmpty) {
               // Fallback if AI hallucinates and forgets options
               rawOptions = [q['answer']?.toString() ?? "True", "False", "None of the above"];
            }
            aiQuestions.add(QuizQuestion(
              question: q['question'] ?? "",
              options: rawOptions,
              correctAnswer: q['answer']?.toString() ?? "",
              explanation: "AI Teacher says: \${q['explanation']}",
            ));
          }
        }
        
        // Parse True/False
        if (aiQuizData['true_false'] != null) {
          for (var q in aiQuizData['true_false']) {
            aiQuestions.add(QuizQuestion(
              question: q['question'] ?? "",
              options: ["True", "False"],
              correctAnswer: (q['answer'] ?? "").toString().replaceFirst(RegExp(r'^t'), 'T').replaceFirst(RegExp(r'^f'), 'F'),
              explanation: "AI Teacher says: \${q['explanation']}",
            ));
          }
        }
        
        if (!mounted) return;
        setState(() {
          questions = aiQuestions;
          isLoaded = true;
        });
        return;
      }
    } catch (e) {
      debugPrint("AI Generation failed, falling back to algorithm.");
    }
    
    // 2. Fallback to basic algorithmic generator if Gemma is offline/unavailable
    if (!mounted) return;
    setState(() {
      loadingMessage = "Local AI unavailable. Using standard algorithm...";
    });
    
    await Future.delayed(const Duration(milliseconds: 500));
    
    if (!mounted) return;
    setState(() {
      questions = QuizGenerator.generate(widget.lesson);
      isLoaded = true;
    });
  }

  void _answerQuestion(String selectedOption) async {
    // Basic fuzzy match with trim for flexibility in AI generation
    if (selectedOption.toLowerCase().trim() == questions[currentQuestionIndex].correctAnswer.toLowerCase().trim()) {
      score++;
    }

    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;
      });
    } else {
      final progress = Progress(
        uniqueEventId: const Uuid().v4(),
        lessonId: widget.lesson.id,
        isCompleted: 1,
        quizScore: score,
        isSynced: 0,
      );
      await DatabaseHelper.instance.saveProgress(progress);
      
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => ResultScreen(
                  lesson: widget.lesson,
                  score: score,
                  questions: questions,
                )),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isLoaded) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.amber),
              const SizedBox(height: 20),
              Text(loadingMessage, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 10),
              const Text("Generating customized dynamic questions...", style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const Center(child: Text("Not enough keywords or AI failed to generate quiz.")),
      );
    }

    final question = questions[currentQuestionIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz: \${widget.lesson.title}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Question \${currentQuestionIndex + 1} of \${questions.length}",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Text(
              question.question,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 30),
            ...question.options.map((option) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontSize: 18),
                      backgroundColor: Colors.teal[50],
                      foregroundColor: Colors.teal[900]
                    ),
                    onPressed: () => _answerQuestion(option),
                    child: Text(option),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
