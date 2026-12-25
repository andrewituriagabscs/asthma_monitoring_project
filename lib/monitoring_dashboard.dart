import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'services/sensor_data_service.dart';
import 'models/sensor_reading.dart';
import 'services/local_data_service.dart';
import 'services/sms_alert_service.dart';
import 'services/sms_history_service.dart';

class MonitoringDashboard extends StatefulWidget {
  const MonitoringDashboard({Key? key}) : super(key: key);

  @override
  State<MonitoringDashboard> createState() => _MonitoringDashboardState();
}

class _MonitoringDashboardState extends State<MonitoringDashboard> {
  final SensorDataService _sensorService = SensorDataService();
  final LocalDataService _dataService = LocalDataService();
  final SMSAlertService _smsService = SMSAlertService();
  final SMSHistoryService _historyService = SMSHistoryService();
  
  late StreamSubscription _sensorSubscription;
  late StreamSubscription _levelSubscription;
  
  SensorReading? _latestReading;
  int _currentLevel = 1; // 1=Green, 2=Yellow, 3=Red
  List<SensorReading> _readings = [];
  bool _isMonitoring = false;
  String _userId = '';
  int _smsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUserAndStartMonitoring();
  }

  Future<void> _loadUserAndStartMonitoring() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userId = prefs.getString('user_id') ?? 'unknown';
      LocalDataService.setCurrentUser(_userId);
      
      // Load SMS count
      _smsCount = await _historyService.getSMSCount(_userId);
      
      // Initialize sensor service first
      await _sensorService.initialize(
        userId: _userId,
        deviceId: 'ESP32-001',
        deviceIp: '192.168.1.200',
        personalBestPeakFlow: 500,
      );
      
      // Load historical data
      await _loadReadings();
      
      // Subscribe to real-time sensor data
      _sensorSubscription = _sensorService.sensorStream.listen((reading) {
        setState(() {
          _latestReading = reading;
          _readings.add(reading);
          
          // Keep only last 100 readings for performance
          if (_readings.length > 100) {
            _readings.removeAt(0);
          }
        });
      });
      
      // Subscribe to alert level changes
      _levelSubscription = _sensorService.levelChangeStream.listen((level) {
        setState(() => _currentLevel = level);
        _showLevelAlert(level);
      });
      
      setState(() => _isMonitoring = true);
      
      // Try to start monitoring (device may not be available in demo)
      try {
        _sensorService.startMonitoring();
      } catch (e) {
        debugPrint('⚠️ Sensor device not available: $e - using demo data');
      }
    } catch (e) {
      debugPrint('Error in monitoring dashboard: $e');
    }
  }

  Future<void> _loadReadings() async {
    final readings = await _dataService.getReadingsByDateRange(
      DateTime.now().subtract(const Duration(days: 1)),
      DateTime.now(),
    );
    setState(() {
      _readings = List.from(readings.map((r) => SensorReading.fromMap(r as Map<String, dynamic>)));
    });
  }

  void _showLevelAlert(int level) {
    String title = '';
    String message = '';
    Color color = Colors.green;
    IconData icon = Icons.check_circle;
    bool showSmsNotification = false;

    switch (level) {
      case 1:
        title = '✅ Green Zone';
        message = 'Your asthma is well-controlled!';
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 2:
        title = '🟡 Yellow Zone - Caution';
        message = 'Slight increase in readings. Monitor closely.';
        color = Colors.orange;
        icon = Icons.warning;
        // Send SMS warning to emergency contact
        if (_latestReading != null) {
          _smsService.sendEmergencySMS(
            userId: _userId,
            alertLevel: level,
            reading: _latestReading!,
          ).then((_) {
            _refreshSMSCount();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('📱 Warning SMS sent to emergency contact'),
                backgroundColor: Colors.orange[700],
                duration: const Duration(seconds: 2),
              ),
            );
          });
        }
        break;
      case 3:
        title = '🔴 Red Zone - Emergency';
        message = 'Critical levels detected! Contact emergency services or your doctor immediately.';
        color = Colors.red;
        icon = Icons.error;
        showSmsNotification = true;
        // Send SMS EMERGENCY alert to emergency contact
        if (_latestReading != null) {
          _smsService.sendEmergencySMS(
            userId: _userId,
            alertLevel: level,
            reading: _latestReading!,
          ).then((_) {
            _refreshSMSCount();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('🚨 EMERGENCY SMS sent to emergency contact!'),
                backgroundColor: Colors.red[700],
                duration: const Duration(seconds: 3),
              ),
            );
          });
          _smsService.sendEmergencyEmail(
            userId: _userId,
            alertLevel: level,
            reading: _latestReading!,
          );
        }
        break;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: color.withOpacity(0.1),
        title: Row(
          children: [
            Icon(icon, color: color, size: 32),
            SizedBox(width: 12),
            Expanded(child: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (showSmsNotification)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade200,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.notification_important, color: Colors.red.shade700, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '📱 Emergency contact notified via SMS & Email',
                          style: TextStyle(color: Colors.red.shade800, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            SizedBox(height: 16),
            if (_latestReading != null) ...[
              Text('Current Readings:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              _buildReadingRow('O2 Level', '${_latestReading!.spo2}%', color),
              _buildReadingRow('Heart Rate', '${_latestReading!.heartRate} bpm', color),
              _buildReadingRow('Breathing Rate', '${_latestReading!.breathingRate} breaths/min', color),
              _buildReadingRow('Peak Flow', '${_latestReading!.peakFlow} L/min', color),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Dismiss'),
          ),
          if (level == 3)
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(context);
                // Resend SMS to emergency contact
                if (_latestReading != null) {
                  _smsService.sendEmergencySMS(
                    userId: _userId,
                    alertLevel: level,
                    reading: _latestReading!,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('📱 Emergency SMS resent to emergency contact')),
                  );
                }
              },
              child: const Text('📱 Resend Alert', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _buildReadingRow(String label, String value, Color color) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Future<void> _refreshSMSCount() async {
    final count = await _historyService.getSMSCount(_userId);
    setState(() {
      _smsCount = count;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Real-Time Monitoring'),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (_smsCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Text('📱 ', style: TextStyle(fontSize: 16)),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Alerts', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                          Text(
                            _smsCount.toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isMonitoring && _latestReading != null
          ? SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Current Status Card
                    _buildStatusCard(),
                    SizedBox(height: 24),

                    // Current Readings
                    Text('Current Readings', style: Theme.of(context).textTheme.titleLarge),
                    SizedBox(height: 12),
                    _buildCurrentReadingsCard(),
                    SizedBox(height: 24),

                    // Oxygen Level Graph
                    Text('O2 Level (SpO2) %', style: Theme.of(context).textTheme.titleMedium),
                    SizedBox(height: 8),
                    _buildSpo2Chart(isDark),
                    SizedBox(height: 24),

                    // Heart Rate Graph
                    Text('Heart Rate (BPM)', style: Theme.of(context).textTheme.titleMedium),
                    SizedBox(height: 8),
                    _buildHeartRateChart(isDark),
                    SizedBox(height: 24),

                    // Breathing Rate Graph
                    Text('Breathing Rate (breaths/min)', style: Theme.of(context).textTheme.titleMedium),
                    SizedBox(height: 8),
                    _buildBreathingRateChart(isDark),
                    SizedBox(height: 24),

                    // Peak Flow Graph
                    Text('Peak Flow (L/min)', style: Theme.of(context).textTheme.titleMedium),
                    SizedBox(height: 8),
                    _buildPeakFlowChart(isDark),
                    SizedBox(height: 24),

                    // Summary Statistics
                    Text('Summary', style: Theme.of(context).textTheme.titleMedium),
                    SizedBox(height: 12),
                    _buildSummaryCard(),
                    SizedBox(height: 24),
                  ],
                ),
              ),
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(_isMonitoring ? 'Loading sensor data...' : 'Starting monitoring...'),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusCard() {
    Color color = Colors.green;
    String status = 'Well Controlled';
    IconData icon = Icons.favorite;

    switch (_currentLevel) {
      case 1:
        color = Colors.green;
        status = 'Well Controlled';
        icon = Icons.favorite;
        break;
      case 2:
        color = Colors.orange;
        status = 'Caution';
        icon = Icons.warning;
        break;
      case 3:
        color = Colors.red;
        status = 'Emergency';
        icon = Icons.error;
        break;
    }

    return Card(
      color: color.withOpacity(0.1),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, size: 48, color: color),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(status, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
                  Text('Current Level: ${_currentLevel}', style: TextStyle(color: Colors.grey)),
                  Text(_latestReading?.timestamp.toString() ?? 'No data', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentReadingsCard() {
    if (_latestReading == null) return SizedBox.shrink();

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            _buildReadingTile('🫁 O2 Level', '${_latestReading!.spo2}%', Colors.blue),
            Divider(),
            _buildReadingTile('❤️ Heart Rate', '${_latestReading!.heartRate} bpm', Colors.red),
            Divider(),
            _buildReadingTile('💨 Breathing Rate', '${_latestReading!.breathingRate} breaths/min', Colors.orange),
            Divider(),
            _buildReadingTile('📊 Peak Flow', '${_latestReading!.peakFlow} L/min', Colors.purple),
          ],
        ),
      ),
    );
  }

  Widget _buildReadingTile(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildSpo2Chart(bool isDark) {
    if (_readings.isEmpty) return SizedBox(height: 200, child: Center(child: Text('No data yet')));

    final spots = _readings.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.spo2.toDouble());
    }).toList();

    return SizedBox(
      height: 200,
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: true),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: true),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Colors.blue,
                  barWidth: 2,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(show: true, color: Colors.blue.withOpacity(0.2)),
                ),
              ],
              minY: 85,
              maxY: 100,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeartRateChart(bool isDark) {
    if (_readings.isEmpty) return SizedBox(height: 200, child: Center(child: Text('No data yet')));

    final spots = _readings.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.heartRate.toDouble());
    }).toList();

    return SizedBox(
      height: 200,
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: true),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: true),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Colors.red,
                  barWidth: 2,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(show: true, color: Colors.red.withOpacity(0.2)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBreathingRateChart(bool isDark) {
    if (_readings.isEmpty) return SizedBox(height: 200, child: Center(child: Text('No data yet')));

    final spots = _readings.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.breathingRate.toDouble());
    }).toList();

    return SizedBox(
      height: 200,
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: true),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: true),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Colors.orange,
                  barWidth: 2,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(show: true, color: Colors.orange.withOpacity(0.2)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPeakFlowChart(bool isDark) {
    if (_readings.isEmpty) return SizedBox(height: 200, child: Center(child: Text('No data yet')));

    final spots = _readings.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.peakFlow.toDouble());
    }).toList();

    return SizedBox(
      height: 200,
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: true),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: true),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Colors.purple,
                  barWidth: 2,
                  dotData: FlDotData(show: false),
                  belowBarData: BarAreaData(show: true, color: Colors.purple.withOpacity(0.2)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    if (_readings.isEmpty) return SizedBox.shrink();

    final avgSpo2 = _readings.map((r) => r.spo2).reduce((a, b) => a + b) / _readings.length;
    final avgHeartRate = _readings.map((r) => r.heartRate).reduce((a, b) => a + b) / _readings.length;
    final avgBreathing = _readings.map((r) => r.breathingRate).reduce((a, b) => a + b) / _readings.length;
    final avgPeakFlow = _readings.map((r) => r.peakFlow).reduce((a, b) => a + b) / _readings.length;

    final minSpo2 = _readings.map((r) => r.spo2).reduce((a, b) => a < b ? a : b);
    final maxSpo2 = _readings.map((r) => r.spo2).reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Last 24 Hours Summary', style: Theme.of(context).textTheme.titleSmall),
            SizedBox(height: 16),
            _buildSummaryRow('Average O2 Level', '${avgSpo2.toStringAsFixed(1)}%'),
            _buildSummaryRow('O2 Range', '$minSpo2% - $maxSpo2%'),
            _buildSummaryRow('Avg Heart Rate', '${avgHeartRate.toStringAsFixed(1)} bpm'),
            _buildSummaryRow('Avg Breathing Rate', '${avgBreathing.toStringAsFixed(1)} breaths/min'),
            _buildSummaryRow('Avg Peak Flow', '${avgPeakFlow.toStringAsFixed(1)} L/min'),
            _buildSummaryRow('Total Readings', '${_readings.length}'),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _sensorSubscription.cancel();
    _levelSubscription.cancel();
    _sensorService.stopMonitoring();
    super.dispose();
  }
}
