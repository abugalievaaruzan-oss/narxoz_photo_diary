import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

import '../models/diary_entry.dart';

class StorageService {
  static const String _storageKey = 'diary_entries';

  // Save photo permanently in app directory
  static Future<String> savePhoto(String imagePath) async {
    final directory = await getApplicationDocumentsDirectory();

    final extension = imagePath.contains('.')
        ? imagePath.substring(imagePath.lastIndexOf('.'))
        : '.jpg';

    final fileName = 'photo_${DateTime.now().microsecondsSinceEpoch}$extension';

    final newPath = '${directory.path}/$fileName';

    final imageFile = File(imagePath);

    await imageFile.copy(newPath);

    return newPath;
  }

  // Save diary entry
  static Future<void> saveEntry(DiaryEntry entry) async {
    final prefs = await SharedPreferences.getInstance();

    List<String> entries = prefs.getStringList(_storageKey) ?? [];

    entries.add(jsonEncode(entry.toJson()));

    await prefs.setStringList(_storageKey, entries);
  }

  // Load all diary entries
  static Future<List<DiaryEntry>> getEntries() async {
    final prefs = await SharedPreferences.getInstance();

    List<String> entries = prefs.getStringList(_storageKey) ?? [];

    return entries.map((item) {
      return DiaryEntry.fromJson(jsonDecode(item) as Map<String, dynamic>);
    }).toList()..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  // Delete all diary entries
  static Future<void> clearEntries() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_storageKey);
  }
}
