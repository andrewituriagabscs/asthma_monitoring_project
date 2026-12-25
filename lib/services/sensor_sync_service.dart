import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/sensor_reading.dart';
import 'local_data_service.dart';

/// Service for syncing sensor data with backend server
class SensorSyncService {
  static final SensorSyncService _instance = SensorSyncService._internal();

  factory SensorSyncService() => _instance;
  SensorSyncService._internal();

  final String baseUrl = 'http://192.168.1.34:8000'; // Your Django backend
  String? _authToken;
  String? _userId;

  /// Initialize sync service with authentication token
  void initialize({
    required String authToken,
    required String userId,
  }) {
    _authToken = authToken;
    _userId = userId;
  }

  /// Sync a single sensor reading to backend
  Future<bool> syncReading(SensorReading reading) async {
    if (_authToken == null || _userId == null) {
      print('⚠️ Sync not initialized. Call initialize() first.');
      return false;
    }

    try {
      final url = Uri.parse('$baseUrl/api/sensor-readings/');
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_authToken',
        },
        body: jsonEncode({
          'user_id': _userId,
          'device_id': reading.deviceId,
          'breathing_rate': reading.breathingRate,
          'spo2': reading.spo2,
          'heart_rate': reading.heartRate,
          'peak_flow': reading.peakFlow,
          'cough_detected': reading.coughDetected,
          'level': reading.levelNumber,
          'level_status': reading.levelStatus,
          'timestamp': reading.timestamp.toIso8601String(),
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 201 || response.statusCode == 200) {
        print('✅ Reading synced to backend: ${reading.id}');
        return true;
      } else {
        print('❌ Sync failed: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Sync error: $e');
      return false;
    }
  }

  /// Sync all pending readings to backend
  Future<int> syncAllReadings() async {
    if (_userId == null) {
      print('❌ User not set. Cannot sync readings.');
      return 0;
    }

    try {
      final readings = await LocalDataService().getReadings(limit: 1000);
      int syncedCount = 0;

      for (final readingMap in readings) {
        final reading = SensorReading.fromMap(readingMap as Map<String, dynamic>);
        final success = await syncReading(reading);
        if (success) syncedCount++;
      }

      print('✅ Synced $syncedCount readings to backend');
      return syncedCount;
    } catch (e) {
      print('❌ Batch sync error: $e');
      return 0;
    }
  }

  /// Fetch sensor readings from backend for a date range
  Future<List<SensorReading>> fetchReadingsFromBackend({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (_authToken == null || _userId == null) {
      print('⚠️ Not authenticated');
      return [];
    }

    try {
      final url = Uri.parse(
        '$baseUrl/api/sensor-readings/?user_id=$_userId&start_date=${startDate.toIso8601String()}&end_date=${endDate.toIso8601String()}',
      );

      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $_authToken',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final readings = data.map((json) {
          return SensorReading(
            userId: _userId!,
            deviceId: json['device_id'] as String,
            breathingRate: (json['breathing_rate'] as num).toDouble(),
            spo2: (json['spo2'] as num).toDouble(),
            heartRate: (json['heart_rate'] as num).toDouble(),
            peakFlow: (json['peak_flow'] as num).toDouble(),
            coughDetected: json['cough_detected'] as bool,
            timestamp: DateTime.parse(json['timestamp'] as String),
          );
        }).toList();

        print('✅ Fetched ${readings.length} readings from backend');
        return readings;
      } else {
        print('❌ Fetch failed: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Fetch error: $e');
      return [];
    }
  }

  /// Get alert statistics from backend
  Future<Map<String, dynamic>> getAlertStatistics({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (_authToken == null || _userId == null) {
      return {};
    }

    try {
      final url = Uri.parse(
        '$baseUrl/api/sensor-statistics/?user_id=$_userId&start_date=${startDate.toIso8601String()}&end_date=${endDate.toIso8601String()}',
      );

      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $_authToken',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return {};
    } catch (e) {
      print('❌ Statistics fetch error: $e');
      return {};
    }
  }

  /// Auto-sync readings periodically (call from monitoring service)
  Future<void> setupAutoSync({Duration interval = const Duration(minutes: 5)}) async {
    print('⏰ Setting up auto-sync every ${interval.inMinutes} minutes');
    
    // Initial sync
    await syncAllReadings();
    
    // Periodic sync can be added here with Timer if needed
  }
}
