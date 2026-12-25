import 'dart:async';
import '../database_helper.dart';
import '../models/sensor_reading.dart';
import '../models/health_stats.dart';
import 'local_data_service.dart';

/// Service for calculating health statistics and providing recommendations
class HealthAnalyticsService {
  static final HealthAnalyticsService _instance = HealthAnalyticsService._internal();

  factory HealthAnalyticsService() => _instance;
  HealthAnalyticsService._internal();

  final _db = DatabaseHelper.instance;

  /// Calculate and store daily statistics
  Future<DailyStats?> calculateDailyStats({
    required String userId,
    required DateTime date,
  }) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final readings = await LocalDataService()
          .getReadingsByDateRange(startOfDay, endOfDay);

      if (readings.isEmpty) return null;

      final sensorReadings = readings
          .map((r) => SensorReading.fromMap(r as Map<String, dynamic>))
          .toList();

      // Calculate statistics
      final bpms = sensorReadings.map((r) => r.heartRate).toList();
      final spo2s = sensorReadings.map((r) => r.spo2).toList();
      final breathingRates = sensorReadings.map((r) => r.breathingRate).toList();
      final peakFlows = sensorReadings.map((r) => r.peakFlow).toList();
      final coughCount =
          sensorReadings.where((r) => r.coughDetected).length;

      final stats = DailyStats(
        date: date.toIso8601String().split('T')[0],
        avgBpm: _average(bpms),
        minBpm: bpms.isEmpty ? null : bpms.reduce((a, b) => a < b ? a : b),
        maxBpm: bpms.isEmpty ? null : bpms.reduce((a, b) => a > b ? a : b),
        avgSpo2: _average(spo2s),
        minSpo2: spo2s.isEmpty ? null : spo2s.reduce((a, b) => a < b ? a : b),
        maxSpo2: spo2s.isEmpty ? null : spo2s.reduce((a, b) => a > b ? a : b),
        avgBreathingRate: _average(breathingRates),
        minBreathingRate: breathingRates.isEmpty
            ? null
            : breathingRates.reduce((a, b) => a < b ? a : b),
        maxBreathingRate: breathingRates.isEmpty
            ? null
            : breathingRates.reduce((a, b) => a > b ? a : b),
        avgPeakFlow: _average(peakFlows),
        minPeakFlow:
            peakFlows.isEmpty ? null : peakFlows.reduce((a, b) => a < b ? a : b),
        maxPeakFlow:
            peakFlows.isEmpty ? null : peakFlows.reduce((a, b) => a > b ? a : b),
        coughCount: coughCount,
        readingsCount: sensorReadings.length,
      );

      // Store to database
      await _db.insertDailyStats({
        'user_id': userId,
        'stat_date': stats.date,
        'avg_bpm': stats.avgBpm,
        'min_bpm': stats.minBpm,
        'max_bpm': stats.maxBpm,
        'avg_spo2': stats.avgSpo2,
        'min_spo2': stats.minSpo2,
        'max_spo2': stats.maxSpo2,
        'avg_breathing_rate': stats.avgBreathingRate,
        'min_breathing_rate': stats.minBreathingRate,
        'max_breathing_rate': stats.maxBreathingRate,
        'avg_peak_flow': stats.avgPeakFlow,
        'min_peak_flow': stats.minPeakFlow,
        'max_peak_flow': stats.maxPeakFlow,
        'cough_count': stats.coughCount,
        'readings_count': stats.readingsCount,
        'created_at': DateTime.now().toIso8601String(),
      });

