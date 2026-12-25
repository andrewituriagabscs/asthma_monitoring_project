import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database_helper.dart';
import 'services/wifi_service.dart';

class MonitorPage extends StatefulWidget {
  const MonitorPage({super.key});

  @override
  State<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends State<MonitorPage> {
  final _wifiService = WiFiService();
  late Timer _reconnectTimer;
  bool _loading = false;
  String? _error;
  DateTime? _lastUpdated;
  String? _connectedDevice;

  Map<String, dynamic> sensorData = {
    'bpm': 0,
    'spo2': 0,
    'sound': 0,
  };

  @override
  void initState() {
    super.initState();
    _initializeConnection();
  }

  Future<void> _initializeConnection() async {
    final prefs = await SharedPreferences.getInstance();
    final esp32Ip = prefs.getString('esp32_ip');
    final esp32Port = int.tryParse(prefs.getString('esp32_port') ?? '5000') ?? 5000;

    if (esp32Ip == null || esp32Ip.isEmpty) {
      if (mounted) {
        setState(() => _error = 'ESP32 not connected. Go to settings to connect.');
      }
      return;
    }

    await _connectToESP32(esp32Ip, esp32Port);
  }

  Future<void> _connectToESP32(String ip, int port) async {
    setState(() => _loading = true);

    final connected = await _wifiService.connect(host: ip, port: port);

    if (connected && mounted) {
      setState(() {
        _error = null;
        _connectedDevice = '$ip:$port';
        _loading = false;
      });

      // Listen to WiFi data stream
      _wifiService.dataStream.listen(
        (data) {
          if (mounted) {
            setState(() {
              sensorData = {
                'bpm': data['bpm'] ?? 0,
                'spo2': data['spo2'] ?? 0,
                'sound': data['sound'] ?? 0.0,
              };
              _lastUpdated = DateTime.now();
            });
            // Persist reading
            _persistReading(data);
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() => _error = 'Connection error: $error');
          }
        },
      );
    } else if (mounted) {
      setState(() {
        _error = 'Failed to connect to ESP32 at $ip:$port';
        _loading = false;
      });
      // Try to reconnect after 10 seconds
      _reconnectTimer = Timer(const Duration(seconds: 10), () {
        if (mounted) _connectToESP32(ip, port);
      });
    }
  }

  @override
  void dispose() {
    _wifiService.disconnect();
    _reconnectTimer.cancel();
    super.dispose();
  }

  void _refreshConnection() {
    _initializeConnection();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asthma Monitor Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Reconnect',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : () => _refreshConnection(),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primary.withOpacity(0.06),
              colorScheme.secondary.withOpacity(0.06),
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxPanelWidth = 860.0;
              final panelPadding = constraints.maxWidth < 500 ? 12.0 : 20.0;
              final isWide = (constraints.maxWidth - panelPadding * 2) > 640;
              final gridCount = isWide ? 2 : 1;

              return Align(
                alignment: Alignment.topCenter,
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(vertical: 24, horizontal: panelPadding),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxPanelWidth),
                      child: Card(
                        elevation: 8,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_loading) const LinearProgressIndicator(minHeight: 2),
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Row(
                                children: [
                                  const Icon(Icons.dashboard_customize, size: 22),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Real-time Metrics',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Reconnect',
                                    icon: const Icon(Icons.refresh),
                                    onPressed: _loading ? null : () => _refreshConnection(),
                                  ),
                                ],
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(
                                children: [
                                  _StatusChip(
                                    icon: _error == null ? Icons.cloud_done : Icons.cloud_off,
                                    label: _error == null ? 'Connected' : 'Offline',
                                    color: _error == null ? Colors.green : Colors.red,
                                  ),
                                  const SizedBox(width: 12),
                                  _StatusChip(
                                    icon: Icons.schedule,
                                    label: _lastUpdated == null
                                        ? 'Never updated'
                                        : 'Updated: ${_formatTime(_lastUpdated!)}',
                                    color: Colors.blue,
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: _loading ? null : () => _refreshConnection(),
                                    icon: const Icon(Icons.sync),
                                    label: const Text('Reconnect'),
                                  ),
                                ],
                              ),
                            ),

                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                                child: MaterialBanner(
                                  content: Text(_error!),
                                  leading: const Icon(Icons.error_outline),
                                  actions: [
                                    TextButton(onPressed: () => _refreshConnection(), child: const Text('Retry')),
                                    TextButton(onPressed: () => setState(() => _error = null), child: const Text('Dismiss')),
                                  ],
                                ),
                              ),

                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: gridCount,
                                childAspectRatio: isWide ? 2.2 : 1.9,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                children: [
                                  _SensorCard(
                                    title: 'Heart Rate',
                                    value: '${sensorData['bpm']} BPM',
                                    icon: Icons.favorite,
                                    color: Colors.red,
                                  ),
                                  _SensorCard(
                                    title: 'SpO₂',
                                    value: '${sensorData['spo2']} %',
                                    icon: Icons.air,
                                    color: Colors.blue,
                                  ),
                                  _SensorCard(
                                    title: 'Sound Level',
                                    value: '${sensorData['sound'].toStringAsFixed(1)}',
                                    icon: Icons.graphic_eq,
                                    color: Colors.orange,
                                  ),
                                  if (_connectedDevice != null)
                                    _SensorCard(
                                      title: 'Device',
                                      value: _connectedDevice!,
                                      icon: Icons.cloud_done,
                                      color: Colors.green,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }

  Future<void> _persistReading(Map<String, dynamic> data) async {
    try {
      await DatabaseHelper.instance.insertReading(
        temperature: _toDouble(data['bpm']),  // Store BPM as temperature field
        humidity: _toDouble(data['spo2']),    // Store SpO2 as humidity field
        flex: 0,
        sound: _toDouble(data['sound']),
        timestamp: DateTime.now(),
      );
    } catch (e) {
      debugPrint('DB save failed: $e');
    }
  }

  double _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }
}

class _SensorCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SensorCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(12),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface,
                    ),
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

class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
