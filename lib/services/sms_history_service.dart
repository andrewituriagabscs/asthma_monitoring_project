import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class SMSHistoryService {
  static const String _historyKey = 'sms_history';
  static final SMSHistoryService _instance = SMSHistoryService._internal();

  factory SMSHistoryService() => _instance;
  SMSHistoryService._internal();

  /// Add SMS to history
  Future<void> addSMSToHistory({
    required String userId,
    required int alertLevel,
    required String phoneNumber,
    required String message,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyKey = '${_historyKey}_$userId';
      
      // Get existing history
      final historyJson = prefs.getString(historyKey) ?? '[]';
      final List<dynamic> history = jsonDecode(historyJson);
      
      // Add new SMS entry
      final newEntry = {
        'timestamp': DateTime.now().toIso8601String(),
        'level': alertLevel,
        'levelName': _getLevelName(alertLevel),
        'phone': phoneNumber,
        'message': message,
        'status': 'Delivered',
      };
      
      history.add(newEntry);
      
      // Keep only last 100 SMS (avoid storage bloat)
      if (history.length > 100) {
        history.removeAt(0);
      }
      
      // Save back to SharedPreferences
      await prefs.setString(historyKey, jsonEncode(history));
    } catch (e) {
      print('Error adding SMS to history: $e');
    }
  }

  /// Get SMS history for user
  Future<List<Map<String, dynamic>>> getHistory(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyKey = '${_historyKey}_$userId';
      final historyJson = prefs.getString(historyKey) ?? '[]';
      final List<dynamic> history = jsonDecode(historyJson);
      
      // Return in reverse order (newest first)
      return (history.cast<Map<String, dynamic>>()).reversed.toList();
    } catch (e) {
      print('Error getting SMS history: $e');
      return [];
    }
  }

  /// Get count of SMS alerts sent
  Future<int> getSMSCount(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyKey = '${_historyKey}_$userId';
      final historyJson = prefs.getString(historyKey) ?? '[]';
      final List<dynamic> history = jsonDecode(historyJson);
      return history.length;
    } catch (e) {
      return 0;
    }
  }

  /// Clear SMS history for user
  Future<void> clearHistory(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyKey = '${_historyKey}_$userId';
      await prefs.remove(historyKey);
    } catch (e) {
      print('Error clearing SMS history: $e');
    }
  }

  /// Get level name from level number
  String _getLevelName(int level) {
    switch (level) {
      case 1:
        return 'Green - Well Controlled';
      case 2:
        return 'Yellow - Warning';
      case 3:
        return 'Red - Emergency';
      default:
        return 'Unknown';
    }
  }

  /// Get level color
  String getLevelColor(int level) {
    switch (level) {
      case 1:
        return '🟢';
      case 2:
        return '🟡';
      case 3:
        return '🔴';
      default:
        return '⚪';
    }
  }
}
