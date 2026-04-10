import 'package:flutter/material.dart';
import '../services/auth_service.dart';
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

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  List<dynamic> studentStats = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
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
        setState(() {
          studentStats = jsonDecode(res.body);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _pickAndUpload() async {
    try {
      const XTypeGroup typeGroup = XTypeGroup(
        label: 'Documents & Images',
        extensions: <String>['pdf', 'jpg', 'png', 'jpeg', 'txt'],
      );
      
      final XFile? file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);

      if (file != null) {
        debugPrint("File selected: ${file.name}, Path: ${file.path}");
        
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('jwt_token');
        
        final req = http.MultipartRequest('POST', Uri.parse("http://10.0.2.2:5001/upload-notes"));
        req.headers['Authorization'] = 'Bearer $token';
        req.fields['title'] = file.name;
        req.fields['category'] = '10th Grade Material';
        
        // Multi-format support (PDF/Images)
        final bytes = await file.readAsBytes();
        req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: file.name));

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Uploading ${file.name}...")));
        
        final streamedResponse = await req.send();
        final response = await http.Response.fromStream(streamedResponse);
        
        if (response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Upload Successful!")));
          _loadDashboard();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Upload failed: ${response.statusCode}")));
        }
      }
    } catch (e) {
      debugPrint("Upload Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Teacher Hub"),
        actions: [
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
        : Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Student Analytics", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Expanded(
                  child: studentStats.isEmpty 
                    ? const Center(child: Text("No students synced yet."))
                    : ListView.builder(
                        itemCount: studentStats.length,
                        itemBuilder: (context, i) {
                          final s = studentStats[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              title: Text(s['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text("Avg Score: ${(s['avg'] as num).toDouble().toStringAsFixed(1)}"),
                              trailing: Chip(label: Text(s['risk'])),
                            ),
                          );
                        },
                      ),
                ),
                ElevatedButton.icon(
                  onPressed: _pickAndUpload,
                  icon: const Icon(Icons.upload_file),
                  label: const Text("UPLOAD PDF / IMAGE"),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 55),
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                  ),
                )
              ],
            ),
          ),
    );
  }
}
