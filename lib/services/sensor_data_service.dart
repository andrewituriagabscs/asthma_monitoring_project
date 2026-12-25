import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/sensor_reading.dart';
import 'local_data_service.dart';

class SensorDataService {
  static final SensorDataService _instance = SensorDataService._internal();

  factory SensorDataService() => _instance;
  SensorDataService._internal();

  final LocalDataService _dataService = LocalDataService();
  final _sensorStreamController = StreamController<SensorReading>.broadcast();
  final _levelChangeController = StreamController<int>.broadcast(); // Alert level changes
  
  Stream<SensorReading> get sensorStream => _sensorStreamController.stream;
  Stream<int> get levelChangeStream => _levelChangeController.stream;

  Timer? _pollTimer;
  String? _currentDeviceIp;
  int _currentDevicePort = 5000;
  String? _userId;
  String? _deviceId;
  AsthmaThresholds? _thresholds;
  int _lastLevel = 1;

  /// Initialize sensor service with device connection details
  Future<void> initialize({
    required String userId,
    required String deviceId,
    required String deviceIp,
    int devicePort = 5000,
    required double personalBestPeakFlow,
  }) async {
    _userId = userId;
    _deviceId = deviceId;
    _currentDeviceIp = deviceIp;
    _currentDevicePort = devicePort;
    _thresholds = AsthmaThresholds(personalBestPeakFlow: personalBestPeakFlow);
  }

  /// Start polling sensor data from ESP32
  Future<void> startMonitoring({
    Duration pollInterval = const Duration(seconds: 2),
  }) async {
    if (_userId == null || _deviceId == null || _currentDeviceIp == null) {
      throw Exception('Sensor service not initialized. Call initialize() first.');
    }

    // Stop existing timer
    _pollTimer?.cancel();

    // Start polling
    _pollTimer = Timer.periodic(pollInterval, (_) async {
      await _fetchSensorData();
    });

    print('✅ Sensor monitoring started. Polling every ${pollInterval.inSeconds}s');
  }

  /// Stop monitoring
  void stopMonitoring() {
    _pollTimer?.cancel();
    _pollTimer = null;
    print('⏹️ Sensor monitoring stopped');
  }

  /// Fetch latest sensor data from ESP32
  Future<void> _fetchSensorData() async {
    try {
      final url = Uri.http(
        '$_currentDeviceIp:$_currentDevicePort',
        '/api/sensor/latest',
      );

      final response = await http.get(url).timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw Exception('ESP32 connection timeout'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        
        // Create sensor reading from ESP32 data
        final reading = SensorReading.fromJson(
          json,
          _userId!,
          _deviceId!,
        );

        // Classify alert level
        final newLevel = _thresholds!.classifyLevel(reading);
        reading.levelNumber = newLevel;
        reading.levelStatus = ['', 'GREEN', 'YELLOW', 'RED'][newLevel];
        reading.levelName = ['', 'Well-Controlled', 'Warning', 'Emergency'][newLevel];

        // Notify level change
        if (newLevel != _lastLevel) {
          _levelChangeController.add(newLevel);
          _lastLevel = newLevel;
        }

        // Save to database
        await _dataService.insertReading(reading);

        // Broadcast to listeners
        _sensorStreamController.add(reading);

        print('📊 Sensor data: ${reading.toString()}');
      } else {
        print('❌ ESP32 error: ${response.statusCode}');
      }
    } catch (e) {
      print('⚠️ Sensor fetch error: $e');
    }
  }

  /// Manually submit sensor data (for testing or manual entry)
  Future<void> submitManualReading(SensorReading reading) async {
    try {
      final newLevel = _thresholds!.classifyLevel(reading);
      reading.levelNumber = newLevel;
      reading.levelStatus = ['', 'GREEN', 'YELLOW', 'RED'][newLevel];
      reading.levelName = ['', 'Well-Controlled', 'Warning', 'Emergency'][newLevel];

      if (newLevel != _lastLevel) {
        _levelChangeController.add(newLevel);
        _lastLevel = newLevel;
      }

      await _dataService.insertReading(reading);
      _sensorStreamController.add(reading);
    } catch (e) {
      print('❌ Manual reading error: $e');
      rethrow;
    }
  }

  /// Get recent readings history
  Future<List<SensorReading>> getRecentReadings({int limit = 50}) async {
    try {
      final readings = await _dataService.getReadings(limit: limit);
      return readings.map((r) => SensorReading.fromMap(r as Map<String, dynamic>)).toList();
    } catch (e) {
      print('❌ History fetch error: $e');
      return [];
    }
  }

  /// Cleanup
  void dispose() {
    _pollTimer?.cancel();
    _sensorStreamController.close();
    _levelChangeController.close();
  }
}
