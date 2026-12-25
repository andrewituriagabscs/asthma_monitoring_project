import 'dart:math';
import '../models/sensor_reading.dart';
import 'local_data_service.dart';

class DemoDataService {
  static final DemoDataService _instance = DemoDataService._internal();

  factory DemoDataService() => _instance;
  DemoDataService._internal();

  final LocalDataService _dataService = LocalDataService();
  final Random _random = Random();

  /// Generate and save demo data for the last 24 hours
  Future<int> generateDemoData({
    required String userId,
    required String deviceId,
    int readingsPerHour = 30, // 1 reading every 2 minutes
  }) async {
    int count = 0;
    final now = DateTime.now();
    final startTime = now.subtract(Duration(hours: 24));

    // Generate readings throughout the day
    for (int hour = 0; hour < 24; hour++) {
      for (int minute = 0; minute < 60; minute += (60 ~/ readingsPerHour)) {
        final timestamp = startTime.add(Duration(hours: hour, minutes: minute));
        
        // Vary health levels throughout the day (simulate real patterns)
        final healthTone = _getHealthTone(hour);
        final reading = _generateReading(userId, deviceId, timestamp, healthTone);
        
        await _dataService.insertReading(reading);
        count++;
      }
    }

    return count;
  }

  /// Get health tone based on time of day (morning might be worse, afternoon better, etc)
  int _getHealthTone(int hour) {
    if (hour >= 6 && hour <= 8) return 2; // Morning - Yellow (worse)
    if (hour >= 12 && hour <= 14) return 1; // Afternoon - Green (better)
    if (hour >= 18 && hour <= 20) return 2; // Evening - Yellow
    if (hour >= 22 || hour <= 3) return 3; // Night - Red (worst)
    return 1; // Default green
  }

  /// Generate a realistic sensor reading
  SensorReading _generateReading(
    String userId,
    String deviceId,
    DateTime timestamp,
    int healthTone,
  ) {
    late double spo2;
    late double heartRate;
    late double breathingRate;
    late double peakFlow;
    late bool coughDetected;

    switch (healthTone) {
      case 1: // GREEN - Well controlled
        spo2 = 97 + _random.nextDouble() * 3; // 97-100%
        heartRate = 60 + _random.nextDouble() * 30; // 60-90 bpm
        breathingRate = 14 + _random.nextDouble() * 6; // 14-20 breaths/min
        peakFlow = 450 + _random.nextDouble() * 50; // 450-500
        coughDetected = _random.nextDouble() > 0.95; // 5% chance
        break;

      case 2: // YELLOW - Warning
        spo2 = 92 + _random.nextDouble() * 5; // 92-97%
        heartRate = 75 + _random.nextDouble() * 35; // 75-110 bpm
        breathingRate = 20 + _random.nextDouble() * 10; // 20-30 breaths/min
        peakFlow = 300 + _random.nextDouble() * 100; // 300-400
        coughDetected = _random.nextDouble() > 0.7; // 30% chance
        break;

      case 3: // RED - Emergency
        spo2 = 88 + _random.nextDouble() * 4; // 88-92%
        heartRate = 110 + _random.nextDouble() * 40; // 110-150 bpm
        breathingRate = 30 + _random.nextDouble() * 15; // 30-45 breaths/min
        peakFlow = 200 + _random.nextDouble() * 100; // 200-300
        coughDetected = _random.nextDouble() > 0.3; // 70% chance
        break;

      default:
        spo2 = 98;
        heartRate = 70;
        breathingRate = 16;
        peakFlow = 480;
        coughDetected = false;
    }

    final reading = SensorReading(
      userId: userId,
      deviceId: deviceId,
      spo2: spo2,
      heartRate: heartRate,
      breathingRate: breathingRate,
      peakFlow: peakFlow,
      coughDetected: coughDetected,
      timestamp: timestamp,
    );

    // Classify level based on thresholds
    final thresholds = AsthmaThresholds(personalBestPeakFlow: 500);
    final level = thresholds.classifyLevel(reading);
    reading.levelNumber = level;
    reading.levelStatus = ['', 'GREEN', 'YELLOW', 'RED'][level];
    reading.levelName = ['', 'Well-Controlled', 'Warning', 'Emergency'][level];

    return reading;
  }

  /// Clear all demo data
  Future<void> clearDemoData() async {
    // This would need to be implemented in LocalDataService
    // For now, we'll just note that data can be cleared by logging out
  }

  /// Get summary of generated data
  String getSummaryMessage(int count) {
    return '''
✅ Demo Data Generated!
━━━━━━━━━━━━━━━━━━━━━━━━━
📊 Generated: $count sensor readings
📅 Period: Last 24 hours
⏱️ Interval: ~2 minutes between readings
📈 Health Levels: Green, Yellow, Red mixed
🎯 Ready to view in:
   • Real-Time Monitoring dashboard
   • Summary Report page
━━━━━━━━━━━━━━━━━━━━━━━━━
''';
  }
}
