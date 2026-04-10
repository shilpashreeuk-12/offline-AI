import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/progress.dart';

class ProgressDashboardScreen extends StatefulWidget {
  const ProgressDashboardScreen({Key? key}) : super(key: key);

  @override
  _ProgressDashboardScreenState createState() => _ProgressDashboardScreenState();
}

class _ProgressDashboardScreenState extends State<ProgressDashboardScreen> {
  List<Progress> progressList = [];
  Map<String, String> lessonTitles = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final db = DatabaseHelper.instance;
    final lessons = await db.getLessons();
    for (var l in lessons) {
      lessonTitles[l.id] = l.title;
    }
    
    final progress = await db.getAllProgress();
    setState(() {
      progressList = progress;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    int totalCompleted = progressList.where((p) => p.isCompleted == 1).length;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Progress'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  color: Colors.teal[100],
                  width: double.infinity,
                  child: Column(
                    children: [
                      const Text("Lessons Completed", style: TextStyle(fontSize: 18, color: Colors.black87)),
                      Text("$totalCompleted", style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.teal)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text("Detailed Report", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Expanded(
                  child: ListView.builder(
                    itemCount: progressList.length,
                    itemBuilder: (context, index) {
                      final p = progressList[index];
                      final title = lessonTitles[p.lessonId] ?? "Unknown Lesson";
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ListTile(
                          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("Score: ${p.quizScore}"),
                          trailing: Tooltip(
                            message: p.isSynced == 1 ? "Synced to Cloud" : "Not Synced (Offline)",
                            child: Icon(
                              p.isSynced == 1 ? Icons.cloud_done : Icons.cloud_off,
                              color: p.isSynced == 1 ? Colors.green : Colors.red,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
