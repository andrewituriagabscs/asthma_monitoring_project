/// Daily health statistics
class DailyStats {
  final String date;
  final double? avgBpm;
  final double? minBpm;
  final double? maxBpm;
  final double? avgSpo2;
  final double? minSpo2;
  final double? maxSpo2;
  final double? avgBreathingRate;
  final double? minBreathingRate;
  final double? maxBreathingRate;
  final double? avgPeakFlow;
  final double? minPeakFlow;
  final double? maxPeakFlow;
  final int coughCount;
  final int readingsCount;

  DailyStats({
    required this.date,
    this.avgBpm,
    this.minBpm,
    this.maxBpm,
    this.avgSpo2,
    this.minSpo2,
    this.maxSpo2,
    this.avgBreathingRate,
    this.minBreathingRate,
    this.maxBreathingRate,
    this.avgPeakFlow,
    this.minPeakFlow,
    this.maxPeakFlow,
    this.coughCount = 0,
    this.readingsCount = 0,
  });

  factory DailyStats.fromMap(Map<String, dynamic> map) {
    return DailyStats(
      date: map['stat_date'] as String,
      avgBpm: map['avg_bpm'] as double?,
      minBpm: map['min_bpm'] as double?,
      maxBpm: map['max_bpm'] as double?,
      avgSpo2: map['avg_spo2'] as double?,
      minSpo2: map['min_spo2'] as double?,
      maxSpo2: map['max_spo2'] as double?,
      avgBreathingRate: map['avg_breathing_rate'] as double?,
      minBreathingRate: map['min_breathing_rate'] as double?,
      maxBreathingRate: map['max_breathing_rate'] as double?,
      avgPeakFlow: map['avg_peak_flow'] as double?,
      minPeakFlow: map['min_peak_flow'] as double?,
      maxPeakFlow: map['max_peak_flow'] as double?,
      coughCount: map['cough_count'] as int? ?? 0,
      readingsCount: map['readings_count'] as int? ?? 0,
    );
  }
}

/// Weekly health statistics
class WeeklyStats {
  final String weekStart;
  final String weekEnd;
  final double? avgBpm;
  final double? minBpm;
  final double? maxBpm;
  final double? avgSpo2;
  final double? minSpo2;
  final double? maxSpo2;
  final double? avgBreathingRate;
  final double? minBreathingRate;
  final double? maxBreathingRate;
  final double? avgPeakFlow;
  final double? minPeakFlow;
  final double? maxPeakFlow;
  final int coughCount;
  final int readingsCount;
  final int yellowAlerts;
  final int redAlerts;

  WeeklyStats({
    required this.weekStart,
    required this.weekEnd,
    this.avgBpm,
    this.minBpm,
    this.maxBpm,
    this.avgSpo2,
    this.minSpo2,
    this.maxSpo2,
    this.avgBreathingRate,
    this.minBreathingRate,
    this.maxBreathingRate,
    this.avgPeakFlow,
    this.minPeakFlow,
    this.maxPeakFlow,
    this.coughCount = 0,
    this.readingsCount = 0,
    this.yellowAlerts = 0,
    this.redAlerts = 0,
  });

  factory WeeklyStats.fromMap(Map<String, dynamic> map) {
    return WeeklyStats(
      weekStart: map['week_start'] as String,
      weekEnd: map['week_end'] as String,
      avgBpm: map['avg_bpm'] as double?,
      minBpm: map['min_bpm'] as double?,
      maxBpm: map['max_bpm'] as double?,
      avgSpo2: map['avg_spo2'] as double?,
      minSpo2: map['min_spo2'] as double?,
      maxSpo2: map['max_spo2'] as double?,
      avgBreathingRate: map['avg_breathing_rate'] as double?,
      minBreathingRate: map['min_breathing_rate'] as double?,
      maxBreathingRate: map['max_breathing_rate'] as double?,
      avgPeakFlow: map['avg_peak_flow'] as double?,
      minPeakFlow: map['min_peak_flow'] as double?,
      maxPeakFlow: map['max_peak_flow'] as double?,
      coughCount: map['cough_count'] as int? ?? 0,
      readingsCount: map['readings_count'] as int? ?? 0,
      yellowAlerts: map['yellow_alert_count'] as int? ?? 0,
      redAlerts: map['red_alert_count'] as int? ?? 0,
    );
  }
}

/// Monthly health statistics
class MonthlyStats {
  final String monthYear;
  final double? avgBpm;
  final double? minBpm;
  final double? maxBpm;
  final double? avgSpo2;
  final double? minSpo2;
  final double? maxSpo2;
  final double? avgBreathingRate;
  final double? minBreathingRate;
  final double? maxBreathingRate;
  final double? avgPeakFlow;
  final double? minPeakFlow;
  final double? maxPeakFlow;
  final int coughCount;
  final int readingsCount;
  final int yellowAlerts;
  final int redAlerts;
  final String? bestDay;
  final String? worstDay;

  MonthlyStats({
    required this.monthYear,
    this.avgBpm,
    this.minBpm,
    this.maxBpm,
    this.avgSpo2,
    this.minSpo2,
    this.maxSpo2,
    this.avgBreathingRate,
    this.minBreathingRate,
    this.maxBreathingRate,
    this.avgPeakFlow,
    this.minPeakFlow,
    this.maxPeakFlow,
    this.coughCount = 0,
    this.readingsCount = 0,
    this.yellowAlerts = 0,
    this.redAlerts = 0,
    this.bestDay,
    this.worstDay,
  });

  factory MonthlyStats.fromMap(Map<String, dynamic> map) {
    return MonthlyStats(
      monthYear: map['month_year'] as String,
      avgBpm: map['avg_bpm'] as double?,
      minBpm: map['min_bpm'] as double?,
      maxBpm: map['max_bpm'] as double?,
      avgSpo2: map['avg_spo2'] as double?,
      minSpo2: map['min_spo2'] as double?,
      maxSpo2: map['max_spo2'] as double?,
      avgBreathingRate: map['avg_breathing_rate'] as double?,
      minBreathingRate: map['min_breathing_rate'] as double?,
      maxBreathingRate: map['max_breathing_rate'] as double?,
      avgPeakFlow: map['avg_peak_flow'] as double?,
      minPeakFlow: map['min_peak_flow'] as double?,
      maxPeakFlow: map['max_peak_flow'] as double?,
      coughCount: map['cough_count'] as int? ?? 0,
      readingsCount: map['readings_count'] as int? ?? 0,
      yellowAlerts: map['yellow_alert_count'] as int? ?? 0,
      redAlerts: map['red_alert_count'] as int? ?? 0,
      bestDay: map['best_day_date'] as String?,
      worstDay: map['worst_day_date'] as String?,
    );
  }
}

/// Health recommendation model
class HealthRecommendation {
  final String title;
  final String description;
  final String severity; // 'info', 'warning', 'critical'
  final String icon;
  final List<String> actions;

  HealthRecommendation({
    required this.title,
    required this.description,
    required this.severity,
    required this.icon,
    required this.actions,
  });
}
