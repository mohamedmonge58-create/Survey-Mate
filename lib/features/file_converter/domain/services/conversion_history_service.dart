import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/file_converter_models.dart';

class ConversionHistoryService {
  static const String _key = 'file_conversion_history';

  static Future<List<ConversionHistoryItem>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonStr = prefs.getString(_key);
    if (jsonStr == null || jsonStr.isEmpty) return [];

    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded
          .map((item) =>
              ConversionHistoryItem.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> addHistoryItem(ConversionHistoryItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final List<ConversionHistoryItem> current = await getHistory();

    // Insert at beginning, limit to 20 recent items
    current.insert(0, item);
    if (current.length > 20) {
      current.removeRange(20, current.length);
    }

    final String encoded =
        jsonEncode(current.map((e) => e.toJson()).toList());
    await prefs.setString(_key, encoded);
  }

  static Future<void> deleteHistoryItem(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final List<ConversionHistoryItem> current = await getHistory();
    current.removeWhere((item) => item.id == id);
    final String encoded =
        jsonEncode(current.map((e) => e.toJson()).toList());
    await prefs.setString(_key, encoded);
  }

  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
