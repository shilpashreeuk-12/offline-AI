import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../database/database_helper.dart';

class MaterialItem {
  final int id;
  final String title;
  final String url;
  final String category;
  final String date;
  final bool hasQuiz;
  bool isDownloaded;

  MaterialItem({
    required this.id, 
    required this.title, 
    required this.url, 
    required this.category, 
    required this.date,
    required this.hasQuiz,
    this.isDownloaded = false,
  });
}

class MaterialService {
  static const String baseUrl = "http://10.0.2.2:5001";

  Future<List<MaterialItem>> fetchRemoteMaterials() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    
    try {
      final res = await http.get(
        Uri.parse("$baseUrl/get-content"),
        headers: {'Authorization': 'Bearer $token'}
      );
      
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        List<MaterialItem> items = [];
        
        for (var item in data) {
          final m = MaterialItem(
            id: item['id'],
            title: item['title'],
            url: item['url'],
            category: item['category'],
            date: item['date'],
            hasQuiz: item['has_quiz'] ?? false
          );
          m.isDownloaded = await checkIfDownloaded(m.url);
          items.add(m);
        }
        return items;
      }
    } catch (e) {
      print("Material fetch error: $e");
    }
    return [];
  }

  Future<List<dynamic>> fetchQuiz(int noteId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    
    try {
      final res = await http.get(
        Uri.parse("$baseUrl/get-quizzes/$noteId"),
        headers: {'Authorization': 'Bearer $token'}
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {
      print("Quiz fetch error: $e");
    }
    return [];
  }

  Future<bool> checkIfDownloaded(String remoteUrl) async {
    final filename = remoteUrl.split('/').last;
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$filename');
    return await file.exists();
  }

  Future<String?> downloadMaterial(MaterialItem item) async {
    final remoteUrl = item.url;
    try {
      final res = await http.get(Uri.parse("$baseUrl$remoteUrl"));
      if (res.statusCode == 200) {
        final filename = remoteUrl.split('/').last;
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/$filename');
        await file.writeAsBytes(res.bodyBytes);

        // Also Download Quiz if available
        if (item.hasQuiz) {
           final quiz = await fetchQuiz(item.id);
           for (var q in quiz) {
             await DatabaseHelper.instance.saveQuizQuestion(item.id, q);
           }
        }

        return file.path;
      }
    } catch (e) {
      print("Download error: $e");
    }
    return null;
  }

  Future<File?> getLocalFile(String remoteUrl) async {
    final filename = remoteUrl.split('/').last;
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$filename');
    if (await file.exists()) return file;
    return null;
  }
}
