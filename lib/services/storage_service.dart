
import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/diary_entry.dart';

class StorageService {
  static const String _storageKey = 'diary_entries';

  static Future<String> savePhoto(XFile image) async {
    final bytes = await image.readAsBytes();
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  static Future<void> saveEntry(DiaryEntry entry) async {
    final prefs = await SharedPreferences.getInstance();

    final entries = prefs.getStringList(_storageKey) ?? [];

    entries.add(jsonEncode(entry.toJson()));

    final success = await prefs.setStringList(
      _storageKey,
      entries,
    );

    if (!success) {
      throw Exception('Could not save diary entry.');
    }
  }

  static Future<List<DiaryEntry>> getEntries() async {
    final prefs = await SharedPreferences.getInstance();

    final entries = prefs.getStringList(_storageKey) ?? [];

    return entries
        .map(
          (item) => DiaryEntry.fromJson(
            jsonDecode(item) as Map<String, dynamic>,
          ),
        )
        .toList()
      ..sort(
        (a, b) => b.timestamp.compareTo(a.timestamp),
      );
  }

  static Future<void> clearEntries() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
