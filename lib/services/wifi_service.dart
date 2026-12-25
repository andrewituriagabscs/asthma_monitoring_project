import 'dart:async';
import 'dart:convert';
import 'dart:io';

class WiFiService {
  static final WiFiService _instance = WiFiService._internal();

  factory WiFiService() {
    return _instance;
  }

  WiFiService._internal();

  Socket? _socket;
  StreamSubscription? _streamSubscription;
  final _dataStreamController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get dataStream => _dataStreamController.stream;

  bool get isConnected => _socket != null;

  /// Connect to ESP32 via WiFi
  /// [host] - IP address of ESP32
  /// [port] - Port number (default 5000)
  Future<bool> connect({
    required String host,
    int port = 5000,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      disconnect(); // Close any existing connection
      
      _socket = await Socket.connect(
        host,
        port,
        timeout: timeout,
      ).timeout(timeout);

      // Listen to socket data
      _streamSubscription = _socket!.listen(
        _onDataReceived,
        onError: _onError,
        onDone: _onDone,
        cancelOnError: false,
      );

      return true;
    } catch (e) {
      print('WiFi connection error: $e');
      return false;
    }
  }

  /// Send data to ESP32
  Future<void> sendData(String data) async {
    if (_socket == null) {
      throw Exception('Not connected to ESP32');
    }
    _socket!.write(data);
    await _socket!.flush();
  }

  /// Parse incoming data from ESP32
  /// Expects JSON format: {"bpm": 72, "spo2": 98, "sound": 45}
  /// or CSV format: 72,98,45
  void _onDataReceived(List<int> data) {
    try {
      final dataStr = utf8.decode(data).trim();
      
      // Try JSON parsing first
      if (dataStr.startsWith('{')) {
        final jsonData = jsonDecode(dataStr) as Map<String, dynamic>;
        final parsedData = {
          'bpm': (jsonData['bpm'] ?? 0).toInt(),
          'spo2': (jsonData['spo2'] ?? 0).toInt(),
          'sound': (jsonData['sound'] ?? 0).toDouble(),
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        };
        _dataStreamController.add(parsedData);
      }
      // Try CSV parsing
      else if (dataStr.contains(',')) {
        final parts = dataStr.split(',');
        if (parts.length >= 3) {
          final parsedData = {
            'bpm': int.tryParse(parts[0]) ?? 0,
            'spo2': int.tryParse(parts[1]) ?? 0,
            'sound': double.tryParse(parts[2]) ?? 0.0,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
          };
          _dataStreamController.add(parsedData);
        }
      }
    } catch (e) {
      print('Error parsing ESP32 data: $e');
    }
  }

  void _onError(error) {
    print('Socket error: $error');
    _dataStreamController.addError(error);
    disconnect();
  }

  void _onDone() {
    print('ESP32 connection closed');
    disconnect();
  }

  /// Disconnect from ESP32
  void disconnect() {
    _streamSubscription?.cancel();
    _socket?.close().catchError((_) {});
    _socket = null;
  }

  /// Get connection info
  String? getConnectedHost() {
    return _socket?.remoteAddress.address;
  }

  int? getConnectedPort() {
    return _socket?.remotePort;
  }

  void dispose() {
    disconnect();
    _dataStreamController.close();
  }
}
