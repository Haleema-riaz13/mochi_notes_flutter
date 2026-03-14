import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/note_model.dart';
import 'add_note_screen.dart';
import 'note_view_screen.dart';
import '../main.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  bool _isSearching = false;
  String _searchQuery = "";
  String _activeFilter = "all";
  final TextEditingController _searchController = TextEditingController();
  bool _isSelectionMode = false;
  final Set<dynamic> _selectedKeys = {};

  // --- SIMPLE TEXT PREVIEW ---
  String _getSimpleText(String content) {
    if (content.isEmpty) return "";
    try {
      var decoded = jsonDecode(content);
      if (decoded is List) {
        return decoded.map((e) => e['insert'] ?? '').join().trim();
      }
      return content;
    } catch (e) {
      return content;
    }
  }

  void _showThemePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), borderRadius: const BorderRadius.vertical(top: Radius.circular(30))),
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Mochi Themes 🌸", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _colorOption(const Color(0xFFFDE69A), "Sunny"),
                _colorOption(const Color(0xFFFFB7CE), "Sakura"),
                _colorOption(const Color(0xFFB2E2F2), "Sky"),
                _colorOption(const Color(0xFFD1B3FF), "Lavender"),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colorOption(Color color, String name) {
    return GestureDetector(
      onTap: () { MochiApp.of(context)?.changeTheme(color); Navigator.pop(context); },
      child: Column(children: [CircleAvatar(backgroundColor: color, radius: 25, child: const Icon(Icons.brush, color: Colors.white, size: 20)), const SizedBox(height: 8), Text(name, style: const TextStyle(color: Colors.black54))]),
    );
  }

  void _handleBulkAction(String action, Box<Note> box) async {
    for (var key in _selectedKeys) {
      final note = box.get(key);
      if (note != null) {
        if (action == 'delete') await note.delete();
        else if (action == 'pin') { note.isPinned = !note.isPinned; await note.save(); }
        else if (action == 'star') { note.isFavorite = !note.isFavorite; await note.save(); }
      }
    }
    setState(() { _isSelectionMode = false; _selectedKeys.clear(); });
  }

  @override
  Widget build(BuildContext context) {
    var box = Hive.box<Note>('mochi_box');
    Color currentTheme = Theme.of(context).primaryColor;

    return Scaffold(
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(image: DecorationImage(image: AssetImage('assets/anime.jpg'), fit: BoxFit.cover))),
          _currentIndex == 1 ? _buildDescriptionTab(box, currentTheme) : CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: currentTheme.withOpacity(0.95),
                floating: true, pinned: true, elevation: 0,
                leading: _isSelectionMode
                    ? IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() { _isSelectionMode = false; _selectedKeys.clear(); }))
                    : null,
                title: _isSelectionMode
                    ? Text("${_selectedKeys.length} Selected", style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold))
                    : (_isSearching
                    ? TextField(controller: _searchController, autofocus: true, decoration: const InputDecoration(hintText: "Search...", border: InputBorder.none), onChanged: (v) => setState(() => _searchQuery = v))
                    : Text(_activeFilter == "pinned" ? "Pinned 📌" : _activeFilter == "starred" ? "Starred ⭐" : "Mochi Notes", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87))),
                actions: _isSelectionMode ? [
                  IconButton(icon: const Icon(Icons.push_pin_outlined), onPressed: () => _handleBulkAction('pin', box)),
                  IconButton(icon: const Icon(Icons.star_outline), onPressed: () => _handleBulkAction('star', box)),
                  IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => _handleBulkAction('delete', box)),
                ] : [
                  IconButton(icon: Icon(_isSearching ? Icons.close : Icons.search), onPressed: () => setState(() { _isSearching = !_isSearching; if (!_isSearching) _searchQuery = ""; }))
                ],
              ),
              SliverToBoxAdapter(
                child: ValueListenableBuilder(
                  valueListenable: box.listenable(),
                  builder: (context, Box<Note> box, _) {
                    final allNotes = box.values.toList();

                    // --- FIXED: Empty State logic with character ---
                    if (allNotes.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 120), // Adjust spacing to center properly
                            Image.asset('assets/idea_character.png', height: 220),
                            const SizedBox(height: 20),
                            const Text(
                              "Empty Mochi... ✨\nStart writing your story!",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                shadows: [Shadow(color: Colors.black45, blurRadius: 10)],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final filteredNotes = allNotes.where((note) => note.title.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
                    return ListView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: filteredNotes.length, itemBuilder: (c, i) => _buildNoteItem(filteredNotes[i]));
                  },
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => index == 3 ? _showThemePicker() : setState(() => _currentIndex = index),
        backgroundColor: currentTheme, selectedItemColor: Colors.black, type: BottomNavigationBarType.fixed,
        items: const [BottomNavigationBarItem(icon: Icon(Icons.home), label: ""), BottomNavigationBarItem(icon: Icon(Icons.description), label: ""), BottomNavigationBarItem(icon: Icon(Icons.dashboard_customize_outlined), label: ""), BottomNavigationBarItem(icon: Icon(Icons.palette_outlined), label: "")],
      ),
      floatingActionButton: _isSelectionMode ? null : FloatingActionButton(backgroundColor: currentTheme, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const AddNoteScreen())), child: const Icon(Icons.add, color: Colors.black87)),
    );
  }

  Widget _buildNoteItem(Note note) {
    bool isSelected = _selectedKeys.contains(note.key);
    return GestureDetector(
      onLongPress: () { setState(() { _isSelectionMode = true; _selectedKeys.add(note.key); }); },
      onTap: () {
        if (_isSelectionMode) {
          setState(() { _selectedKeys.contains(note.key) ? _selectedKeys.remove(note.key) : _selectedKeys.add(note.key); if (_selectedKeys.isEmpty) _isSelectionMode = false; });
        } else { Navigator.push(context, MaterialPageRoute(builder: (c) => NoteViewScreen(note: note))); }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: isSelected ? Colors.white.withOpacity(0.3) : Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(25), border: Border.all(color: Colors.white24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(note.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18), maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (note.isPinned) const Icon(Icons.push_pin, color: Colors.blueAccent, size: 16),
          ]),
          const SizedBox(height: 10),
          Text(_getSimpleText(note.content), style: const TextStyle(color: Colors.white70, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }

  Widget _buildDescriptionTab(Box<Note> box, Color theme) {
    return const Center(child: Text("Mochi Insights ✨", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)));
  }
}