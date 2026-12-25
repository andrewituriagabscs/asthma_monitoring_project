import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class LocalDataService {
  static final LocalDataService _instance = LocalDataService._internal();

  factory LocalDataService() {
    return _instance;
  }

  LocalDataService._internal();

  // User ID will be set when user logs in
  static String _currentUserId = '';

  /// Set current user ID (call this after successful login)
  static void setCurrentUser(String userId) {
    _currentUserId = userId;
  }

  /// Get current user ID
  static String getCurrentUser() => _currentUserId;

  /// Clear current user (call this on logout)
  static void clearCurrentUser() {
    _currentUserId = '';
  }

  // Generate user-specific storage keys
  String _getSymptomKey(String userId) => 'symptoms_$userId';
  String _getTriggerKey(String userId) => 'triggers_$userId';
  String _getMedicationKey(String userId) => 'medications_$userId';
  String _getAlertKey(String userId) => 'alerts_$userId';

  // ========== SYMPTOMS ==========
  Future<bool> addSymptom({
    required String symptomType,
    required int severity,
    required String description,
  }) async {
    if (_currentUserId.isEmpty) {
      print('Error: No user logged in');
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getSymptomKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      list.add({
        'id': DateTime.now().millisecondsSinceEpoch,
        'type': symptomType,
        'severity': severity,
        'description': description,
        'timestamp': DateTime.now().toIso8601String(),
      });

      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      print('Error adding symptom: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getSymptoms() async {
    if (_currentUserId.isEmpty) return [];

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getSymptomKey(_currentUserId);
      final data = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      list.sort((a, b) => DateTime.parse(b['timestamp']).compareTo(DateTime.parse(a['timestamp'])));
      return list;
    } catch (e) {
      print('Error fetching symptoms: $e');
      return [];
    }
  }

  /// Edit existing symptom
  Future<bool> editSymptom({
    required int symptomId,
    required String symptomType,
    required int severity,
    required String description,
  }) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getSymptomKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      // Find and update the symptom
      final index = list.indexWhere((item) => item['id'] == symptomId);
      if (index >= 0) {
        list[index] = {
          'id': symptomId,
          'type': symptomType,
          'severity': severity,
          'description': description,
          'timestamp': list[index]['timestamp'], // Keep original timestamp
        };
        await prefs.setString(key, jsonEncode(list));
        return true;
      }
      return false;
    } catch (e) {
      print('Error editing symptom: $e');
      return false;
    }
  }

  /// Delete symptom
  Future<bool> deleteSymptom(int symptomId) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getSymptomKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      list.removeWhere((item) => item['id'] == symptomId);
      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      return false;
    }
  }

  // ========== TRIGGERS ==========
  Future<bool> addTrigger({
    required String triggerType,
    required String description,
  }) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getTriggerKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      list.add({
        'id': DateTime.now().millisecondsSinceEpoch,
        'type': triggerType,
        'description': description,
        'timestamp': DateTime.now().toIso8601String(),
      });

      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      print('Error adding trigger: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getTriggers() async {
    if (_currentUserId.isEmpty) return [];

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getTriggerKey(_currentUserId);
      final data = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      list.sort((a, b) => DateTime.parse(b['timestamp']).compareTo(DateTime.parse(a['timestamp'])));
      return list;
    } catch (e) {
      return [];
    }
  }

  /// Edit trigger
  Future<bool> editTrigger({
    required int triggerId,
    required String triggerType,
    required String description,
  }) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getTriggerKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      final index = list.indexWhere((item) => item['id'] == triggerId);
      if (index >= 0) {
        list[index] = {
          'id': triggerId,
          'type': triggerType,
          'description': description,
          'timestamp': list[index]['timestamp'],
        };
        await prefs.setString(key, jsonEncode(list));
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Delete trigger
  Future<bool> deleteTrigger(int triggerId) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getTriggerKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      list.removeWhere((item) => item['id'] == triggerId);
      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      return false;
    }
  }

  // ========== MEDICATIONS ==========
  Future<bool> addMedication({
    required String name,
    required String dose,
    required String unit,
    required String dosageTime,
  }) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getMedicationKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      list.add({
        'id': DateTime.now().millisecondsSinceEpoch,
        'name': name,
        'dose': dose,
        'unit': unit,
        'dosageTime': dosageTime,
        'timestamp': DateTime.now().toIso8601String(),
        'lastTaken': null,
      });

      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      print('Error adding medication: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getMedications() async {
    if (_currentUserId.isEmpty) return [];

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getMedicationKey(_currentUserId);
      final data = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      list.sort((a, b) => DateTime.parse(b['timestamp']).compareTo(DateTime.parse(a['timestamp'])));
      return list;
    } catch (e) {
      return [];
    }
  }

  /// Edit medication
  Future<bool> editMedication({
    required int medicationId,
    required String name,
    required String dose,
    required String unit,
    required String dosageTime,
  }) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getMedicationKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      final index = list.indexWhere((item) => item['id'] == medicationId);
      if (index >= 0) {
        list[index] = {
          'id': medicationId,
          'name': name,
          'dose': dose,
          'unit': unit,
          'dosageTime': dosageTime,
          'timestamp': list[index]['timestamp'],
          'lastTaken': list[index]['lastTaken'],
        };
        await prefs.setString(key, jsonEncode(list));
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Delete medication
  Future<bool> deleteMedication(int medicationId) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getMedicationKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      list.removeWhere((item) => item['id'] == medicationId);
      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      return false;
    }
  }

  // ========== ALERTS ==========
  Future<bool> addAlert({
    required String metric,
    required double threshold,
    required String operator, // 'above', 'below'
  }) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getAlertKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();

      list.add({
        'id': DateTime.now().millisecondsSinceEpoch,
        'metric': metric,
        'threshold': threshold,
        'operator': operator,
        'timestamp': DateTime.now().toIso8601String(),
      });

      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getAlerts() async {
    if (_currentUserId.isEmpty) return [];

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getAlertKey(_currentUserId);
      final data = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      return list;
    } catch (e) {
      return [];
    }
  }

  Future<bool> deleteAlert(int id) async {
    if (_currentUserId.isEmpty) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getAlertKey(_currentUserId);
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();
      list.removeWhere((item) => item['id'] == id);
      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      return false;
    }
  }

  // ========== SENSOR READINGS (Real-time Monitoring) ==========
  Future<bool> insertReading(dynamic reading) async {
    if (_currentUserId.isEmpty) {
      print('Error: No user logged in for sensor reading');
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'sensor_readings_$_currentUserId';
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();
      
      // Add new reading
      list.add(reading.toMap());
      
      // Keep only last 1000 readings to avoid storage bloat
      if (list.length > 1000) {
        list.removeRange(0, list.length - 1000);
      }
      
      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      print('Error inserting sensor reading: $e');
      return false;
    }
  }

  /// Get recent sensor readings
  Future<List<dynamic>> getReadings({int limit = 50}) async {
    if (_currentUserId.isEmpty) {
      return [];
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'sensor_readings_$_currentUserId';
      final data = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      
      // Return last N readings
      if (list.length <= limit) {
        return list;
      }
      return list.sublist(list.length - limit);
    } catch (e) {
      print('Error fetching sensor readings: $e');
      return [];
    }
  }

  /// Get all readings for date range
  Future<List<dynamic>> getReadingsByDateRange(DateTime startDate, DateTime endDate) async {
    if (_currentUserId.isEmpty) {
      return [];
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'sensor_readings_$_currentUserId';
      final data = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      
      return list.where((reading) {
        final timestamp = DateTime.parse(reading['timestamp'] as String);
        return timestamp.isAfter(startDate) && timestamp.isBefore(endDate);
      }).toList();
    } catch (e) {
      print('Error fetching readings by date: $e');
      return [];
    }
  }

  /// Clear old sensor readings (older than specified days)
  Future<bool> clearOldReadings({int olderThanDays = 30}) async {
    if (_currentUserId.isEmpty) {
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'sensor_readings_$_currentUserId';
      final existing = prefs.getString(key) ?? '[]';
      final list = (jsonDecode(existing) as List).cast<Map<String, dynamic>>();
      
      final cutoffDate = DateTime.now().subtract(Duration(days: olderThanDays));
      list.removeWhere((reading) {
        final timestamp = DateTime.parse(reading['timestamp'] as String);
        return timestamp.isBefore(cutoffDate);
      });
      
      await prefs.setString(key, jsonEncode(list));
      return true;
    } catch (e) {
      print('Error clearing old readings: $e');
      return false;
    }
  }
}

