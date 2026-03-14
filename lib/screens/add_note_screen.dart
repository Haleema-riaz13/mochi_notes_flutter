import 'dart:convert'; // JSON converter use karne ke liye
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import '../models/note_model.dart';

class AddNoteScreen extends StatefulWidget {
  final Note? existingNote;
  const AddNoteScreen({super.key, this.existingNote});

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> with SingleTickerProviderStateMixin {
  late TextEditingController _tCon;
  late quill.QuillController _qCon;
  final ScrollController _editorScrollController = ScrollController();

  bool _isStarred = false;
  bool _isPinned = false;

  late AnimationController _flipController;
  late Animation<double> _flipAnimation;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _tCon = TextEditingController(text: widget.existingNote?.title ?? '');

    _flipController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _flipAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutCubic),
    );
    _flipController.forward();

    // --- CONVERTER LOGIC: Reading from Database ---
    if (widget.existingNote != null && widget.existingNote!.content.isNotEmpty) {
      try {
        // JSON string ko decode karke Quill document mein convert kar rahe hain
        var contentData = jsonDecode(widget.existingNote!.content);
        _qCon = quill.QuillController(
          document: quill.Document.fromJson(contentData),
          selection: const TextSelection.collapsed(offset: 0),
        );
      } catch (e) {
        // Agar JSON valid na ho toh as plain text insert karein
        _qCon = quill.QuillController.basic()..document.insert(0, widget.existingNote!.content);
      }
    } else {
      _qCon = quill.QuillController.basic();
    }

    _isStarred = widget.existingNote?.isFavorite ?? false;
    _isPinned = widget.existingNote?.isPinned ?? false;

    _editorScrollController.addListener(() {
      if (_editorScrollController.hasClients) {
        double offset = _editorScrollController.offset;
        int newPage = (offset / 500).floor() + 1;
        if (newPage != _currentPage) {
          setState(() => _currentPage = newPage);
        }
      }
    });
  }

  @override
  void dispose() {
    _flipController.dispose();
    _editorScrollController.dispose();
    _tCon.dispose();
    _qCon.dispose();
    super.dispose();
  }

  void _save() async {
    if (_tCon.text.isNotEmpty) {
      final box = Hive.box<Note>('mochi_box');

      // --- CONVERTER LOGIC: Writing to Database ---
      // Quill document (Delta) ko JSON string mein convert kar rahe hain
      String finalContent = jsonEncode(_qCon.document.toDelta().toJson());
      String finalTitle = _tCon.text;

      if (widget.existingNote != null) {
        widget.existingNote!.title = finalTitle;
        widget.existingNote!.content = finalContent;
        widget.existingNote!.isFavorite = _isStarred;
        widget.existingNote!.isPinned = _isPinned;
        await widget.existingNote!.save();
      } else {
        final newNote = Note(
          title: finalTitle,
          content: finalContent,
          date: DateTime.now().toString(),
          isFavorite: _isStarred,
          isPinned: _isPinned,
        );
        await box.add(newNote);
      }

      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_circle, size: 50, color: Colors.green),
            const SizedBox(height: 15),
            const Text("Mochi Saved! ✨", style: TextStyle(fontWeight: FontWeight.bold))
          ]),
        ),
      );

      await Future.delayed(const Duration(seconds: 2));
      if (mounted) { Navigator.pop(context); Navigator.pop(context, true); }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withOpacity(0.4),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(onPressed: () => setState(() => _isStarred = !_isStarred), icon: Icon(_isStarred ? Icons.star : Icons.star_border, color: _isStarred ? Colors.orangeAccent : Colors.white)),
          IconButton(onPressed: () => setState(() => _isPinned = !_isPinned), icon: Icon(_isPinned ? Icons.push_pin : Icons.push_pin_outlined, color: Colors.white)),
          IconButton(onPressed: _save, icon: const Icon(Icons.save, color: Colors.white)),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: Image.asset('assets/anime.jpg', fit: BoxFit.cover)),
          Positioned.fill(child: Container(color: Colors.black.withOpacity(0.5))),
          SafeArea(
            child: AnimatedBuilder(
              animation: _flipAnimation,
              builder: (context, child) => Transform(
                transform: Matrix4.identity()..setEntry(3, 2, 0.001)..rotateY(_flipAnimation.value * 1.5),
                alignment: Alignment.centerLeft,
                child: child,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    // Toolbar
                    quill.QuillSimpleToolbar(
                      controller: _qCon,
                      config: const quill.QuillSimpleToolbarConfig(
                        multiRowsDisplay: false,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Paper
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF9E3),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Column(
                          children: [
                            TextField(
                              controller: _tCon,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                              decoration: const InputDecoration(hintText: "Title...", border: InputBorder.none),
                            ),
                            const Divider(),
                            Expanded(
                              child: quill.QuillEditor.basic(
                                controller: _qCon,
                                scrollController: _editorScrollController,
                                config: const quill.QuillEditorConfig(
                                  placeholder: 'Start writing...',
                                  expands: true,
                                ),
                              ),
                            ),
                            Text("Page $_currentPage", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}