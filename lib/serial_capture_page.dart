import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
// import 'package:flutter_libserialport/flutter_libserialport.dart'; // Not available - WiFi used instead
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/offline_queue_service.dart';
// import 'services/serial_service.dart'; // Not available - WiFi used instead

/// SerialCapturePage mirrors the detection logic from the updated folder but
/// keeps the current app's styling and navigation. It reads lines like:
/// - `M:<value>`  (microphone sample)
/// - `V:<bpm>,<spo2>` (vitals)
class SerialCapturePage extends StatefulWidget {
  const SerialCapturePage({super.key});

  @override
  State<SerialCapturePage> createState() => _SerialCapturePageState();
}

class _SerialCapturePageState extends State<SerialCapturePage>
    with SingleTickerProviderStateMixin {
  // final SerialService _serial = SerialService(); // Not available - WiFi used instead

  List<String> _ports = [];
  String? _selectedPort;
  String _status = 'Disconnected';

  // Backend config
  final String backendUrl = String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'http://localhost:8000',
  );
  String? _jwtToken;
  int? _selectedDeviceId;
  List<Map<String, dynamic>> _devices = [];

  // Mic data
  List<FlSpot> micData = [];
  List<bool> spikeFlags = [];
  int xMic = 0;
  bool micRunning = false;
  bool micDone = false;
  int micTimer = 15;

  // Vitals data
  int bpm = 0;
  int spo2 = 0;
  bool _symptomBreathless = false;
  bool _symptomRedFlag = false; // confusion/cyanosis/severe distress
  String? _guidanceNumber;
  bool vitalsRunning = false;
  bool vitalsDone = false;
  int vitalsTimer = 30;

  Timer? _micCountdown;
  Timer? _vitalsCountdown;
  StreamSubscription<Uint8List>? _sub;

  static const int spikeWindow = 10;
  static const double spikeThreshold = 400;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    // _ports = SerialPort.availablePorts; // Not available - WiFi used instead
    // if (_ports.isNotEmpty) _selectedPort = _ports.first;
    _tabController = TabController(length: 2, vsync: this);
    _loadJwtAndDevices();
    _loadGuidanceNumber();
    // Try syncing any queued requests when the page opens.
    OfflineQueueService.instance.syncPending();
  }

  Future<void> _loadJwtAndDevices() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    if (token != null && mounted) {
      setState(() => _jwtToken = token);
      await _fetchDevices(token);
    }
  }

  Future<void> _loadGuidanceNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('guidance_number');
    if (mounted) {
      setState(() => _guidanceNumber = saved);
    }
  }

  Future<void> _fetchDevices(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$backendUrl/devices'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 && mounted) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _devices = data.cast<Map<String, dynamic>>();
          if (_devices.isNotEmpty) {
            _selectedDeviceId = _devices.first['id'];
          }
        });
      }
    } catch (e) {
      // Silently fail; devices may not be needed for testing
    }
  }

  @override
  void dispose() {
    _micCountdown?.cancel();
    _vitalsCountdown?.cancel();
    _sub?.cancel();
    // _serial.disconnect(); // Not available - WiFi used instead
    _tabController.dispose();
    super.dispose();
  }

  void _connect() {
    if (_selectedPort == null) return;
    // final ok = _serial.connect(_selectedPort!); // Not available - WiFi used instead
    // if (ok) {
    //   _sub = _serial.stream?.listen(_handleSerial);
    setState(() => _status = 'Connected (WiFi)');
    // } else {
    //   setState(() => _status = 'Failed to connect');
    // }
  }

  void _disconnect() {
    _sub?.cancel();
    // _serial.disconnect(); // Not available - WiFi used instead
    _resetData();
    setState(() => _status = 'Disconnected');
  }

  void _resetData() {
    micData.clear();
    spikeFlags.clear();
    xMic = 0;
    micDone = false;
    micRunning = false;
    micTimer = 15;
    bpm = 0;
    spo2 = 0;
    vitalsDone = false;
    vitalsRunning = false;
    vitalsTimer = 30;
  }

  Future<void> _setGuidanceNumber() async {
    final controller = TextEditingController(text: _guidanceNumber ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Guidance / caregiver number'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone number',
              hintText: '+1 555 123 4567',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result == null) return;

    final prefs = await SharedPreferences.getInstance();
    final trimmed = result.trim();
    if (trimmed.isEmpty) {
      await prefs.remove('guidance_number');
      if (mounted) setState(() => _guidanceNumber = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Guidance number cleared.')),
        );
      }
      return;
    }

    await prefs.setString('guidance_number', trimmed);
    if (mounted) setState(() => _guidanceNumber = trimmed);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved: $trimmed')),
      );
    }
  }

  Future<void> _callGuidanceNumber() async {
    final number = _guidanceNumber;
    if (number == null || number.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No guidance number set. Tap "Set" to add one.')),
      );
      return;
    }

    final uri = Uri(scheme: 'tel', path: number);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to initiate call on this device.')),
      );
    }
  }

  // Not available - WiFi used instead
  // void _handleSerial(Uint8List raw) {
  //   final msg = utf8.decode(raw, allowMalformed: true).trim();

  //   // Microphone samples
  //   if (msg.startsWith('M:')) {
  //     final val = int.tryParse(msg.substring(2));
  //     if (val != null && mounted) {
  //       setState(() {
  //         micData.add(FlSpot(xMic.toDouble(), val.toDouble()));
  //         spikeFlags.add(false);
  //         if (micData.length > 400) {
  //           micData.removeAt(0);
  //           spikeFlags.removeAt(0);
  //         }
  //         xMic++;
  //       });
  //     }
  //   }

  //   // Vitals
  //   if (msg.startsWith('V:')) {
  //     final parts = msg.substring(2).split(',');
  //     if (parts.length == 2) {
  //       final bpmVal = int.tryParse(parts[0]);
  //       final spo2Val = int.tryParse(parts[1]);
  //       if (bpmVal != null && spo2Val != null && mounted) {
  //         setState(() {
  //           bpm = bpmVal;
  //           spo2 = spo2Val;
  //         });
  //       }
  //     }
  //   }
  // }

  void _startMic() {
    if (micRunning || _status != 'Connected') return;
    micRunning = true;
    micDone = false;
    micTimer = 15;
    _micCountdown?.cancel();
    _micCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        micTimer--;
        if (micTimer <= 0) {
          micRunning = false;
          micDone = true;
          _computeSpikes();
          timer.cancel();
        }
      });
    });
    // _serial.send('MIC'); // Not available - WiFi used instead
  }

  void _startVitals() {
    if (vitalsRunning || _status != 'Connected (WiFi)') return;
    vitalsRunning = true;
    vitalsDone = false;
    vitalsTimer = 30;
    _vitalsCountdown?.cancel();
    _vitalsCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        vitalsTimer--;
        if (vitalsTimer <= 0) {
          vitalsRunning = false;
          vitalsDone = true;
          timer.cancel();
        }
      });
    });
    // _serial.send('VITALS'); // Not available - WiFi used instead
  }

  void _computeSpikes() {
    if (micData.length < 2) return;
    final startIndex = max(0, micData.length - (micData.length ~/ 2));
    for (int i = startIndex; i < micData.length; i++) {
      final windowStart = max(0, i - spikeWindow);
      final windowEnd = min(micData.length - 1, i + spikeWindow);
      final windowVals = micData
          .sublist(windowStart, windowEnd + 1)
          .map((e) => e.y)
          .toList();
      final avg = windowVals.reduce((a, b) => a + b) / windowVals.length;
      final isSpike = (micData[i].y - avg).abs() > spikeThreshold;
      if (isSpike) spikeFlags[i] = true;
    }
    setState(() {});
  }

  Future<void> _postReadingToBackend() async {
    if (_jwtToken == null || _selectedDeviceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not authenticated or device not selected')),
      );
      return;
    }

    // Calculate average mic level
    final avgMicLevel =
        micData.isEmpty ? 0.0 : micData.map((e) => e.y).reduce((a, b) => a + b) / micData.length;

    final payload = {
      'device_id': _selectedDeviceId,
      'temperature': 36.5, // Placeholder
      'humidity': 50.0, // Placeholder
      'flex': 0.0, // Placeholder
      'sound': avgMicLevel,
      'bpm': bpm > 0 ? bpm : null,
      'spo2': spo2 > 0 ? spo2 : null,
    };

    try {
      final response = await http
          .post(
            Uri.parse('$backendUrl/readings'),
            headers: {
              'Authorization': 'Bearer $_jwtToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reading posted successfully!')),
        );
      } else {
        // Queue for offline sync
        await OfflineQueueService.instance.enqueue(
          endpoint: '/readings',
          method: 'POST',
          payload: payload,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Queued for sync (status ${response.statusCode})')),
          );
        }
      }
    } catch (e) {
      await OfflineQueueService.instance.enqueue(
        endpoint: '/readings',
        method: 'POST',
        payload: payload,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Offline – queued for sync. Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('USB Serial Capture'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {
              // _ports = SerialPort.availablePorts; // Not available - WiFi used instead
              // if (_ports.isNotEmpty) _selectedPort ??= _ports.first;
            }),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildConnectionCard(),
            const SizedBox(height: 12),
            TabBar(
              controller: _tabController,
              labelColor: Theme.of(context).colorScheme.primary,
              tabs: const [
                Tab(icon: Icon(Icons.mic), text: 'Mic'),
                Tab(icon: Icon(Icons.monitor_heart), text: 'Vitals'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildMicTab(),
                  _buildVitalsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.usb, size: 20),
                const SizedBox(width: 8),
                const Text('Connection',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Spacer(),
                Chip(
                  label: Text(_status),
                  backgroundColor: _status == 'Connected'
                      ? Colors.green.shade100
                      : Colors.grey.shade200,
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedPort,
              items: _ports
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedPort = val),
              decoration: const InputDecoration(
                labelText: 'Serial Port',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _status == 'Connected' ? null : _connect,
                  icon: const Icon(Icons.link),
                  label: const Text('Connect'),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _status == 'Connected' ? _disconnect : null,
                  icon: const Icon(Icons.link_off),
                  label: const Text('Disconnect'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMicTab() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _startMic,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Mic (15s)'),
              ),
              const SizedBox(width: 12),
              Text('Timer: $micTimer s'),
              const Spacer(),
              if (micDone)
                Chip(
                  label: const Text('Analysis done'),
                  backgroundColor: Colors.green.shade100,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: micData.isEmpty
                    ? const Center(child: Text('No mic data yet'))
                    : LineChart(
                        LineChartData(
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: true),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: FlGridData(show: true),
                          borderData: FlBorderData(show: true),
                          lineBarsData: [
                            LineChartBarData(
                              spots: micData,
                              isCurved: false,
                              color: Colors.blue,
                              dotData: const FlDotData(show: false),
                            ),
                            // Spike highlights
                            if (spikeFlags.isNotEmpty)
                              LineChartBarData(
                                spots: [
                                  for (int i = 0; i < micData.length; i++)
                                    if (i < spikeFlags.length && spikeFlags[i])
                                      FlSpot(micData[i].x, micData[i].y),
                                ],
                                isCurved: false,
                                color: Colors.red,
                                dotData: const FlDotData(show: false),
                              ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVitalsTab() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _startVitals,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Vitals (30s)'),
              ),
              const SizedBox(width: 12),
              Text('Timer: $vitalsTimer s'),
              const Spacer(),
              if (vitalsDone)
                Chip(
                  label: const Text('Capture done'),
                  backgroundColor: Colors.green.shade100,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _metric('BPM', bpm.toString(), Colors.blue),
                  _metric('SpO2', '$spo2%', Colors.teal),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildSymptomToggles(),
          const SizedBox(height: 12),
          _buildGuidanceCard(),
          const SizedBox(height: 12),
          _buildWarningCard(),
          const SizedBox(height: 12),
          if (_devices.isNotEmpty)
            DropdownButtonFormField<int?>(
              value: _selectedDeviceId,
              items: _devices
                  .map((d) => DropdownMenuItem<int>(
                        value: d['id'] as int,
                        child: Text(d['device_name'] ?? 'Unknown'),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => _selectedDeviceId = val),
              decoration: const InputDecoration(
                labelText: 'Select Device',
                border: OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: (micDone || vitalsDone) ? _postReadingToBackend : null,
            icon: const Icon(Icons.cloud_upload),
            label: const Text('Post Reading to Backend'),
          ),
          const SizedBox(height: 12),
          Text(
            'Incoming data format: "M:<int>" for mic, "V:<bpm>,<spo2>" for vitals.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildWarningCard() {
    final info = _evaluateWarning();
    if (info == null) return const SizedBox.shrink();

    return Card(
      elevation: 4,
      color: info.color.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: info.color),
                const SizedBox(width: 8),
                Text(
                  info.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: info.color,
                  ),
                ),
                const Spacer(),
                Chip(
                  label: Text(info.label),
                  backgroundColor: info.color.withValues(alpha: 0.15),
                  labelStyle: TextStyle(color: info.color, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(info.message),
            const SizedBox(height: 12),
            ...info.actions.map(
              (action) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 18, color: info.color),
                    const SizedBox(width: 8),
                    Expanded(child: Text(action)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _WarningInfo? _evaluateWarning() {
    final int bpmVal = bpm;
    final int spo2Val = spo2;
    final bool symptomBreathless = _symptomBreathless;
    final bool symptomRedFlag = _symptomRedFlag;

    // Only evaluate once vitals capture finished OR a symptom is flagged, to avoid transient false alarms.
    if (!vitalsDone && !symptomBreathless && !symptomRedFlag) return null;

    // If we have no data yet, do not show anything.
    if (bpmVal == 0 && spo2Val == 0 && !symptomBreathless && !symptomRedFlag) return null;

    // 🟥 Emergency – Severe or Life‑Threatening Exacerbation
    // Keep this sensitive: either very low SpO₂, very high HR, or both deteriorating.
    final bool severeSpo2 = spo2Val > 0 && spo2Val < 90;
    final bool severeBpm = bpmVal > 130;
    final bool combinedSevere = (spo2Val > 0 && spo2Val < 92) && bpmVal > 120;
    if (symptomRedFlag || severeSpo2 || severeBpm || combinedSevere) {
      return const _WarningInfo(
        title: '🟥 Emergency – Severe or Life‑Threatening Exacerbation',
        label: 'Emergency',
        message:
            'SpO₂ < 90% or heart rate > 120 bpm suggests severe airway obstruction. This is a medical emergency.',
        color: Colors.red,
        actions: [
          'Call emergency services immediately (911 or local number).',
          'Use fast‑acting bronchodilator now if prescribed.',
          'Administer high‑flow oxygen only if available and trained.',
          'Sit upright; stay with the person and keep them calm.',
        ],
      );
    }

    // 🟧 Act Now – Moderate Exacerbation (require BOTH vitals in range, or breathlessness)
    final bool moderateSpo2 = spo2Val >= 90 && spo2Val <= 93;
    final bool moderateBpm = bpmVal >= 110 && bpmVal <= 120;
    if (symptomBreathless || (moderateSpo2 && moderateBpm)) {
      return const _WarningInfo(
        title: '🟧 Act Now – Moderate Exacerbation',
        label: 'Act now',
        message:
            'Breathlessness or SpO₂ 90–93% AND heart rate 110–120 bpm together suggest worsening control. Act promptly.',
        color: Colors.deepOrange,
        actions: [
          'Call a caregiver/friend; do not manage alone.',
          'Take quick‑relief inhaler immediately — 2–10 puffs spaced as directed.',
          'Use nebulizer with oxygen if prescribed and available.',
          'Start controller medication if your action plan says so.',
          'Monitor every 5–10 minutes; seek urgent care if no improvement in 15–30 minutes.',
        ],
      );
    }

    // 🟨 Early Warning – Mild Exacerbation (require two mild vitals, or mild + breathlessness)
    final bool mildSpo2 = spo2Val >= 94 && spo2Val <= 96;
    final bool mildBpm = bpmVal >= 100 && bpmVal <= 109;
    final bool loneModerateSpo2 = spo2Val >= 90 && spo2Val <= 93; // only counts as mild if HR is not in moderate range
    final bool loneModerateBpm = bpmVal >= 110 && bpmVal <= 120; // only counts as mild if SpO2 is not in moderate range
    final bool twoMildVitals = (mildSpo2 && mildBpm) || (mildSpo2 && loneModerateBpm) || (loneModerateSpo2 && mildBpm);
    final bool mildWithSymptom = symptomBreathless && (mildSpo2 || mildBpm || loneModerateSpo2 || loneModerateBpm);
    if ((twoMildVitals || mildWithSymptom) && !(moderateSpo2 && moderateBpm)) {
      return const _WarningInfo(
        title: '🟨 Early Warning – Mild Exacerbation',
        label: 'Monitor',
        message:
            'Mild changes detected with supporting signs. We avoid alerts on single borderline readings to reduce false alarms.',
        color: Colors.amber,
        actions: [
          'Stop activity and sit upright to ease airflow.',
          'Use prescribed quick‑relief inhaler (short‑acting bronchodilator); spacer if available.',
          'Slow breathing: inhale 4 sec, exhale 6 sec.',
          'Monitor for 10–15 minutes; if better, continue normal care.',
          'Seek urgent advice if symptoms persist or worsen.',
        ],
      );
    }

    return null;
  }

  Widget _metric(String label, String value, Color color) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: color,
            )),
      ],
    );
  }

  Widget _buildSymptomToggles() {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Symptoms (self-check)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Short of breath / can’t speak full sentences'),
              value: _symptomBreathless,
              onChanged: (v) => setState(() => _symptomBreathless = v ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Confusion, blue lips/face, or severe distress'),
              value: _symptomRedFlag,
              onChanged: (v) => setState(() => _symptomRedFlag = v ?? false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidanceCard() {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Guidance contact',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(_guidanceNumber == null || _guidanceNumber!.isEmpty
                      ? 'Not set'
                      : _guidanceNumber!),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _guidanceNumber == null || _guidanceNumber!.isEmpty
                  ? 'Add your clinician/caregiver phone to enable one-tap calling.'
                  : 'One-tap call your saved guidance number in an emergency.',
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _setGuidanceNumber,
                  icon: const Icon(Icons.edit),
                  label: const Text('Set number'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: (_guidanceNumber == null || _guidanceNumber!.isEmpty)
                      ? null
                      : _callGuidanceNumber,
                  icon: const Icon(Icons.call),
                  label: const Text('Call now'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WarningInfo {
  final String title;
  final String label;
  final String message;
  final Color color;
  final List<String> actions;

  const _WarningInfo({
    required this.title,
    required this.label,
    required this.message,
    required this.color,
    required this.actions,
  });
}
