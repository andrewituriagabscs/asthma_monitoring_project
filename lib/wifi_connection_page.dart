import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/wifi_service.dart';
import 'services/esp32_discovery_service.dart';

class WiFiConnectionPage extends StatefulWidget {
  const WiFiConnectionPage({super.key});

  @override
  State<WiFiConnectionPage> createState() => _WiFiConnectionPageState();
}

class _WiFiConnectionPageState extends State<WiFiConnectionPage> {
  final _ipController = TextEditingController();
  final _portController = TextEditingController(text: '5000');
  final _deviceNameController = TextEditingController();

  List<ESP32Device> _discoveredDevices = [];
  bool _isScanning = false;
  bool _isConnecting = false;
  String? _connectionStatus;
  String? _scanStatus;

  final _wifiService = WiFiService();
  final _discoveryService = ESP32DiscoveryService();

  @override
  void initState() {
    super.initState();
    _loadSavedDevice();
  }

  Future<void> _loadSavedDevice() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIp = prefs.getString('esp32_ip') ?? '';
    final savedPort = prefs.getString('esp32_port') ?? '5000';
    final savedName = prefs.getString('esp32_name') ?? 'My ESP32';

    setState(() {
      _ipController.text = savedIp;
      _portController.text = savedPort;
      _deviceNameController.text = savedName;
    });
  }

  Future<void> _scanNetwork() async {
    setState(() {
      _isScanning = true;
      _scanStatus = 'Scanning for ESP32 devices...';
    });

    final devices = await _discoveryService.scanNetwork(
      onProgress: (progress) {
        setState(() => _scanStatus = progress);
      },
    );

    setState(() {
      _discoveredDevices = devices;
      _isScanning = false;
      if (devices.isEmpty) {
        _scanStatus = 'No ESP32 devices found. Enter IP manually.';
      } else {
        _scanStatus = 'Found ${devices.length} device(s)';
      }
    });
  }

  Future<void> _connectToDevice() async {
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text) ?? 5000;
    final name = _deviceNameController.text.trim();

    if (ip.isEmpty) {
      _showError('Please enter an IP address');
      return;
    }

    setState(() {
      _isConnecting = true;
      _connectionStatus = 'Connecting to $ip:$port...';
    });

    final connected = await _wifiService.connect(host: ip, port: port);

    if (connected && mounted) {
      // Save device info
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('esp32_ip', ip);
      await prefs.setString('esp32_port', port.toString());
      await prefs.setString('esp32_name', name.isNotEmpty ? name : 'ESP32 at $ip');
      await prefs.setBool('use_wifi', true);

      setState(() => _connectionStatus = 'Connected successfully!');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connected to ESP32 at $ip')),
        );
        Navigator.pop(context, true);
      }
    } else {
      setState(() => _connectionStatus = 'Connection failed');
      _showError('Could not connect to $ip:$port. Check the IP address and port.');
    }

    setState(() => _isConnecting = false);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    _deviceNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Connect to ESP32'),
        backgroundColor: Colors.blue.shade600,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Connection Status
            if (_connectionStatus != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: _connectionStatus == 'Connected successfully!'
                      ? Colors.green.shade100
                      : Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _connectionStatus == 'Connected successfully!'
                        ? Colors.green
                        : Colors.blue,
                  ),
                ),
                child: Text(
                  _connectionStatus!,
                  style: TextStyle(
                    color: _connectionStatus == 'Connected successfully!'
                        ? Colors.green.shade700
                        : Colors.blue.shade700,
                  ),
                ),
              ),

            // Auto-Scan Button
            ElevatedButton.icon(
              onPressed: _isScanning ? null : _scanNetwork,
              icon: const Icon(Icons.wifi_find),
              label: const Text('Auto-Scan for ESP32'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: Colors.blue.shade600,
              ),
            ),

            if (_isScanning)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 8),
                    Text(_scanStatus ?? 'Scanning...'),
                  ],
                ),
              ),

            // Discovered Devices
            if (_discoveredDevices.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'Discovered Devices:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ..._discoveredDevices.map((device) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _ipController.text = device.ipAddress;
                      _portController.text = device.port.toString();
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade100,
                    foregroundColor: Colors.green.shade700,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(device.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('${device.ipAddress}:${device.port}', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              )),
              const SizedBox(height: 20),
              const Divider(),
            ],

            const SizedBox(height: 20),
            const Text(
              'Or Enter Manually:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Device Name
            TextField(
              controller: _deviceNameController,
              decoration: InputDecoration(
                labelText: 'Device Name (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.label),
              ),
            ),
            const SizedBox(height: 12),

            // IP Address
            TextField(
              controller: _ipController,
              decoration: InputDecoration(
                labelText: 'ESP32 IP Address',
                hintText: '192.168.1.100',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.router),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),

            // Port
            TextField(
              controller: _portController,
              decoration: InputDecoration(
                labelText: 'Port',
                hintText: '5000',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.merge_type),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),

            // Connect Button
            ElevatedButton.icon(
              onPressed: _isConnecting ? null : _connectToDevice,
              icon: const Icon(Icons.cloud_done),
              label: const Text('Connect to ESP32'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.green.shade600,
                disabledBackgroundColor: Colors.grey,
              ),
            ),

            if (_isConnecting)
              const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),

            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Connection Tips:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Make sure ESP32 is powered and connected to WiFi\n'
                    '• ESP32 should be on the same network as this device\n'
                    '• Check ESP32 Serial Monitor for its IP address\n'
                    '• Default port is usually 5000',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
