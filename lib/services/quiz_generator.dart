import 'dart:math';
import '../models/lesson.dart';
import '../models/quiz.dart';

class QuizGenerator {
  static List<QuizQuestion> generate(Lesson lesson) {
    List<QuizQuestion> questions = [];
    final random = Random();
    
    // Split keywords into a list and shuffle them!
    List<String> keywords = lesson.keywords.split(',').map((e) => e.trim()).toList();
    keywords.shuffle(random);
    
    // Split content into sentences and shuffle them!
    List<String> sentences = lesson.content.split(RegExp(r'(?<=[.])\s+'));
    sentences.shuffle(random);
    
    for (String sentence in sentences) {
      if (questions.length >= 3) break; // generate exactly 3 dynamic questions
      if (sentence.length < 15) continue; 
      
      // find a keyword
      String? foundKeyword;
      for (String keyword in keywords) {
        if (sentence.toLowerCase().contains(keyword.toLowerCase()) && keyword.length > 2) {
          foundKeyword = keyword;
          break;
        }
      }
      
      if (foundKeyword != null) {
        String correctAnswer = foundKeyword;
        List<String> options = [correctAnswer];
        
        List<String> remainingKeywords = List.from(keywords)..remove(correctAnswer);
        remainingKeywords.shuffle(random);
        
        // Pick random decoys
        for (int i = 0; i < min(3, remainingKeywords.length); i++) {
          options.add(remainingKeywords[i]);
        }
        
        // Provide unique generic decoys if not enough keywords
        List<String> genericDecoys = ["All of the above", "None of the above", "Insufficient data"];
        int genericIndex = 0;
        
        while (options.length < 4 && genericIndex < genericDecoys.length) {
          if (!options.contains(genericDecoys[genericIndex])) {
            options.add(genericDecoys[genericIndex]);
          }
          genericIndex++;
        }
        
        options.shuffle(random);
        
        // Randomly choose between Fill-in-the-blank or "What is the focus?" style
        bool isFillInBlank = random.nextBool();
        String questionText;
        
        if (isFillInBlank) {
           questionText = sentence.replaceAll(RegExp(correctAnswer, caseSensitive: false), "________");
        } else {
           questionText = "Based on the text: '\${sentence.replaceAll(RegExp(correctAnswer, caseSensitive: false), '...')}', what critical concept is missing?";
        }
        
        questions.add(QuizQuestion(
          question: questionText,
          options: options,
          correctAnswer: correctAnswer,
          explanation: "Teacher explains: The missing concept is '$correctAnswer', which completes the thought accurately in the context of ${lesson.title}.",
        ));
      }
    }
    
    return questions;
  }
}
