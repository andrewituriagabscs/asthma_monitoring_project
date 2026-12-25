import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/health_analytics_service.dart';
import 'models/health_stats.dart';

class HealthAnalyticsPage extends StatefulWidget {
  const HealthAnalyticsPage({Key? key}) : super(key: key);

  @override
  State<HealthAnalyticsPage> createState() => _HealthAnalyticsPageState();
}

class _HealthAnalyticsPageState extends State<HealthAnalyticsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _analyticsService = HealthAnalyticsService();
  late String _userId;

  List<DailyStats> _dailyStats = [];
  List<WeeklyStats> _weeklyStats = [];
  List<MonthlyStats> _monthlyStats = [];
  List<HealthRecommendation> _recommendations = [];

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      _userId = prefs.getString('user_id') ?? '';

      final daily =
          await _analyticsService.getDailyStatistics(userId: _userId, days: 30);
      final weekly =
          await _analyticsService.getWeeklyStatistics(userId: _userId);
      final monthly =
          await _analyticsService.getMonthlyStatistics(userId: _userId);
      final recommendations =
          await _analyticsService.generateRecommendations(userId: _userId);

      setState(() {
        _dailyStats = daily;
        _weeklyStats = weekly;
        _monthlyStats = monthly;
        _recommendations = recommendations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error loading analytics: $e';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Analytics & Insights'),
        centerTitle: true,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Daily', icon: Icon(Icons.calendar_today)),
            Tab(text: 'Weekly', icon: Icon(Icons.calendar_view_week)),
            Tab(text: 'Monthly', icon: Icon(Icons.calendar_view_month)),
            Tab(text: 'Recommendations', icon: Icon(Icons.tips_and_updates)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: colorScheme.error),
                      const SizedBox(height: 16),
                      Text(_error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDailyTab(colorScheme, isDark),
                    _buildWeeklyTab(colorScheme, isDark),
                    _buildMonthlyTab(colorScheme, isDark),
                    _buildRecommendationsTab(colorScheme, isDark),
                  ],
                ),
    );
  }

  Widget _buildDailyTab(ColorScheme colorScheme, bool isDark) {
    return _dailyStats.isEmpty
        ? const Center(child: Text('No daily data yet'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _dailyStats.length,
            itemBuilder: (context, index) {
              final stat = _dailyStats[index];
              return _buildStatCard(
                title: stat.date,
                stats: [
                  ('❤️ Heart Rate', '${stat.avgBpm?.toStringAsFixed(0) ?? 'N/A'} bpm',
                      '${stat.minBpm?.toStringAsFixed(0) ?? '--'} - ${stat.maxBpm?.toStringAsFixed(0) ?? '--'}'),
                  ('🫁 SpO₂', '${stat.avgSpo2?.toStringAsFixed(1) ?? 'N/A'}%',
                      '${stat.minSpo2?.toStringAsFixed(1) ?? '--'}% - ${stat.maxSpo2?.toStringAsFixed(1) ?? '--'}%'),
                  ('💨 Breathing', '${stat.avgBreathingRate?.toStringAsFixed(0) ?? 'N/A'} br/min',
                      '${stat.minBreathingRate?.toStringAsFixed(0) ?? '--'} - ${stat.maxBreathingRate?.toStringAsFixed(0) ?? '--'}'),
                  ('📊 Peak Flow', '${stat.avgPeakFlow?.toStringAsFixed(0) ?? 'N/A'} L/min',
                      '${stat.minPeakFlow?.toStringAsFixed(0) ?? '--'} - ${stat.maxPeakFlow?.toStringAsFixed(0) ?? '--'}'),
                  ('😷 Coughs', '${stat.coughCount} times', '${stat.readingsCount} readings'),
                ],
                colorScheme: colorScheme,
                isDark: isDark,
              );
            },
          );
  }

  Widget _buildWeeklyTab(ColorScheme colorScheme, bool isDark) {
    return _weeklyStats.isEmpty
        ? const Center(child: Text('No weekly data yet'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _weeklyStats.length,
            itemBuilder: (context, index) {
              final stat = _weeklyStats[index];
              return _buildStatCard(
                title: 'Week of ${stat.weekStart}',
                stats: [
                  ('❤️ Heart Rate', '${stat.avgBpm?.toStringAsFixed(0) ?? 'N/A'} bpm',
                      '${stat.minBpm?.toStringAsFixed(0) ?? '--'} - ${stat.maxBpm?.toStringAsFixed(0) ?? '--'}'),
                  ('🫁 SpO₂', '${stat.avgSpo2?.toStringAsFixed(1) ?? 'N/A'}%',
                      '${stat.minSpo2?.toStringAsFixed(1) ?? '--'}% - ${stat.maxSpo2?.toStringAsFixed(1) ?? '--'}%'),
                  ('💨 Breathing', '${stat.avgBreathingRate?.toStringAsFixed(0) ?? 'N/A'} br/min',
                      '${stat.minBreathingRate?.toStringAsFixed(0) ?? '--'} - ${stat.maxBreathingRate?.toStringAsFixed(0) ?? '--'}'),
                  ('📊 Peak Flow', '${stat.avgPeakFlow?.toStringAsFixed(0) ?? 'N/A'} L/min',
                      '${stat.minPeakFlow?.toStringAsFixed(0) ?? '--'} - ${stat.maxPeakFlow?.toStringAsFixed(0) ?? '--'}'),
                  ('😷 Coughs', '${stat.coughCount} times', '${stat.readingsCount} readings'),
                  ('🚨 Alerts', '${stat.yellowAlerts} ⚠️ ${stat.redAlerts} 🔴', ''),
                ],
                colorScheme: colorScheme,
                isDark: isDark,
              );
            },
          );
  }

  Widget _buildMonthlyTab(ColorScheme colorScheme, bool isDark) {
    return _monthlyStats.isEmpty
        ? const Center(child: Text('No monthly data yet'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _monthlyStats.length,
            itemBuilder: (context, index) {
              final stat = _monthlyStats[index];
              return _buildStatCard(
                title: stat.monthYear,
                stats: [
                  ('❤️ Heart Rate', '${stat.avgBpm?.toStringAsFixed(0) ?? 'N/A'} bpm',
                      '${stat.minBpm?.toStringAsFixed(0) ?? '--'} - ${stat.maxBpm?.toStringAsFixed(0) ?? '--'}'),
                  ('🫁 SpO₂', '${stat.avgSpo2?.toStringAsFixed(1) ?? 'N/A'}%',
                      '${stat.minSpo2?.toStringAsFixed(1) ?? '--'}% - ${stat.maxSpo2?.toStringAsFixed(1) ?? '--'}%'),
                  ('💨 Breathing', '${stat.avgBreathingRate?.toStringAsFixed(0) ?? 'N/A'} br/min',
                      '${stat.minBreathingRate?.toStringAsFixed(0) ?? '--'} - ${stat.maxBreathingRate?.toStringAsFixed(0) ?? '--'}'),
                  ('📊 Peak Flow', '${stat.avgPeakFlow?.toStringAsFixed(0) ?? 'N/A'} L/min',
                      '${stat.minPeakFlow?.toStringAsFixed(0) ?? '--'} - ${stat.maxPeakFlow?.toStringAsFixed(0) ?? '--'}'),
                  ('😷 Coughs', '${stat.coughCount} times', '${stat.readingsCount} readings'),
                  ('🚨 Alerts', '${stat.yellowAlerts} ⚠️ ${stat.redAlerts} 🔴', ''),
                  ('📈 Best Day', stat.bestDay ?? 'N/A', 'Worst: ${stat.worstDay ?? "N/A"}'),
                ],
                colorScheme: colorScheme,
                isDark: isDark,
              );
            },
          );
  }

  Widget _buildRecommendationsTab(ColorScheme colorScheme, bool isDark) {
    return _recommendations.isEmpty
        ? const Center(child: Text('No recommendations available'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _recommendations.length,
            itemBuilder: (context, index) {
              final rec = _recommendations[index];
              final bgColor = rec.severity == 'critical'
                  ? Colors.red.withOpacity(0.1)
                  : rec.severity == 'warning'
                      ? Colors.orange.withOpacity(0.1)
                      : Colors.green.withOpacity(0.1);
              final borderColor = rec.severity == 'critical'
                  ? Colors.red
                  : rec.severity == 'warning'
                      ? Colors.orange
                      : Colors.green;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                color: bgColor,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: borderColor, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(rec.icon, style: const TextStyle(fontSize: 28)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rec.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  rec.description,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text(
                        'Recommended Actions:',
                        style: Theme.of(context)
                            .textTheme
                            .labelMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...rec.actions.map(
                        (action) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle,
                                  size: 16, color: borderColor),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  action,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }

  Widget _buildStatCard({
    required String title,
    required List<(String label, String value, String range)> stats,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...stats.map(
              (stat) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          stat.$1,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        Text(
                          stat.$2,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    if (stat.$3.isNotEmpty)
                      Text(
                        'Range: ${stat.$3}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.grey[600]),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
