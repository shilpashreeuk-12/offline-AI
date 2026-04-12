import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class FlashcardScreen extends StatefulWidget {
  final int noteId;
  final String noteTitle;
  const FlashcardScreen({Key? key, required this.noteId, required this.noteTitle}) : super(key: key);

  @override
  _FlashcardScreenState createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  List<dynamic> _cards = [];
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final offline = await DatabaseHelper.instance.getLocalFlashcards(widget.noteId);
    setState(() {
      _cards = offline;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal[50],
      appBar: AppBar(
        title: Text("Flashcards: ${widget.noteTitle}"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
              ? const Center(child: Text("Download this material to access AI Flashcards!"))
              : Padding(
                  padding: const EdgeInsets.all(30.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _isFlipped = !_isFlipped),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 600),
                          transitionBuilder: (Widget child, Animation<double> animation) {
                            final rotate = Tween(begin: 3.1415, end: 0.0).animate(animation);
                            return AnimatedBuilder(
                              animation: rotate,
                              child: child,
                              builder: (context, child) {
                                final isBack = (child?.key == const ValueKey(true));
                                final tilt = (animation.value - 0.5).abs() * 2.0;
                                return Transform(
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.001)
                                    ..rotateY(rotate.value),
                                  alignment: Alignment.center,
                                  child: child,
                                );
                              },
                            );
                          },
                          child: _isFlipped
                              ? _buildCard(true, "ANSWER", _cards[_currentIndex]['back'], Colors.white, Colors.teal[900]!)
                              : _buildCard(false, "CONCEPT", _cards[_currentIndex]['front'], Colors.teal[700]!, Colors.white),
                        ),
                      ),
                      const SizedBox(height: 50),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios, size: 30),
                            onPressed: _currentIndex > 0
                                ? () => setState(() {
                                      _currentIndex--;
                                      _isFlipped = false;
                                    })
                                : null,
                          ),
                          Text(
                            "${_currentIndex + 1} / ${_cards.length}",
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_forward_ios, size: 30),
                            onPressed: _currentIndex < _cards.length - 1
                                ? () => setState(() {
                                      _currentIndex++;
                                      _isFlipped = false;
                                    })
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text("Tap card to flip", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
    );
  }

  Widget _buildCard(bool isBack, String label, String text, Color bg, Color textColor) {
    return Container(
      key: ValueKey(isBack),
      width: double.infinity,
      height: 350,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
        border: Border.all(color: Colors.teal[200]!, width: 2),
      ),
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor.withOpacity(0.5))),
          const SizedBox(height: 20),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
          ),
        ],
      ),
    );
  }
}
