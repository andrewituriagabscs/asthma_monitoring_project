import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'package:fl_chart/fl_chart.dart';

class DetectionPage extends StatefulWidget {
  const DetectionPage({super.key});

  @override
  State<DetectionPage> createState() => _DetectionPageState();
}

class _DetectionPageState extends State<DetectionPage>
    with SingleTickerProviderStateMixin {
  SerialPort? _port;
  String _status = "Disconnected";

  List<String> _ports = [];
  String? _selectedPort;

  // ---- MIC DATA ----
  List<FlSpot> micData = [];
  List<bool> spikeFlags = [];
  int xMic = 0;
  bool micDone = false;
  int micTimer = 15; // timer for collection (optional display)
  static const int detectionStart = 5; // seconds before starting detection
  static const int maxMicSamples = 200; // limit number of samples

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


  static const int spikeWindow = 10; // ~0.5 sec window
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
    _port?.close();
    _port = null;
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
    final reader = SerialPortReader(_port!);
    await for (final data in reader.stream) {
      final msg = utf8.decode(data, allowMalformed: true).trim();

      // ---------------- Microphone ----------------
      if (msg.startsWith("M:")) {
        final val = int.tryParse(msg.substring(2));
        if (val != null && mounted) {
          // Limit to maxMicSamples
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

      // ---------------- Vitals ----------------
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
  }

  void startCollection(String type) {
    if (_port == null) return;

    if (type == "MIC") {
      if (micRunning) return; // ⬅️ GUARD (PREVENT RESTART)

      micRunning = true;      // ⬅️ MARK AS RUNNING
      micDone = false;
      micTimer = 15;
      _micCountdown?.cancel();
      _micCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          micTimer--;
          if (micTimer <= 0) {
            micDone = true;
            micRunning = false; // ⬅️ ALLOW RESTART AFTER FINISH
            _computeSpikes();
            timer.cancel();
          }

        });
      });
    }

    if (type == "VITALS") {
      if (vitalsRunning) return; // ⬅️ GUARD

      vitalsRunning = true;      // ⬅️ MARK AS RUNNING
      vitalsDone = false;
      vitalsTimer = 30;
      _vitalsCountdown?.cancel();

      _vitalsCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          vitalsTimer--;
          if (vitalsTimer <= 0) {
            vitalsDone = true;
            vitalsRunning = false; // ⬅️ ALLOW RESTART
            timer.cancel();
          }

        });
      });
    }

    _port?.write(Uint8List.fromList(type.codeUnits));
  }

  void _computeSpikes() {
    if (micData.length < 2) return;

    // Safe index calculation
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
    if (overallLevel == "Level 3") return "High risk for asthma complications. Consult a doctor immediately.";
    if (overallLevel == "Level 2") return "Monitor symptoms closely and avoid triggers.";
    return "Vitals are normal. Maintain a healthy lifestyle.";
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


  @override
  Widget build(BuildContext context) {
    final overallLevel = getOverallLevel();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Asthma Monitoring System"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Microphone"),
            Tab(text: "Vitals"),
            Tab(text: "Result"),
          ],
        ),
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
                  items: _ports.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                  onChanged: (v) {
                    if (!mounted) return;
                    setState(() {
                      _selectedPort = v;
                    });
                  },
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
                            extraLinesData: micDone
                                ? ExtraLinesData(verticalLines: _buildSpikeWindows())
                                : null,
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

                // Result Tab
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: micDone && vitalsDone
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text("Heart Rate: $bpm BPM",
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            Text("SpO₂: $spo2 %",
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            Text("Breathing Level: ${getBreathingLevel()}",
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            Text("Overall Level: $overallLevel",
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            Text(getRecommendation(overallLevel),
                                style: const TextStyle(fontSize: 16)),
                            const SizedBox(height: 20),
                            Center(
                                child: ElevatedButton(
                                    onPressed: tryAgain, child: const Text("Try Again"))),
                          ],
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
                  style: ElevatedButton.styleFrom(
                      backgroundColor: getButtonColor("MIC")),
                  onPressed: (micDone || micRunning)
                    ? null
                    : () => startCollection("MIC"),
                  child: const Text("Start Mic"),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: getButtonColor("VITALS")),
                  onPressed: (vitalsDone || vitalsRunning)
                    ? null
                    : () => startCollection("VITALS"),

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
}
