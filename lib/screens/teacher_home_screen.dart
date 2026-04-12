import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/material_service.dart';
import 'login_screen.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:file_selector/file_selector.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({Key? key}) : super(key: key);

  @override
  _TeacherHomeScreenState createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> with SingleTickerProviderStateMixin {
  List<dynamic> studentStats = [];
  List<MaterialItem> myMaterials = [];
  bool isLoading = true;
  late TabController _tabController;
  final MaterialService _materialService = MaterialService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => isLoading = true);
    await _loadDashboard();
    final items = await _materialService.fetchRemoteMaterials();
    setState(() {
      myMaterials = items;
      isLoading = false;
    });
  }

  Color _getRiskColor(String risk) {
    if (risk == "Advanced") return Colors.green;
    if (risk == "At Risk") return Colors.red;
    return Colors.orange;
  }

  Future<void> _loadDashboard() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    
    try {
      final res = await http.get(
        Uri.parse("http://10.0.2.2:5001/teacher-dashboard"),
        headers: {'Authorization': 'Bearer $token'}
      );
      if (res.statusCode == 200) {
        studentStats = jsonDecode(res.body);
      }
    } catch (e) {
      print("Dashboard load error: $e");
    }
  }

  Future<void> _pickAndUpload() async {
    try {
      const XTypeGroup typeGroup = XTypeGroup(
        label: 'Documents',
        extensions: <String>['pdf', 'txt', 'md'],
      );
      
      final XFile? file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);

      if (file != null) {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('jwt_token');
        
        final req = http.MultipartRequest('POST', Uri.parse("http://10.0.2.2:5001/upload-notes"));
        req.headers['Authorization'] = 'Bearer $token';
        
        req.fields['title'] = file.name;
        req.fields['category'] = 'Learning Material';
        
        final bytes = await file.readAsBytes();
        req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: file.name));

        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Processing with Gemma AI... Please wait.")));
        
        final streamedResponse = await req.send();
        final response = await http.Response.fromStream(streamedResponse);
        
        if (response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Success! AI Quiz generated."),
            backgroundColor: Colors.green,
          ));
          _loadAll();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Upload failed.")));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Teacher Hub", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.analytics), text: "ANALYTICS"),
            Tab(icon: Icon(Icons.library_books), text: "MATERIALS"),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAll),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().logout();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          )
        ],
      ),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator())
        : TabBarView(
            controller: _tabController,
            children: [
              _buildAnalyticsTab(),
              _buildMaterialsTab(),
            ],
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _pickAndUpload,
        backgroundColor: Colors.teal[700],
        icon: const Icon(Icons.upload_file, color: Colors.white),
        label: const Text("NEW CONTENT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildStatCard("STUDENTS", studentStats.length.toString(), Colors.blue),
              const SizedBox(width: 10),
              _buildStatCard("AT RISK", studentStats.where((s) => s['risk'] == "At Risk").length.toString(), Colors.red),
            ],
          ),
          const SizedBox(height: 25),
          const Text("Detailed Progress", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Expanded(
            child: studentStats.isEmpty 
              ? const Center(child: Text("No student data synced yet."))
              : ListView.builder(
                  itemCount: studentStats.length,
                  itemBuilder: (context, i) {
                    final s = studentStats[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: _getRiskColor(s['risk']).withOpacity(0.1),
                          child: Icon(Icons.person, color: _getRiskColor(s['risk']), size: 20),
                        ),
                        title: Text(s['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text("Avg: ${(s['avg'] as num).toDouble().toStringAsFixed(1)} | ${s['risk']}"),
                        children: [
                          if ((s['attempts'] as List).isEmpty)
                            const ListTile(title: Text("No quizzes taken yet.", style: TextStyle(fontSize: 14))),
                          ...(s['attempts'] as List).map((a) => ListTile(
                            dense: true,
                            title: Text(a['lesson']),
                            subtitle: Text(a['date']),
                            trailing: Text("Score: ${a['score']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                          )).toList(),
                        ],
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaterialsTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: myMaterials.isEmpty
          ? const Center(child: Text("No materials uploaded yet."))
          : ListView.builder(
              itemCount: myMaterials.length,
              itemBuilder: (context, i) {
                final m = myMaterials[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Colors.teal, child: Icon(Icons.description, color: Colors.white)),
                    title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("${m.category} | ${m.date.split('T')[0]}"),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.grey),
                      onPressed: () async {
                        final ok = await _materialService.deleteMaterial(m.id);
                        if (ok) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Material Purged.")));
                          _loadAll();
                        }
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color, letterSpacing: 1)),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