      return stats;
    } catch (e) {
      print('Error calculating daily stats: $e');
      return null;
    }
  }

  /// Get recent daily statistics
  Future<List<DailyStats>> getDailyStatistics({
    required String userId,
    int days = 30,
  }) async {
    try {
      final records = await _db.getDailyStats(userId: userId, limit: days);
      return records.map((r) => DailyStats.fromMap(r)).toList();
    } catch (e) {
      print('Error fetching daily stats: $e');
      return [];
    }
  }

  /// Get recent weekly statistics
  Future<List<WeeklyStats>> getWeeklyStatistics({
    required String userId,
    int weeks = 12,
  }) async {
    try {
      final records = await _db.getWeeklyStats(userId: userId, limit: weeks);
      return records.map((r) => WeeklyStats.fromMap(r)).toList();
    } catch (e) {
      print('Error fetching weekly stats: $e');
      return [];
    }
  }

  /// Get recent monthly statistics
  Future<List<MonthlyStats>> getMonthlyStatistics({
    required String userId,
    int months = 12,
  }) async {
    try {
      final records =
          await _db.getMonthlyStats(userId: userId, limit: months);
      return records.map((r) => MonthlyStats.fromMap(r)).toList();
    } catch (e) {
      print('Error fetching monthly stats: $e');
      return [];
    }
  }

  /// Generate health recommendations based on latest statistics
  Future<List<HealthRecommendation>> generateRecommendations({
    required String userId,
  }) async {
    final recommendations = <HealthRecommendation>[];

    try {
      // Get today's stats
      final today = DateTime.now();
      final todayStats = await calculateDailyStats(userId: userId, date: today);

      if (todayStats != null) {
        // Check SpO2 levels
        if (todayStats.minSpo2 != null && todayStats.minSpo2! < 95) {
          recommendations.add(
            HealthRecommendation(
              title: 'Low Oxygen Levels Detected',
              description:
                  'Your oxygen saturation dropped to ${todayStats.minSpo2!.toStringAsFixed(1)}% today.',
              severity: 'critical',
              icon: '🫁',
              actions: [
                'Use your rescue inhaler if needed',
                'Contact your doctor if levels remain low',
                'Monitor oxygen levels closely',
              ],
            ),
          );
        }

        // Check heart rate
        if (todayStats.maxBpm != null && todayStats.maxBpm! > 120) {
          recommendations.add(
            HealthRecommendation(
              title: 'Elevated Heart Rate',
              description:
                  'Your heart rate reached ${todayStats.maxBpm!.toStringAsFixed(0)} bpm today.',
              severity: 'warning',
              icon: '❤️',
              actions: [
                'Try relaxation techniques',
                'Avoid strenuous exercise',
                'Stay hydrated',
              ],
            ),
          );
        }

        // Check breathing rate
        if (todayStats.maxBreathingRate != null &&
            todayStats.maxBreathingRate! > 35) {
          recommendations.add(
            HealthRecommendation(
              title: 'Rapid Breathing Detected',
              description:
                  'Your breathing rate increased to ${todayStats.maxBreathingRate!.toStringAsFixed(0)} breaths/min.',
              severity: 'warning',
              icon: '💨',
              actions: [
                'Practice deep breathing exercises',
                'Use your maintenance inhaler',
                'Rest and reduce activity',
              ],
            ),
          );
        }

        // Check cough frequency
        if (todayStats.coughCount > 10) {
          recommendations.add(
            HealthRecommendation(
              title: 'Frequent Coughing Detected',
              description:
                  'You coughed ${todayStats.coughCount} times today.',
              severity: 'warning',
              icon: '😷',
              actions: [
                'Use your inhaler',
                'Avoid triggers (smoke, cold air)',
                'Stay hydrated',
              ],
            ),
          );
        }

        // Check peak flow
        if (todayStats.minPeakFlow != null && todayStats.minPeakFlow! < 300) {
          recommendations.add(
            HealthRecommendation(
              title: 'Low Peak Flow',
              description:
                  'Your peak flow dropped to ${todayStats.minPeakFlow!.toStringAsFixed(0)} L/min.',
              severity: 'warning',
              icon: '📉',
              actions: [
                'Use your controller inhaler',
                'Rest and avoid strenuous activity',
                'Call your doctor if it doesn\'t improve',
              ],
            ),
          );
        }
      }

      // Get weekly trend
      final weeklyStats = await getWeeklyStatistics(userId: userId, weeks: 1);
      if (weeklyStats.isNotEmpty) {
        final week = weeklyStats.first;

        if (week.redAlerts > 3) {
          recommendations.add(
            HealthRecommendation(
              title: 'Multiple Emergency Alerts This Week',
              description:
                  'You had ${week.redAlerts} red alert events this week.',
              severity: 'critical',
              icon: '🚨',
              actions: [
                'Review your asthma action plan',
                'Schedule a doctor visit',
                'Keep rescue inhaler handy',
              ],
            ),
          );
        }

        if (week.yellowAlerts > 10) {
          recommendations.add(
            HealthRecommendation(
              title: 'Multiple Warning Alerts',
              description:
                  'You had ${week.yellowAlerts} warning events this week.',
              severity: 'warning',
              icon: '⚠️',
              actions: [
                'Identify and avoid triggers',
                'Take medication as prescribed',
                'Schedule a check-up with your doctor',
              ],
            ),
          );
        }
      }

      // Positive reinforcement
      if (recommendations.isEmpty) {
        recommendations.add(
          HealthRecommendation(
            title: 'Great Job! Asthma Well Controlled',
            description: 'Your metrics look good today. Keep up the good work!',
            severity: 'info',
            icon: '✅',
            actions: [
              'Continue taking your medications',
              'Maintain your current routine',
              'Keep monitoring your health',
            ],
          ),
        );
      }
    } catch (e) {
      print('Error generating recommendations: $e');
    }

    return recommendations;
  }

  // Helper: Calculate average
  double? _average(List<double> values) {
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }
}
