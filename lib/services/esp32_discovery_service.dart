import 'dart:async';
import 'dart:io';

class ESP32Device {
  final String ipAddress;
  final int port;
  final String name;
  late DateTime discoveredAt;

  ESP32Device({
    required this.ipAddress,
    this.port = 5000,
    required this.name,
  }) {
    discoveredAt = DateTime.now();
  }

  Map<String, dynamic> toMap() => {
    'ipAddress': ipAddress,
    'port': port,
    'name': name,
    'discoveredAt': discoveredAt.toIso8601String(),
  };

  factory ESP32Device.fromMap(Map<String, dynamic> map) {
    return ESP32Device(
      ipAddress: map['ipAddress'] as String,
      port: map['port'] as int? ?? 5000,
      name: map['name'] as String? ?? 'ESP32 Device',
    );
  }
}

class ESP32DiscoveryService {
  static final ESP32DiscoveryService _instance = ESP32DiscoveryService._internal();

  factory ESP32DiscoveryService() {
    return _instance;
  }

  ESP32DiscoveryService._internal();

  final _discoveryController = StreamController<List<ESP32Device>>.broadcast();

  Stream<List<ESP32Device>> get discoveryStream => _discoveryController.stream;

  List<ESP32Device> _discoveredDevices = [];

  /// Scan local network for ESP32 devices
  /// Checks common IP ranges based on device's local IP
  Future<List<ESP32Device>> scanNetwork({
    Duration timeout = const Duration(seconds: 30),
    void Function(String)? onProgress,
  }) async {
    _discoveredDevices.clear();

    try {
      // Get local IP to determine network range
      final localIp = await _getLocalIp();
      if (localIp == null) {
        onProgress?.call('Could not determine local IP');
        return [];
      }

      final networkPrefix = _getNetworkPrefix(localIp);
      onProgress?.call('Scanning network: $networkPrefix.1-254');

      // Scan IPs in the network
      final tasks = <Future<ESP32Device?>>[];
      for (int i = 1; i <= 254; i++) {
        final ip = '$networkPrefix.$i';
        tasks.add(_checkDevice(ip, onProgress: onProgress));
      }

      final results = await Future.wait(tasks, eagerError: false);
      
      for (final device in results) {
        if (device != null) {
          _discoveredDevices.add(device);
          _discoveryController.add(_discoveredDevices);
        }
      }

      onProgress?.call('Scan complete. Found ${_discoveredDevices.length} device(s)');
      return _discoveredDevices;
    } catch (e) {
      onProgress?.call('Scan error: $e');
      return [];
    }
  }

  /// Check if a single device is an ESP32
  Future<ESP32Device?> _checkDevice(
    String ip, {
    int port = 5000,
    Duration timeout = const Duration(seconds: 2),
    void Function(String)? onProgress,
  }) async {
    try {
      final socket = await Socket.connect(
        ip,
        port,
        timeout: timeout,
      ).timeout(timeout);

      // Try to read identification data
      final response = StringBuffer();
      final subscription = socket.listen(
        (data) => response.write(String.fromCharCodes(data)),
        onError: (_) {},
      );

      // Send a test command to get device info
      socket.write('INFO\n');
      await socket.flush();

      // Wait a bit for response
      await Future.delayed(Duration(milliseconds: 500));

      socket.close();
      await subscription.cancel();

      onProgress?.call('Found device at $ip');
      
      return ESP32Device(
        ipAddress: ip,
        port: port,
        name: 'ESP32 at $ip',
      );
    } catch (e) {
      // Device not found or not responsive
      return null;
    }
  }

  /// Verify a specific device is online
  Future<bool> verifyDevice(String ipAddress, {int port = 5000}) async {
    try {
      final socket = await Socket.connect(
        ipAddress,
        port,
        timeout: const Duration(seconds: 5),
      );
      socket.close();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get local IP address
  Future<String?> _getLocalIp() async {
    try {
      for (var interface in await NetworkInterface.list()) {
        for (var addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 &&
              !addr.isLoopback &&
              addr.address.startsWith('192.168.') ||
              addr.address.startsWith('10.')) {
            return addr.address;
          }
        }
      }
    } catch (e) {
      print('Error getting local IP: $e');
    }
    return null;
  }

  /// Get network prefix from local IP (e.g., "192.168.1" from "192.168.1.100")
  String _getNetworkPrefix(String ip) {
    final parts = ip.split('.');
    if (parts.length == 4) {
      return '${parts[0]}.${parts[1]}.${parts[2]}';
    }
    return '192.168.1'; // Fallback
  }

  /// Get discovered devices
  List<ESP32Device> get discoveredDevices => _discoveredDevices;

  void dispose() {
    _discoveryController.close();
  }
}
