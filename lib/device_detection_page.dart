import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/local_data_service.dart';
import 'models/sensor_reading.dart';

class DeviceDetectionPage extends StatefulWidget {
  const DeviceDetectionPage({super.key});

  @override
  State<DeviceDetectionPage> createState() => _DeviceDetectionPageState();
}

class _DeviceDetectionPageState extends State<DeviceDetectionPage>
    with SingleTickerProviderStateMixin {
  SerialPort? _port;
  String _status = "Disconnected";
  final LocalDataService _dataService = LocalDataService();
  SerialPortReader? _reader;

  List<String> _ports = [];
  String? _selectedPort;

  // ---- MIC DATA ----
  List<FlSpot> micData = [];
  List<bool> spikeFlags = [];
  int xMic = 0;
  bool micDone = false;
  int micTimer = 15; // timer for collection
  static const int detectionStart = 5;
  static const int maxMicSamples = 200;

  // ---- VITALS DATA ----
  int bpm = 0;
  int spo2 = 0;
  bool vitalsDone = false;
  int vitalsTimer = 30;

  late TabController _tabController;

  Timer? _micCountdown;
  Timer? _vitalsCountdown;

  bool micRunning = false;
  bool vitalsRunning = false;

  static const int spikeWindow = 10;
  static const double spikeThreshold = 400;

  @override
  void initState() {
    super.initState();
    _ports = SerialPort.availablePorts;
    if (_ports.isNotEmpty) _selectedPort = _ports.first;
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _reader?.close();
    _port?.close();
    _tabController.dispose();
    _micCountdown?.cancel();
    _vitalsCountdown?.cancel();
    super.dispose();
  }

  void _connect() {
    if (_selectedPort == null) return;
    _port = SerialPort(_selectedPort!);
    _port!.openReadWrite();
    _port!.config.baudRate = 115200;
    _listenSerial();
    if (mounted) {
      setState(() {
        _status = "Connected";
      });
    }
  }

  void _disconnect() {
    _reader?.close();
    _port?.close();
    _port = null;
    _reader = null;
    if (mounted) {
      setState(() {
        _status = "Disconnected";
        _resetData();
      });
    }
  }

  void _resetData() {
    micData.clear();
    spikeFlags.clear();
    xMic = 0;
    micDone = false;
    micTimer = 15;
    bpm = 0;
    spo2 = 0;
    vitalsDone = false;
    vitalsTimer = 30;
  }

  Future<void> _listenSerial() async {
    try {
      _reader = SerialPortReader(_port!);
      await for (final data in _reader!.stream) {
        if (!mounted) break;
        
        final msg = utf8.decode(data, allowMalformed: true).trim();

        // Microphone data
        if (msg.startsWith("M:")) {
          final val = int.tryParse(msg.substring(2));
          if (val != null && mounted) {
            if (micData.length >= maxMicSamples) {
              micData.removeAt(0);
              spikeFlags.removeAt(0);
            }
            setState(() {
              micData.add(FlSpot(xMic.toDouble(), val.toDouble()));
              spikeFlags.add(false);
              xMic++;
            });
          }
        }

        // Vitals data
        if (msg.startsWith("V:")) {
          final parts = msg.substring(2).split(",");
          if (parts.length == 2 && mounted) {
            final bpmVal = int.tryParse(parts[0]);
            final spo2Val = int.tryParse(parts[1]);
            if (bpmVal != null && spo2Val != null) {
              setState(() {
                bpm = bpmVal;
                spo2 = spo2Val;
              });
            }
          }
        }
      }
    } catch (e) {
      print('⚠️ [DEVICE DETECTION] Serial stream error: $e');
    } finally {
      _reader?.close();
    }
  }

  void startCollection(String type) {
    if (_port == null) return;

    if (type == "MIC") {
      if (micRunning) return;

      micRunning = true;
      micDone = false;
      micTimer = 15;
      _micCountdown?.cancel();
      _micCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          micTimer--;
          if (micTimer <= 0) {
            micDone = true;
            micRunning = false;
            _computeSpikes();
            timer.cancel();
          }
        });
      });
    }

    if (type == "VITALS") {
      if (vitalsRunning) return;

      vitalsRunning = true;
      vitalsDone = false;
      vitalsTimer = 30;
      _vitalsCountdown?.cancel();

      _vitalsCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          vitalsTimer--;
          if (vitalsTimer <= 0) {
            vitalsDone = true;
            vitalsRunning = false;
            timer.cancel();
          }
        });
      });
    }

    _port?.write(Uint8List.fromList(type.codeUnits));
  }

  void _computeSpikes() {
    if (micData.length < 2) return;

    int startIndex = ((detectionStart / max(micTimer, 1)) * micData.length)
        .toInt()
        .clamp(1, micData.length - 1);

    for (int i = startIndex; i < micData.length; i++) {
      double diff = (micData[i].y - micData[i - 1].y).abs();
      if (diff.isFinite && diff > spikeThreshold) {
        for (int j = i; j < i + spikeWindow && j < spikeFlags.length; j++) {
          spikeFlags[j] = true;
        }
      }
    }
  }

  String getBreathingLevel() {
    if (micData.isEmpty) return "Unknown";
    int spikeCount = spikeFlags.where((e) => e).length;
    if (spikeCount >= 50) return "Severe";
    if (spikeCount >= 20) return "Moderate";
    if (spikeCount >= 1) return "Mild";
    return "Normal";
  }

  String getOverallLevel() {
    if (!micDone || !vitalsDone) return "Pending";
    String breathing = getBreathingLevel();
    int level = 1;
    if (bpm < 60 || bpm > 100 || spo2 < 90 || breathing == "Severe") {
      level = 3;
    } else if (bpm < 70 || bpm > 90 || spo2 < 95 || breathing == "Moderate") {
      level = 2;
    }
    return "Level $level";
  }

  String getRecommendation(String overallLevel) {
    if (overallLevel == "Level 3") {
      return "High risk for asthma complications. Consult a doctor immediately.";
    }
    if (overallLevel == "Level 2") {
      return "Monitor symptoms closely and avoid triggers.";
    }
    return "Vitals are normal. Maintain a healthy lifestyle.";
  }

  String getBpmStatus() {
    if (bpm < 60) return "LOW";
    if (bpm > 100) return "HIGH";
    return "NORMAL";
  }

  String getSpo2Status() {
    if (spo2 < 90) return "CRITICAL";
    if (spo2 < 95) return "LOW";
    return "NORMAL";
  }

  String getBpmRecommendation() {
    if (bpm < 60) {
      return "❤️ LOW HEART RATE (Below 60 BPM)\n\n🏥 IMMEDIATE ACTIONS:\n• Rest in a comfortable position\n• Drink water to improve circulation\n• Avoid sudden movements\n• Monitor symptoms closely\n\n🥗 FOODS TO EAT:\n• Iron-rich foods (red meat, spinach, lentils)\n• Beetroot and carrot juice\n• Dark chocolate (70% cacao)\n• Nuts and seeds (almonds, cashews)\n• Whole grains and oats\n\n⛔ FOODS TO AVOID:\n• Excessive caffeine (reduces heart rate further)\n• Heavy fried foods\n• Processed foods\n• Excess salt and sugar\n\n💪 LIFESTYLE TIPS:\n• Gentle exercise: 15-20 min walks\n• Stay hydrated throughout the day\n• Sleep 7-8 hours daily\n• Reduce stress (yoga, meditation)\n• Avoid rapid position changes\n• Eat small, frequent meals\n\n⚠️ CONTACT DOCTOR if: Dizziness persists, fainting episodes, chest pain";
    } else if (bpm > 100) {
      return "❤️ HIGH HEART RATE (Above 100 BPM)\n\n🏥 IMMEDIATE ACTIONS:\n• Sit or lie down calmly\n• Practice deep breathing (4-7-8 technique)\n• Relax shoulders and neck\n• Reduce physical activity\n• Avoid stressful situations\n\n🥗 FOODS TO EAT:\n• Magnesium-rich foods (spinach, pumpkin seeds)\n• Omega-3 fatty acids (salmon, sardines)\n• Potassium sources (bananas, sweet potatoes)\n• Green tea (calming, antioxidants)\n• Dark leafy greens\n• Blueberries and cherries\n\n⛔ FOODS TO AVOID:\n• Caffeine (coffee, tea, energy drinks)\n• Spicy foods\n• Excess sodium\n• Sugary drinks\n• Alcohol\n• High-fat processed foods\n\n💪 LIFESTYLE TIPS:\n• Practice 10-15 min meditation daily\n• Reduce screen time before bed\n• Regular moderate exercise (walking)\n• Limit stress and anxiety triggers\n• Maintain regular sleep schedule\n• Breathing exercises 3x daily\n\n⚠️ CONTACT DOCTOR if: HR stays elevated for hours, chest pain, shortness of breath";
    }
    return "❤️ NORMAL HEART RATE (60-100 BPM)\n\n✅ MAINTAIN THIS:\n• Regular moderate exercise 30 min daily\n• Balanced, nutritious diet\n• Stay hydrated (8 glasses water/day)\n• Get 7-8 hours quality sleep\n• Manage stress effectively\n• Avoid smoking and excess alcohol";
  }

  String getSpo2Recommendation() {
    if (spo2 < 90) {
      return "🫁 CRITICAL OXYGEN LEVEL (Below 90%)\n\n🚨 EMERGENCY ACTIONS:\n• USE RESCUE INHALER IMMEDIATELY\n• Call emergency services (911)\n• Move to fresh air\n• Sit upright to ease breathing\n• Do not wait for symptoms to improve\n\n🥗 FOODS TO SUPPORT:\n• Iron-rich foods (beef, chicken, eggs)\n• Citrus fruits (vitamin C aids oxygen)\n• Ginger and garlic (anti-inflammatory)\n• Antioxidant berries\n• Fatty fish (omega-3s)\n\n⛔ AVOID:\n• Allergens and pollutants\n• Heavy, heavy meals\n• Dairy (may increase mucus)\n• Cold air exposure\n\n💪 RECOVERY TIPS:\n• Rest immediately\n• Monitor continuously\n• Keep rescue inhaler accessible\n• Breathing exercises (pursed lip breathing)\n• Humidify air (steam inhalation)\n\n🏥 HOSPITAL CARE NEEDED";
    } else if (spo2 < 95) {
      return "🫁 LOW OXYGEN LEVEL (90-94%)\n\n⚠️ ACTIONS NEEDED:\n• Use maintenance inhaler as prescribed\n• Monitor oxygen levels every 30 min\n• Limit physical activity\n• Rest in elevated position\n• Contact doctor TODAY\n• Keep rescue inhaler nearby\n\n🥗 FOODS TO BOOST OXYGEN:\n• Red meat (rich iron content)\n• Spinach and kale\n• Salmon and mackerel\n• Pumpkin seeds\n• Pomegranate (improves blood flow)\n• Carrots and sweet potatoes\n• Garlic (anti-inflammatory)\n\n⛔ FOODS TO AVOID:\n• High-sodium processed foods\n• Trans fats and fried items\n• Refined sugars\n• Excess dairy\n• Spicy foods (may trigger coughing)\n\n💪 LIFESTYLE CHANGES:\n• Moderate gentle walking (10 min)\n• Breathing exercises 2x daily\n• Maintain humidity in room\n• Sleep with head elevated\n• Avoid cold air and allergens\n• Reduce salt intake\n• Stay well-hydrated\n\n📞 CONTACT DOCTOR IMMEDIATELY if worsens";
    }
    return "🫁 NORMAL OXYGEN LEVEL (≥95%)\n\n✅ KEEP IT HEALTHY:\n• Regular light exercise\n• Clean air environment\n• Balanced diet with iron\n• Stay hydrated daily\n• Avoid respiratory irritants\n• Regular health check-ups";
  }

  String getBreathingRecommendation() {
    String level = getBreathingLevel();
    if (level == "Severe") {
      return "💨 SEVERE BREATHING ISSUES\n\n🚨 URGENT ACTIONS:\n• Use rescue inhaler immediately\n• Sit upright for easier breathing\n• Call emergency services if no improvement\n• Practice slow, deep breathing\n• Seek medical attention NOW\n\n🥗 ANTI-INFLAMMATORY FOODS:\n• Turmeric and ginger tea\n• Garlic and onions\n• Leafy greens (spinach, kale)\n• Berries (blueberry, raspberry)\n• Fatty fish (salmon, mackerel)\n• Nuts and seeds\n\n❌ TRIGGER FOODS TO AVOID:\n• Processed foods\n• High-sodium items\n• Dairy (may increase mucus)\n• Sugar-rich products\n• Trans fats\n\n💪 IMMEDIATE LIFESTYLE:\n• Rest completely\n• No physical activity\n• Warm, humid environment\n• Steam inhalation 3x daily\n• Avoid cold air\n• Monitor breathing constantly";
    } else if (level == "Moderate") {
      return "💨 MODERATE BREATHING ISSUES\n\n⚠️ ACTIONS NEEDED:\n• Use maintenance inhaler as prescribed\n• Monitor breathing patterns\n• Reduce physical activity by 50%\n• Contact your doctor for guidance\n• Keep rescue inhaler available\n• Practice breathing exercises\n\n🥗 BENEFICIAL FOODS:\n• Ginger-honey water (warm)\n• Garlic soup\n• Green vegetables\n• Citrus fruits\n• Herbal teas (no caffeine)\n• Whole grains\n• Olive oil\n\n❌ AVOID:\n• Cold drinks\n• Spicy foods (may trigger cough)\n• Processed meats\n• High sugar items\n• Allergen foods\n\n💪 LIFESTYLE MODIFICATIONS:\n• Light walking (10 min max)\n• Breathing exercises 2x daily\n• Sleep with extra pillows\n• Humidify bedroom\n• Avoid triggers and pollutants\n• Reduce stress through relaxation";
    } else if (level == "Mild") {
      return "💨 MILD BREATHING ISSUES\n\n📋 MONITORING:\n• Monitor symptoms closely\n• Note trigger patterns\n• Keep rescue inhaler nearby\n• Document improvement/worsening\n• Contact doctor if worsens\n• Follow asthma action plan\n\n🥗 SUPPORTIVE FOODS:\n• Herbal teas (chamomile, turmeric)\n• Warm honey and lemon water\n• Fresh fruits and vegetables\n• Nuts for magnesium\n• Whole grain bread\n• Lean proteins\n\n❌ AVOID:\n• Known food triggers\n• Artificial additives\n• Processed foods\n• Excessive salt\n\n💪 PREVENTIVE LIFESTYLE:\n• Regular light exercise\n• Breathing exercises daily\n• Proper sleep (7-8 hours)\n• Stress management\n• Clean home environment\n• Avoid allergens\n• Maintain hydration";
    }
    return "💨 NORMAL BREATHING PATTERN\n\n✅ MAINTAIN HEALTHY BREATHING:\n• Continue regular exercise\n• Eat balanced diet\n• Avoid triggers\n• Keep living space clean\n• Stay active and healthy";
  }

  Color getButtonColor(String btn) {
    if (btn == "MIC" && !micDone) return Colors.blue;
    if (btn == "VITALS" && !vitalsDone) return Colors.red;
    return Colors.grey;
  }

  void tryAgain() {
    if (!mounted) return;
    setState(() {
      _resetData();
    });
  }

  void resetMicOnly() {
    _micCountdown?.cancel();
    setState(() {
      micData.clear();
      spikeFlags.clear();
      xMic = 0;
      micTimer = 15;
      micDone = false;
      micRunning = false;
    });
  }

  void resetVitalsOnly() {
    _vitalsCountdown?.cancel();
    setState(() {
      bpm = 0;
      spo2 = 0;
      vitalsTimer = 30;
      vitalsDone = false;
      vitalsRunning = false;
    });
  }

  Future<void> _saveToHistory() async {
    try {
      final timestamp = DateTime.now().toIso8601String();
      final overallLevel = getOverallLevel();
      
      // Get user ID
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? 'device_check_user';
      
      // 1. Save as symptom record with the results
      await _dataService.addSymptom(
        symptomType: 'device_vitals_check',
        severity: overallLevel == 'Level 3' ? 8 : overallLevel == 'Level 2' ? 5 : 2,
        description: 'Device Check - HR: $bpm BPM, SpO₂: $spo2%, Level: $overallLevel',
      );
      
      // 2. Save as sensor reading for Health Analytics aggregation
      // Calculate breathing rate from mic spikes (normalize to breaths per minute)
      int spikeCount = spikeFlags.where((e) => e).length;
      // Each spike pattern = breath, collected over ~15 seconds, convert to breaths/min
      double breathingRate = spikeCount > 0 ? (spikeCount / 15.0) * 60 : 15.0;
      breathingRate = breathingRate.clamp(8, 60); // Keep realistic range
      
      // Create sensor reading with device check data
      final sensorReading = SensorReading(
        userId: userId,
        deviceId: 'device_detection_check',
        breathingRate: breathingRate,
        spo2: spo2.toDouble(),
        heartRate: bpm.toDouble(),
        peakFlow: 400,
        coughDetected: spikeCount > 10,
        timestamp: DateTime.now(),
      );
      
      // Insert into database for analytics
      await _dataService.insertReading(sensorReading);
      
      print('✅ [DEVICE DETECTION] Sensor reading saved to database');
      print('   User ID: $userId');
      print('   Timestamp: $timestamp');
      print('   Heart Rate: $bpm BPM');
      print('   SpO₂: $spo2%');
      print('   Breathing Rate: ${breathingRate.toStringAsFixed(1)} breaths/min (from $spikeCount spikes)');
      print('   Peak Flow: 400 L/min (default)');
      print('   Cough Detected: ${spikeCount > 10}');
      print('   Overall Level: $overallLevel');
      print('✅ REMINDER: Refresh Health Analytics page to see updated daily/weekly/monthly statistics!');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Results saved to History & Health Analytics'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ [DEVICE DETECTION] Error saving to history: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveSummaryReport() async {
    try {
      final timestamp = DateTime.now().toIso8601String();
      final overallLevel = getOverallLevel();
      final breathingLevel = getBreathingLevel();
      
      // Create a comprehensive summary
      final summary = '''=== DEVICE DETECTION SUMMARY REPORT ===
Timestamp: $timestamp
Heart Rate: $bpm BPM
SpO₂ Level: $spo2%
Breathing Level: $breathingLevel
Overall Assessment: $overallLevel
Recommendation: ${getRecommendation(overallLevel)}
Microphone Samples: ${micData.length}
Detected Spikes: ${spikeFlags.where((e) => e).length}
======================================''';
      
      // Save as a note/record
      await _dataService.addSymptom(
        symptomType: 'device_summary_report',
        severity: overallLevel == 'Level 3' ? 8 : overallLevel == 'Level 2' ? 5 : 2,
        description: summary,
      );
      
      print('✅ [DEVICE DETECTION] Summary report saved');
      print(summary);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Summary report saved'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ [DEVICE DETECTION] Error saving summary: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving summary: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final overallLevel = getOverallLevel();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Device Detection & Vitals"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Microphone"),
            Tab(text: "Vitals"),
            Tab(text: "Results"),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              if (mounted) {
                setState(() {
                  _resetData();
                });
              }
            },
            tooltip: 'Refresh & Reset',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Text(
                  "Status: $_status",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _status == "Connected" ? Colors.green : Colors.red,
                  ),
                ),
                const Spacer(),
                DropdownButton<String>(
                  value: _selectedPort,
                  items: _ports
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (!mounted) return;
                    setState(() {
                      _selectedPort = v;
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () {
                    if (mounted) {
                      setState(() {
                        _ports = SerialPort.availablePorts;
                        if (_ports.isNotEmpty && !_ports.contains(_selectedPort)) {
                          _selectedPort = _ports.first;
                        }
                      });
                    }
                  },
                  tooltip: 'Refresh Ports',
                  iconSize: 20,
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _connect, child: const Text("Connect")),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _disconnect, child: const Text("Disconnect")),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Microphone Tab
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      Text(
                        micDone ? "Mic collection done" : "Mic Timer: $micTimer s",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: LineChart(
                          LineChartData(
                            minY: 0,
                            maxY: 4095,
                            titlesData: FlTitlesData(
                              show: true,
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 50,
                                  getTitlesWidget: (value, meta) {
                                    return Text("${value.toInt()}",
                                        style: const TextStyle(fontSize: 10));
                                  },
                                ),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  interval: 1000,
                                  getTitlesWidget: (value, meta) {
                                    return Text("${value.toInt()}",
                                        style: const TextStyle(fontSize: 10));
                                  },
                                ),
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: micData,
                                isCurved: true,
                                color: Colors.blue,
                                barWidth: 2,
                                dotData: FlDotData(show: false),
                              ),
                            ],
                            extraLinesData:
                                micDone ? ExtraLinesData(verticalLines: _buildSpikeWindows()) : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (15 - micTimer) / 15,
                        color: Colors.blue,
                        minHeight: 10,
                      ),
                      if (micDone)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: ElevatedButton(
                            onPressed: resetMicOnly,
                            child: const Text("Try Mic Again"),
                          ),
                        ),
                    ],
                  ),
                ),

                // Vitals Tab
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        vitalsDone ? "Vitals collection done" : "Vitals Timer: $vitalsTimer s",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Column(
                            children: [
                              SizedBox(
                                width: 120,
                                height: 120,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CircularProgressIndicator(
                                      value: bpm / 180,
                                      strokeWidth: 10,
                                      backgroundColor: Colors.grey[300],
                                      color: Colors.red,
                                    ),
                                    Center(
                                      child: Text("$bpm BPM",
                                          style: const TextStyle(
                                              fontSize: 18, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text("Heart Rate"),
                            ],
                          ),
                          Column(
                            children: [
                              SizedBox(
                                width: 120,
                                height: 120,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CircularProgressIndicator(
                                      value: spo2 / 100,
                                      strokeWidth: 10,
                                      backgroundColor: Colors.grey[300],
                                      color: Colors.blue,
                                    ),
                                    Center(
                                      child: Text("$spo2 %",
                                          style: const TextStyle(
                                              fontSize: 18, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text("SpO₂"),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (30 - vitalsTimer) / 30,
                        color: Colors.red,
                        minHeight: 10,
                      ),
                      if (vitalsDone)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: ElevatedButton(
                            onPressed: resetVitalsOnly,
                            child: const Text("Try Vitals Again"),
                          ),
                        ),
                    ],
                  ),
                ),

                // Results Tab
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: micDone && vitalsDone
                      ? SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Overall Status Card
                              Card(
                                color: _getCardColor(overallLevel),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        overallLevel,
                                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        getRecommendation(overallLevel),
                                        style: const TextStyle(fontSize: 14, color: Colors.white),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Heart Rate Card
                              _buildMetricCard(
                                icon: '❤️',
                                title: 'Heart Rate',
                                value: '$bpm BPM',
                                status: getBpmStatus(),
                                recommendation: getBpmRecommendation(),
                              ),
                              const SizedBox(height: 12),

                              // SpO2 Card
                              _buildMetricCard(
                                icon: '🫁',
                                title: 'Oxygen Level (SpO₂)',
                                value: '$spo2 %',
                                status: getSpo2Status(),
                                recommendation: getSpo2Recommendation(),
                              ),
                              const SizedBox(height: 12),

                              // Breathing Card
                              _buildMetricCard(
                                icon: '💨',
                                title: 'Breathing Pattern',
                                value: getBreathingLevel(),
                                status: getBreathingLevel(),
                                recommendation: getBreathingRecommendation(),
                              ),
                              const SizedBox(height: 20),
                              Builder(
                                builder: (context) {
                                  // Print when results are displayed
                                  WidgetsBinding.instance.addPostFrameCallback((_) {
                                    print('✅ [DEVICE DETECTION] Results displayed:');
                                    print('   Heart Rate: $bpm BPM');
                                    print('   SpO₂: $spo2 %');
                                    print('   Breathing Level: ${getBreathingLevel()}');
                                    print('   Overall Level: $overallLevel');
                                    print('   Recommendation: ${getRecommendation(overallLevel)}');
                                  });
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      ElevatedButton(
                                        onPressed: _saveToHistory,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                        ),
                                        child: const Text('💾 Save to History'),
                                      ),
                                      const SizedBox(height: 8),
                                      ElevatedButton(
                                        onPressed: _saveSummaryReport,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blue,
                                        ),
                                        child: const Text('📄 Save Summary Report'),
                                      ),
                                      const SizedBox(height: 8),
                                      ElevatedButton(
                                        onPressed: tryAgain,
                                        child: const Text("Try Again"),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        )
                      : Center(
                          child: Text(
                              "Complete MIC and Vitals collection to see results",
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 16)),
                        ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: getButtonColor("MIC")),
                  onPressed: (micDone || micRunning) ? null : () => startCollection("MIC"),
                  child: const Text("Start Mic"),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: getButtonColor("VITALS")),
                  onPressed: (vitalsDone || vitalsRunning) ? null : () => startCollection("VITALS"),
                  child: const Text("Start Vitals"),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  List<VerticalLine> _buildSpikeWindows() {
    if (micData.isEmpty) return [];

    List<VerticalLine> lines = [];
    bool inWindow = false;
    int startX = 0;

    for (int i = 0; i < spikeFlags.length; i++) {
      if (spikeFlags[i] && !inWindow) {
        inWindow = true;
        startX = i;
      } else if (!spikeFlags[i] && inWindow) {
        inWindow = false;
        double xPos = startX.toDouble();
        double width = (i - startX).toDouble();
        lines.add(VerticalLine(
          x: xPos,
          color: const Color.fromARGB(100, 255, 255, 0),
          strokeWidth: width,
        ));
      }
    }

    if (inWindow) {
      double xPos = startX.toDouble();
      double width = (spikeFlags.length - startX).toDouble();
      lines.add(VerticalLine(
        x: xPos,
        color: const Color.fromARGB(100, 255, 255, 0),
        strokeWidth: width,
      ));
    }

    return lines;
  }

  Color _getCardColor(String overallLevel) {
    if (overallLevel.contains("3")) return Colors.red.shade700;
    if (overallLevel.contains("2")) return Colors.orange.shade700;
    return Colors.green.shade700;
  }

  Widget _buildMetricCard({
    required String icon,
    required String title,
    required String value,
    required String status,
    required String recommendation,
  }) {
    // Determine status color and background
    Color statusColor = Colors.green;
    Color backgroundColor = Colors.green.shade50;
    
    if (status == "HIGH" || status == "CRITICAL" || status == "Severe") {
      statusColor = Colors.red;
      backgroundColor = Colors.red.shade50;
    } else if (status == "LOW" || status == "Moderate" || status == "Mild") {
      statusColor = Colors.orange;
      backgroundColor = Colors.orange.shade50;
    }

    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: backgroundColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row with Title and Status Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: statusColor, width: 2),
                    borderRadius: BorderRadius.circular(12),
                    color: statusColor.withOpacity(0.1),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            // Divider with Color Opacity
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: statusColor.withOpacity(0.3),
              thickness: 1,
            ),
            const SizedBox(height: 12),
            // Recommendation Text Area
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 400),
              child: SingleChildScrollView(
                child: Text(
                  recommendation,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.8,
                    color: Colors.grey.shade800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
