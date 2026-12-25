class DataService {
  static final DataService _instance = DataService._internal();
  factory DataService() => _instance;
  DataService._internal();

  final List<int> _bpmValues = [];
  final List<int> _spo2Values = [];

  void addBpm(int bpm) => _bpmValues.add(bpm);
  void addSpo2(int spo2) => _spo2Values.add(spo2);

  List<int> get bpmValues => List.unmodifiable(_bpmValues);
  List<int> get spo2Values => List.unmodifiable(_spo2Values);

  void clear() {
    _bpmValues.clear();
    _spo2Values.clear();
  }

  int get avgBpm =>
      _bpmValues.isEmpty ? 0 : (_bpmValues.reduce((a, b) => a + b) ~/ _bpmValues.length);
  int get avgSpo2 =>
      _spo2Values.isEmpty ? 0 : (_spo2Values.reduce((a, b) => a + b) ~/ _spo2Values.length);

  bool get isComplete => _bpmValues.length >= 120; // 2 minutes @ 1 sample/sec
}
