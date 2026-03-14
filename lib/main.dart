import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // Localization ke liye
import 'package:flutter_quill/flutter_quill.dart' as quill; // Quill Localizations ke liye
import 'package:mochi_notes/screens/splash_screen.dart';
import 'models/note_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Hive Initialize
  await Hive.initFlutter();

  // Register Adapter (Ensure karein aapne build_runner chalaya hai)
  Hive.registerAdapter(NoteAdapter());

  // Box Open karein
  await Hive.openBox<Note>('mochi_box');

  runApp(const MochiApp());
}

class MochiApp extends StatefulWidget {
  const MochiApp({super.key});

  @override
  State<MochiApp> createState() => _MochiAppState();

  // Theme change karne ke liye static method
  static _MochiAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_MochiAppState>();
}

class _MochiAppState extends State<MochiApp> {
  // Default Theme Color (Sakura Pink)
  Color _primaryColor = const Color(0xFFFFB7CE);

  void changeTheme(Color newColor) {
    setState(() {
      _primaryColor = newColor;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mochi Notes',

      // --- IMPORTANT: Localization Delegates (Rich Editor Fix) ---
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        quill.FlutterQuillLocalizations.delegate, // Is se Red Error khatam hoga
      ],
      supportedLocales: const [
        Locale('en', 'US'),
        Locale('ur', 'PK'), // Optional: Urdu support
      ],
      // -------------------------------------------------------

      theme: ThemeData(
        primaryColor: _primaryColor,
        colorScheme: ColorScheme.fromSeed(seedColor: _primaryColor),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}