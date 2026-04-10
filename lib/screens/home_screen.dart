import 'package:flutter/material.dart';
import '../main.dart'; 
import '../database/database_helper.dart';
import '../models/lesson.dart';
import 'lesson_screen.dart';
import 'login_screen.dart';
import 'progress_dashboard.dart';
import 'materials_screen.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Lesson> lessons = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLessons();
  }

  Future<void> _loadLessons() async {
    final loaded = await DatabaseHelper.instance.getLessons();
    setState(() {
      lessons = loaded;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vidyodaya Lessons'),
        actions: [
          IconButton(
            icon: const Icon(Icons.library_books),
            tooltip: '10th Grade Study Hub',
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MaterialsScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'My Progress',
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ProgressDashboardScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Force Cloud Sync',
            onPressed: () async {
               ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Starting Sync...')));
               await SyncService.instance.syncNow();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().logout();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadLessons,
              child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: lessons.length,
              itemBuilder: (context, index) {
                final lesson = lessons[index];
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    leading: CircleAvatar(
                      backgroundColor: Colors.teal.withOpacity(0.2),
                      child: const Icon(Icons.menu_book, color: Colors.teal),
                    ),
                    title: Text(lesson.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        lesson.content.substring(0, lesson.content.length > 50 ? 50 : lesson.content.length) + '...',
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
                      );
                    },
                  ),
                );
              },
            ),
          ),
    );
  }
}
