import 'dart:io';
import 'package:flutter/material.dart';
import '../services/material_service.dart';
import 'package:open_filex/open_filex.dart';
import 'ai_quiz_screen.dart';

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({Key? key}) : super(key: key);

  @override
  _MaterialsScreenState createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  final MaterialService _service = MaterialService();
  List<MaterialItem> _materials = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final items = await _service.fetchRemoteMaterials();
    setState(() {
      _materials = items;
      _isLoading = false;
    });
  }

  Future<void> _handleAction(MaterialItem item) async {
    if (item.isDownloaded) {
       final file = await _service.getLocalFile(item.url);
       if (file != null) {
         await OpenFilex.open(file.path);
       }
    } else {
       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Downloading '${item.title}'...")));
       final path = await _service.downloadMaterial(item);
       if (path != null) {
         setState(() => item.isDownloaded = true);
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Download complete!")));
       }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Study Materials"),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load)
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: _materials.length,
            itemBuilder: (context, i) {
              final m = _materials[i];
              String ext = m.url.split('.').last.toLowerCase();
              IconData icon = Icons.description;
              if (['jpg', 'png', 'jpeg'].contains(ext)) icon = Icons.image;
              if (ext == 'pdf') icon = Icons.picture_as_pdf;

              debugPrint("Material: ${m.title}, hasQuiz: ${m.hasQuiz}");

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.teal[50],
                        child: Icon(icon, color: Colors.teal),
                      ),
                      title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("${m.category} | ${ext.toUpperCase()}"),
                      trailing: Icon(
                        m.isDownloaded ? Icons.check_circle : Icons.download_for_offline,
                        color: m.isDownloaded ? Colors.green : Colors.grey,
                      ),
                      onTap: () => _handleAction(m),
                    ),
                    if (m.hasQuiz)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => AIQuizScreen(noteId: m.id, noteTitle: m.title)));
                          },
                          icon: const Icon(Icons.psychology, size: 18),
                          label: const Text("TAKE AI QUIZ"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber[100],
                            foregroundColor: Colors.amber[900],
                            minimumSize: const Size(double.infinity, 40),
                            elevation: 0
                          ),
                        ),
                      )
                  ],
                ),
              );
            },
          ),
    );
  }
}
