import 'dart:convert'; // JSON decode karne ke liye zaroori hai
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill; // Import zaroori hai content readable banane ke liye

import '../models/note_model.dart';
import 'add_note_screen.dart';

class NoteViewScreen extends StatelessWidget {
  final Note note;
  const NoteViewScreen({super.key, required this.note});

  // --- HELPER FUNCTION: JSON ko Plain Text mein badalne ke liye ---
  String _getPlainText(String jsonSource) {
    if (jsonSource.isEmpty) return "";
    try {
      // Delta JSON ko decode karke readable text nikalte hain
      var json = jsonDecode(jsonSource);
      return quill.Document.fromJson(json).toPlainText().trim();
    } catch (e) {
      // Agar JSON nahi hai (purana simple note), toh as it is dikhaye
      return jsonSource;
    }
  }

  @override
  Widget build(BuildContext context) {
    Color currentTheme = Theme.of(context).primaryColor;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: currentTheme.withOpacity(0.2),
        elevation: 0,
        centerTitle: true,
        flexibleSpace: ClipRect(
            child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(color: Colors.transparent)
            )
        ),
        title: const Text(
            "Mochi View 🌸",
            style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.w500)
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'edit') {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => AddNoteScreen(existingNote: note)));
              }
              else if (value == 'delete') {
                await note.delete();
                Navigator.pop(context);
              }
            },
            itemBuilder: (c) => [
              PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit, color: currentTheme), title: const Text("Edit Note"))),
              const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline, color: Colors.redAccent), title: Text("Delete Note"))),
            ],
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Stack(
        children: [
          Container(
              decoration: const BoxDecoration(
                  image: DecorationImage(image: AssetImage('assets/anime.jpg'), fit: BoxFit.cover)
              )
          ),
          Container(color: Colors.black.withOpacity(0.4)),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: currentTheme.withOpacity(0.5), width: 1.5)
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                      child: Text(
                                          note.title,
                                          style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold)
                                      )
                                  ),
                                  if (note.isPinned) Icon(Icons.push_pin, color: currentTheme, size: 24),
                                ]
                            ),
                            Divider(color: currentTheme.withOpacity(0.5), height: 30, thickness: 2),

                            // --- FIXED: Yahan ab converted readable text dikhay ga ---
                            Text(
                                _getPlainText(note.content),
                                style: const TextStyle(fontSize: 19, color: Colors.white, height: 1.6, fontWeight: FontWeight.w400)
                            ),

                            const SizedBox(height: 50),
                            Center(child: Image.asset('assets/thank_you.gif', height: 130)),
                          ]
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}