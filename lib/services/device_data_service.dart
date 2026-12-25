/// Singleton service for managing vital signs data from device
class DeviceDataService {
  static final DeviceDataService _instance = DeviceDataService._internal();
  
  factory DeviceDataService() => _instance;
  
  DeviceDataService._internal();

  final List<int> _bpmValues = [];
  final List<int> _spo2Values = [];

  /// Add BPM reading
  void addBpm(int bpm) => _bpmValues.add(bpm);
  
  /// Add SpO2 reading
  void addSpo2(int spo2) => _spo2Values.add(spo2);

  /// Get all BPM readings
  List<int> get bpmValues => List.unmodifiable(_bpmValues);
  
  /// Get all SpO2 readings
  List<int> get spo2Values => List.unmodifiable(_spo2Values);

  /// Clear all data
  void clear() {
    _bpmValues.clear();
    _spo2Values.clear();
  }

  /// Calculate average BPM
  int get avgBpm =>
      _bpmValues.isEmpty ? 0 : (_bpmValues.reduce((a, b) => a + b) ~/ _bpmValues.length);

  /// Calculate average SpO2
  int get avgSpo2 =>
      _spo2Values.isEmpty ? 0 : (_spo2Values.reduce((a, b) => a + b) ~/ _spo2Values.length);

  /// Check if data collection is complete (120 samples = 2 minutes)
  bool get isComplete => _bpmValues.length >= 120;
  
  /// Get total readings count
  int get readingCount => _bpmValues.length;
}
