import 'dart:io';
import 'package:flutter/material.dart';
import '../services/material_service.dart';
import 'package:open_filex/open_filex.dart';
import 'ai_quiz_screen.dart';
import 'flashcard_screen.dart';
import 'chat_screen.dart';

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
       ScaffoldMessenger.of(context).showSnackBar(SnackBar(
         content: Text("Downloading '${item.title}'..."),
         behavior: SnackBarBehavior.floating,
       ));
        final path = await _service.downloadMaterial(item);
        if (path != null) {
          setState(() => item.isDownloaded = true);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Download complete! Ready to study."),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.green,
          ));
        }
    }
  }

  Future<void> _launchChat(MaterialItem m) async {
    // We could fetch text from server or use a preview
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(material: m)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Study Hub", style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load)
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          color: Colors.grey[50],
        ),
        child: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : _materials.isEmpty 
            ? const Center(child: Text("No study materials available yet."))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _materials.length,
                itemBuilder: (context, i) {
                  final m = _materials[i];
                  String ext = m.url.split('.').last.toLowerCase();
                  IconData icon = Icons.description;
                  Color iconColor = Colors.teal;
                  if (ext == 'pdf') {
                    icon = Icons.picture_as_pdf;
                    iconColor = Colors.redAccent;
                  } else if (['jpg', 'png', 'jpeg'].contains(ext)) {
                    icon = Icons.image;
                    iconColor = Colors.blueAccent;
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))
                      ],
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: iconColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(icon, color: iconColor, size: 30),
                          ),
                          title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text("${m.category} • ${ext.toUpperCase()}", style: TextStyle(color: Colors.grey[600])),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _handleAction(m),
                                  icon: Icon(m.isDownloaded ? Icons.menu_book : Icons.download),
                                  label: Text(m.isDownloaded ? "READ" : "DOWNLOAD"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: m.isDownloaded ? Colors.teal[600] : Colors.blueGrey[700],
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                              if (m.hasQuiz) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.push(context, MaterialPageRoute(builder: (_) => AIQuizScreen(noteId: m.id, noteTitle: m.title)));
                                    },
                                    icon: const Icon(Icons.psychology, size: 20),
                                    label: const Text("AI QUIZ"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.amber[700],
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                              ],
                              if (m.hasFlashcards) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.push(context, MaterialPageRoute(builder: (_) => FlashcardScreen(noteId: m.id, noteTitle: m.title)));
                                    },
                                    icon: const Icon(Icons.style, size: 20),
                                    label: const Text("FLASH"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.purple[700],
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (m.isDownloaded)
                          Padding(
                            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () => _launchChat(m),
                                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                                label: const Text("ASK A DOUBT (AI CHAT)"),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.teal[800],
                                  side: BorderSide(color: Colors.teal[800]!),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
