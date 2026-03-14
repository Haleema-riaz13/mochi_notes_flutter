import 'package:hive/hive.dart';

part 'note_model.g.dart';

@HiveType(typeId: 0)
class Note extends HiveObject { // <--- Yeh 'extends HiveObject' hona chahiye
  @HiveField(0)
  String title;
  @HiveField(1)
  String content;
  @HiveField(2)
  String date;
  @HiveField(3)
  bool isFavorite;
  @HiveField(4)
  bool isPinned;

  Note({
    required this.title,
    required this.content,
    required this.date,
    this.isFavorite = false,
    this.isPinned = false,
  });
}