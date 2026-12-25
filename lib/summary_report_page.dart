import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/local_data_service.dart';
import 'services/health_analytics_service.dart';
import 'models/sensor_reading.dart';
import 'models/health_stats.dart';

class SummaryReportPage extends StatefulWidget {
  const SummaryReportPage({Key? key}) : super(key: key);

  @override
  State<SummaryReportPage> createState() => _SummaryReportPageState();
}

class _SummaryReportPageState extends State<SummaryReportPage> {
  final LocalDataService _dataService = LocalDataService();
  final HealthAnalyticsService _analyticsService = HealthAnalyticsService();
  
  List<SensorReading> _readings = [];
  // ignore: unused_field
  String _userId = '';
  String _selectedRange = 'week'; // day, week, month, all
  late AsthmaThresholds _thresholds;

  // Analytics data
  List<DailyStats> _dailyStats = [];
  List<WeeklyStats> _weeklyStats = [];
  List<MonthlyStats> _monthlyStats = [];
  List<HealthRecommendation> _recommendations = [];
  bool _analyticsLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserAndReadings();
  }

  Future<void> _loadUserAndReadings() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('user_id') ?? 'unknown';
    _thresholds = AsthmaThresholds(personalBestPeakFlow: 500); // Default, could fetch from profile
    
    await _loadReadingsByRange();
    await _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    try {
      final daily = await _analyticsService.getDailyStatistics(userId: _userId, days: 30);
      final weekly = await _analyticsService.getWeeklyStatistics(userId: _userId, weeks: 12);
      final monthly = await _analyticsService.getMonthlyStatistics(userId: _userId, months: 12);
      final recommendations = await _analyticsService.generateRecommendations(userId: _userId);

      setState(() {
        _dailyStats = daily;
        _weeklyStats = weekly;
        _monthlyStats = monthly;
        _recommendations = recommendations;
        _analyticsLoading = false;
      });
    } catch (e) {
      print('Error loading analytics: $e');
      setState(() => _analyticsLoading = false);
    }
  }

  Future<void> _loadReadingsByRange() async {
    late DateTime startDate;
    
    switch (_selectedRange) {
      case 'day':
        startDate = DateTime.now().subtract(const Duration(days: 1));
        break;
      case 'week':
        startDate = DateTime.now().subtract(const Duration(days: 7));
        break;
      case 'month':
        startDate = DateTime.now().subtract(const Duration(days: 30));
        break;
      case 'all':
        startDate = DateTime(2000);
        break;
    }

    final readings = await _dataService.getReadingsByDateRange(
      startDate,
      DateTime.now(),
    );

    setState(() {
      _readings = List.from(readings.map((r) => SensorReading.fromMap(r as Map<String, dynamic>)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Summary Report'),
        centerTitle: true,
        elevation: 0,
      ),
      body: _readings.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assessment, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No data available for this period'),
                ],
              ),
            )
          : SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date Range Selection
                    _buildRangeSelector(),
                    SizedBox(height: 24),

                    // Overall Health Status
                    _buildHealthStatusCard(),
                    SizedBox(height: 24),

                    // Key Metrics Summary
                    Text('Key Metrics', style: Theme.of(context).textTheme.titleLarge),
                    SizedBox(height: 12),
                    _buildMetricsSummary(),
                    SizedBox(height: 24),

                    // Health Analytics Summary
                    if (!_analyticsLoading)
                      ...[
                        Text('Health Analytics', style: Theme.of(context).textTheme.titleLarge),
                        SizedBox(height: 12),
                        _buildAnalyticsSummary(),
                        SizedBox(height: 24),

                        // Health Recommendations
                        if (_recommendations.isNotEmpty)
                          ...[
                            Text('Health Recommendations', style: Theme.of(context).textTheme.titleLarge),
                            SizedBox(height: 12),
                            _buildRecommendationsCard(),
                            SizedBox(height: 24),
                          ],
                      ],

                    // Distribution Charts
                    Text('Readings Distribution', style: Theme.of(context).textTheme.titleLarge),
                    SizedBox(height: 12),
                    _buildDistributionChart(isDark),
                    SizedBox(height: 24),

                    // Alert History
                    Text('Alert History', style: Theme.of(context).textTheme.titleLarge),
                    SizedBox(height: 12),
                    _buildAlertHistory(),
                    SizedBox(height: 24),

                    // Export Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _exportReport,
                        icon: Icon(Icons.download),
                        label: Text('Export Report (PDF)'),
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildRangeSelector() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select Time Range', style: Theme.of(context).textTheme.titleSmall),
            SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                _buildRangeButton('Day', 'day'),
                _buildRangeButton('Week', 'week'),
                _buildRangeButton('Month', 'month'),
                _buildRangeButton('All', 'all'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRangeButton(String label, String range) {
    final isSelected = _selectedRange == range;
    
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) async {
        setState(() => _selectedRange = range);
        await _loadReadingsByRange();
      },
    );
  }

  Widget _buildHealthStatusCard() {
    if (_readings.isEmpty) return SizedBox.shrink();

    int greenCount = 0;
    int yellowCount = 0;
    int redCount = 0;

    for (var reading in _readings) {
      final level = _thresholds.classifyLevel(reading);
      if (level == 1) greenCount++;
      else if (level == 2) yellowCount++;
      else redCount++;
    }

    final totalReadings = _readings.length;
    final greenPercent = (greenCount / totalReadings * 100).toStringAsFixed(1);
    final yellowPercent = (yellowCount / totalReadings * 100).toStringAsFixed(1);
    final redPercent = (redCount / totalReadings * 100).toStringAsFixed(1);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Overall Health Status', style: Theme.of(context).textTheme.titleSmall),
            SizedBox(height: 16),
            _buildStatusBar('Green (Well)', greenPercent, Colors.green, greenCount),
            SizedBox(height: 12),
            _buildStatusBar('Yellow (Caution)', yellowPercent, Colors.orange, yellowCount),
            SizedBox(height: 12),
            _buildStatusBar('Red (Emergency)', redPercent, Colors.red, redCount),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBar(String label, String percent, Color color, int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text('$percent% ($count readings)', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: double.parse(percent) / 100,
            minHeight: 8,
            backgroundColor: Colors.grey.withValues(alpha: 0.3),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricsSummary() {
    if (_readings.isEmpty) return SizedBox.shrink();

    final avgSpo2 = _readings.map((r) => r.spo2).reduce((a, b) => a + b) / _readings.length;
    final minSpo2 = _readings.map((r) => r.spo2).reduce((a, b) => a < b ? a : b);
    final maxSpo2 = _readings.map((r) => r.spo2).reduce((a, b) => a > b ? a : b);

    final avgHeartRate = _readings.map((r) => r.heartRate).reduce((a, b) => a + b) / _readings.length;
    final minHeartRate = _readings.map((r) => r.heartRate).reduce((a, b) => a < b ? a : b);
    final maxHeartRate = _readings.map((r) => r.heartRate).reduce((a, b) => a > b ? a : b);

    final avgBreathing = _readings.map((r) => r.breathingRate).reduce((a, b) => a + b) / _readings.length;
    final avgPeakFlow = _readings.map((r) => r.peakFlow).reduce((a, b) => a + b) / _readings.length;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          childAspectRatio: 1.2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            _buildMetricTile('O2 Level', '${avgSpo2.toStringAsFixed(1)}%', 
              '$minSpo2%-$maxSpo2%', Colors.blue),
            _buildMetricTile('Heart Rate', '${avgHeartRate.toStringAsFixed(0)}bpm', 
              '$minHeartRate-$maxHeartRate', Colors.red),
            _buildMetricTile('Breathing', '${avgBreathing.toStringAsFixed(0)}', 
              'breaths/min', Colors.orange),
            _buildMetricTile('Peak Flow', '${avgPeakFlow.toStringAsFixed(0)}', 
              'L/min', Colors.purple),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile(String title, String mainValue, String subValue, Color color) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        color: color.withValues(alpha: 0.05),
      ),
      padding: EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: Colors.grey)),
          SizedBox(height: 4),
          Text(mainValue, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          SizedBox(height: 4),
          Text(subValue, style: TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildDistributionChart(bool isDark) {
    if (_readings.length < 2) return SizedBox.shrink();

    // Create pie chart data
    // final avgSpo2 = spo2Values.reduce((a, b) => a + b) / spo2Values.length; // Removed unused variable

    return SizedBox(
      height: 300,
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Column(
            children: [
              Text('O2 Level Distribution', style: Theme.of(context).textTheme.titleSmall),
              SizedBox(height: 16),
              Expanded(
                child: PieChart(
                  PieChartData(
                    sections: _buildPieSections(),
                    centerSpaceRadius: 50,
                    sectionsSpace: 2,
                  ),
                ),
              ),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem('High (>95%)', Colors.green),
                  SizedBox(width: 16),
                  _buildLegendItem('Normal (90-95%)', Colors.blue),
                  SizedBox(width: 16),
                  _buildLegendItem('Low (<90%)', Colors.red),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildPieSections() {
    if (_readings.isEmpty) return [];

    int high = _readings.where((r) => r.spo2 > 95).length;
    int normal = _readings.where((r) => r.spo2 >= 90 && r.spo2 <= 95).length;
    int low = _readings.where((r) => r.spo2 < 90).length;

    final total = _readings.length.toDouble();

    return [
      PieChartSectionData(
        value: high / total * 100,
        color: Colors.green,
        title: '${(high / total * 100).toStringAsFixed(0)}%',
        radius: 60,
        titleStyle: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
      ),
      PieChartSectionData(
        value: normal / total * 100,
        color: Colors.blue,
        title: '${(normal / total * 100).toStringAsFixed(0)}%',
        radius: 60,
        titleStyle: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
      ),
      PieChartSectionData(
        value: low / total * 100,
        color: Colors.red,
        title: '${(low / total * 100).toStringAsFixed(0)}%',
        radius: 60,
        titleStyle: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
      ),
    ];
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildAlertHistory() {
    if (_readings.isEmpty) return SizedBox.shrink();

    int yellowAlerts = 0;
    int redAlerts = 0;

    for (var reading in _readings) {
      final level = _thresholds.classifyLevel(reading);
      if (level == 2) yellowAlerts++;
      else if (level == 3) redAlerts++;
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.warning, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Yellow Alerts', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        Text(yellowAlerts.toString(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(Icons.error, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Red Alerts', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        Text(redAlerts.toString(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 12),
            Text('Status: ${yellowAlerts == 0 && redAlerts == 0 ? '✅ No alerts' : '⚠️ Review alerts'}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  void _exportReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Report export feature coming soon!'),
        duration: Duration(seconds: 2),
      ),
    );
    
    // TODO: Implement PDF export using pdf package
    // This will generate a PDF report with all graphs and data
  }

  Widget _buildAnalyticsSummary() {
    if (_dailyStats.isEmpty && _weeklyStats.isEmpty && _monthlyStats.isEmpty) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(
            child: Text('No analytics data available yet'),
          ),
        ),
      );
    }

    final latestDaily = _dailyStats.isNotEmpty ? _dailyStats.first : null;
    final latestWeekly = _weeklyStats.isNotEmpty ? _weeklyStats.first : null;
    final latestMonthly = _monthlyStats.isNotEmpty ? _monthlyStats.first : null;

    return Column(
      children: [
        // Daily Stats Card
        if (latestDaily != null)
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Today\'s Statistics', style: Theme.of(context).textTheme.titleSmall),
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem('Heart Rate', 
                        latestDaily.avgBpm?.toStringAsFixed(0) ?? 'N/A',
                        '${latestDaily.minBpm?.toStringAsFixed(0) ?? '-'} - ${latestDaily.maxBpm?.toStringAsFixed(0) ?? '-'} bpm'),
                      _buildStatItem('SpO₂', 
                        latestDaily.avgSpo2?.toStringAsFixed(1) ?? 'N/A',
                        '${latestDaily.minSpo2?.toStringAsFixed(1) ?? '-'} - ${latestDaily.maxSpo2?.toStringAsFixed(1) ?? '-'}%'),
                    ],
                  ),
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem('Breath Rate', 
                        latestDaily.avgBreathingRate?.toStringAsFixed(0) ?? 'N/A',
                        '${latestDaily.minBreathingRate?.toStringAsFixed(0) ?? '-'} - ${latestDaily.maxBreathingRate?.toStringAsFixed(0) ?? '-'} br/min'),
                      _buildStatItem('Cough Events', 
                        latestDaily.coughCount.toString(),
                        '${latestDaily.readingsCount} readings'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        SizedBox(height: 16),

        // Weekly Stats Card
        if (latestWeekly != null)
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Weekly Summary (${latestWeekly.weekStart})', 
                    style: Theme.of(context).textTheme.titleSmall),
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem('Avg HR', 
                        latestWeekly.avgBpm?.toStringAsFixed(0) ?? 'N/A',
                        'bpm'),
                      _buildStatItem('Avg SpO₂', 
                        latestWeekly.avgSpo2?.toStringAsFixed(1) ?? 'N/A',
                        '%'),
                      _buildStatItem('Alerts', 
                        (latestWeekly.yellowAlerts + latestWeekly.redAlerts).toString(),
                        '${latestWeekly.yellowAlerts}Y ${latestWeekly.redAlerts}R'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        SizedBox(height: 16),

        // Monthly Stats Card
        if (latestMonthly != null)
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Monthly Summary (${latestMonthly.monthYear})', 
                    style: Theme.of(context).textTheme.titleSmall),
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem('Avg HR', 
                        latestMonthly.avgBpm?.toStringAsFixed(0) ?? 'N/A',
                        'bpm'),
                      _buildStatItem('Avg SpO₂', 
                        latestMonthly.avgSpo2?.toStringAsFixed(1) ?? 'N/A',
                        '%'),
                      _buildStatItem('Total Alerts', 
                        (latestMonthly.yellowAlerts + latestMonthly.redAlerts).toString(),
                        '${latestMonthly.yellowAlerts}Y ${latestMonthly.redAlerts}R'),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, String subtext) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey)),
        SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 4),
        Text(subtext, style: TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildRecommendationsCard() {
    return Column(
      children: _recommendations.map((rec) {
        Color severityColor = Colors.blue;

        switch (rec.severity) {
          case 'critical':
            severityColor = Colors.red;
            break;
          case 'warning':
            severityColor = Colors.orange;
            break;
          case 'info':
            severityColor = Colors.green;
            break;
        }

        return Card(
          color: severityColor.withOpacity(0.05),
          borderOnForeground: true,
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(rec.icon, style: TextStyle(fontSize: 24)),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rec.title, 
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          SizedBox(height: 4),
                          Text(rec.description, 
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
                if (rec.actions.isNotEmpty)
                  ...[
                    SizedBox(height: 12),
                    Text('Recommended Actions:', 
                      style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12)),
                    SizedBox(height: 8),
                    ...rec.actions.map((action) => Padding(
                      padding: EdgeInsets.only(left: 8, bottom: 4),
                      child: Row(
                        children: [
                          Icon(Icons.check, size: 16, color: severityColor),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(action, style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    )).toList(),
                  ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
