/// Represents a single sensor reading from ESP32
class SensorReading {
  final String id;
  final String userId;
  final String deviceId;
  final double breathingRate; // breaths per minute
  final double spo2; // blood oxygen percentage
  final double heartRate; // beats per minute
  final double peakFlow; // L/min
  final bool coughDetected;
  final DateTime timestamp;
  
  // Calculated fields
  late String levelStatus; // 'GREEN', 'YELLOW', 'RED'
  late String levelName; // 'Well-Controlled', 'Warning', 'Emergency'
  late int levelNumber; // 1, 2, 3

  SensorReading({
    String? id,
    required this.userId,
    required this.deviceId,
    required this.breathingRate,
    required this.spo2,
    required this.heartRate,
    required this.peakFlow,
    required this.coughDetected,
    DateTime? timestamp,
  })  : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        timestamp = timestamp ?? DateTime.now();

  /// Convert to map for SQLite storage
  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'deviceId': deviceId,
    'breathingRate': breathingRate,
    'spo2': spo2,
    'heartRate': heartRate,
    'peakFlow': peakFlow,
    'coughDetected': coughDetected ? 1 : 0,
    'timestamp': timestamp.toIso8601String(),
  };

  /// Create from map
  factory SensorReading.fromMap(Map<String, dynamic> map) {
    return SensorReading(
      id: map['id'] as String?,
      userId: map['userId'] as String,
      deviceId: map['deviceId'] as String,
      breathingRate: (map['breathingRate'] as num).toDouble(),
      spo2: (map['spo2'] as num).toDouble(),
      heartRate: (map['heartRate'] as num).toDouble(),
      peakFlow: (map['peakFlow'] as num).toDouble(),
      coughDetected: (map['coughDetected'] as int) == 1,
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }

  /// Create from JSON from ESP32
  factory SensorReading.fromJson(Map<String, dynamic> json, String userId, String deviceId) {
    return SensorReading(
      userId: userId,
      deviceId: deviceId,
      breathingRate: (json['breathing_rate'] as num).toDouble(),
      spo2: (json['spo2'] as num).toDouble(),
      heartRate: (json['heart_rate'] ?? json['bpm'] as num).toDouble(),
      peakFlow: (json['peak_flow'] as num).toDouble(),
      coughDetected: json['cough_detected'] as bool? ?? false,
      timestamp: json['timestamp'] != null 
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }

  @override
  String toString() =>
      'SensorReading(breathing: $breathingRate, spo2: $spo2%, peak_flow: $peakFlow, level: $levelNumber-$levelName)';
}

/// Thresholds for asthma level classification
class AsthmaThresholds {
  final double personalBestPeakFlow; // User's baseline peak flow
  
  // Level 1 (GREEN) - Well-controlled
  static const double level1MinSpo2 = 95.0;
  static const double level1MaxBreathingRate = 20.0;
  static const double level1MinPeakFlowPercent = 80.0; // 80% of personal best

  // Level 2 (YELLOW) - Warning
  static const double level2MinSpo2 = 90.0;
  static const double level2MaxBreathingRate = 30.0;
  static const double level2MinPeakFlowPercent = 50.0; // 50% of personal best
  
  // Level 3 (RED) - Emergency
  static const double level3MinSpo2 = 90.0; // < 90
  static const double level3MaxBreathingRate = 40.0; // > 40 is danger
  static const double level3MinPeakFlowPercent = 50.0; // < 50% is danger

  AsthmaThresholds({
    required this.personalBestPeakFlow,
  });

  /// Classify reading into level (1, 2, or 3)
  int classifyLevel(SensorReading reading) {
    const double minSpo2Level3 = 85;
    const double minSpo2Level2 = 90;
    const double maxBreathingRateLevel2 = 35;
    const double minPeakFlowPercentLevel2 = 60;
    
    final peakFlowPercent = (reading.peakFlow / personalBestPeakFlow) * 100;
    
    // LEVEL 3 (RED) - EMERGENCY
    if (reading.spo2 < minSpo2Level3 || 
        reading.breathingRate > 40 ||
        peakFlowPercent < 50 ||
        (reading.coughDetected && reading.breathingRate > 35)) {
      return 3;
    }
    
    // LEVEL 2 (YELLOW) - WARNING
    if (reading.spo2 < minSpo2Level2 ||
        reading.breathingRate > maxBreathingRateLevel2 ||
        peakFlowPercent < minPeakFlowPercentLevel2 ||
        reading.coughDetected) {
      return 2;
    }
    
    // LEVEL 1 (GREEN) - WELL-CONTROLLED
    return 1;
  }
}
