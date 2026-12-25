# Health Analytics & Insights Feature Guide

## Overview

The Health Analytics feature provides comprehensive tracking and analysis of your asthma health metrics across different time periods (Daily, Weekly, Monthly) with personalized recommendations.

## Features

### 1. **Daily Statistics**
Tracks your daily health metrics including:
- **Heart Rate (BPM)**: Average, minimum, and maximum
- **Blood Oxygen (SpO₂)**: Average, minimum, and maximum  
- **Breathing Rate**: Average, minimum, and maximum breaths per minute
- **Peak Flow**: Average, minimum, and maximum (L/min)
- **Cough Detection**: Number of cough events and total readings for the day

### 2. **Weekly Statistics**
Aggregates data for the entire week showing:
- All daily metrics (average, min, max)
- Cough count for the week
- Total readings recorded
- **Alert Summary**: Count of yellow (warning) and red (critical) alert events

### 3. **Monthly Statistics**
Provides comprehensive monthly overview with:
- All weekly metrics aggregated
- Total readings and cough events
- Alert counts (yellow and red)
- **Best Day**: Date with best health metrics
- **Worst Day**: Date with worst health metrics

### 4. **Intelligent Recommendations**
The system automatically generates personalized health recommendations based on:
- SpO₂ levels (alerts if below normal ranges)
- Heart rate anomalies (elevated or concerning patterns)
- Breathing rate irregularities (rapid breathing detected)
- Cough frequency (frequent coughing patterns)
- Peak flow variations
- Weekly/Monthly alert trends

#### Recommendation Severity Levels:
- **🟢 Green (Info)**: General wellness tips and positive feedback
- **🟡 Yellow (Warning)**: Monitor closely, consider preventive actions
- **🔴 Red (Critical)**: Immediate attention needed, contact doctor

## How to Use

### Accessing Health Analytics
1. **From Homepage**: Click the "📊 Analytics" button in the Quick Actions grid
2. **From Drawer Menu**: Select "Health Analytics" under "Health Management" section

### Navigating Tabs

#### Daily Tab
- Shows the last 30 days of daily statistics
- Scroll up to see more recent data
- Each day card displays:
  - All vital metrics (average values)
  - Min/Max ranges for each metric
  - Cough count and reading count

#### Weekly Tab
- Shows the last 12 weeks
- Includes alert event counts
- Helps identify patterns over weeks

#### Monthly Tab
- Shows up to 12 months of data
- Highlights best and worst days
- Great for long-term trend analysis

#### Recommendations Tab
- Updates automatically based on current data
- Shows severity-coded recommendations
- Lists specific actions to take
- Example categories:
  - Low Oxygen Levels
  - Elevated Heart Rate
  - Rapid Breathing
  - Frequent Coughing
  - Low Peak Flow
  - Multiple Alerts

## Database Structure

### Daily Stats Table (`daily_stats`)
```sql
- user_id: User identifier
- stat_date: Date (YYYY-MM-DD)
- avg_bpm, min_bpm, max_bpm: Heart rate statistics
- avg_spo2, min_spo2, max_spo2: Oxygen saturation
- avg_breathing_rate, min_breathing_rate, max_breathing_rate: Breathing
- avg_peak_flow, min_peak_flow, max_peak_flow: Peak flow
- cough_count: Number of cough events
- readings_count: Total readings for the day
```

### Weekly Stats Table (`weekly_stats`)
```sql
- user_id: User identifier
- week_start, week_end: Week date range
- All BPM, SpO2, breathing rate, peak flow statistics
- cough_count, readings_count: Totals
- yellow_alert_count: Warning events
- red_alert_count: Critical events
```

### Monthly Stats Table (`monthly_stats`)
```sql
- user_id: User identifier
- month_year: Month in format (YYYY-MM)
- All BPM, SpO2, breathing rate, peak flow statistics
- cough_count, readings_count: Totals
- yellow_alert_count, red_alert_count: Alert counts
- best_day_date, worst_day_date: Best/worst performing days
```

## Health Metrics Reference

### Normal Ranges
| Metric | Normal Range | Warning | Critical |
|--------|-------------|---------|----------|
| Heart Rate (BPM) | 60-100 | 100-120 | >120 |
| SpO₂ (%) | >95% | 90-95% | <90% |
| Breathing Rate | 12-20 | 20-35 | >40 |
| Peak Flow | >80% personal best | 60-80% | <50% |

### When to Contact Your Doctor
- SpO₂ consistently below 95%
- Multiple red alert events in a week
- Heart rate frequently above 120 bpm
- Breathing rate above 40 breaths/min
- Peak flow below 50% of your personal best
- Frequent coughing (>10 events per day)

## API/Service Reference

### HealthAnalyticsService

#### Methods

**Calculate Daily Stats**
```dart
Future<DailyStats?> calculateDailyStats({
  required String userId,
  required DateTime date,
})
```

**Get Statistics**
```dart
Future<List<DailyStats>> getDailyStatistics({
  required String userId,
  int days = 30,
})

Future<List<WeeklyStats>> getWeeklyStatistics({
  required String userId,
  int weeks = 12,
})

Future<List<MonthlyStats>> getMonthlyStatistics({
  required String userId,
  int months = 12,
})
```

**Generate Recommendations**
```dart
Future<List<HealthRecommendation>> generateRecommendations({
  required String userId,
})
```

## Data Models

### DailyStats
```dart
class DailyStats {
  final String date;
  final double? avgBpm, minBpm, maxBpm;
  final double? avgSpo2, minSpo2, maxSpo2;
  final double? avgBreathingRate, minBreathingRate, maxBreathingRate;
  final double? avgPeakFlow, minPeakFlow, maxPeakFlow;
  final int coughCount;
  final int readingsCount;
}
```

### HealthRecommendation
```dart
class HealthRecommendation {
  final String title;
  final String description;
  final String severity; // 'info', 'warning', 'critical'
  final String icon;
  final List<String> actions;
}
```

## Best Practices

1. **Regular Monitoring**: Check your analytics at least weekly
2. **Pattern Recognition**: Look for trends over time, not individual readings
3. **Action on Alerts**: Follow recommendations immediately for critical alerts
4. **Doctor Check-ins**: Share your analytics with your healthcare provider
5. **Medication Tracking**: Correlate metrics with your medication schedule

## Troubleshooting

### No Data Showing
- Ensure you have recorded sensor readings
- Check that the date range has data
- Verify user_id is correctly set

### Recommendations Not Updating
- Refresh the page (pull down to refresh)
- Ensure new sensor readings are being recorded
- Check that health thresholds are configured

### Missing Days
- Days with no readings won't show in daily stats
- This is normal and expected for days without monitoring

## Future Enhancements

Planned features for future updates:
- Trend analysis and predictions
- Medication compliance tracking
- Trigger pattern analysis
- Export analytics to PDF
- Integration with healthcare providers
- Machine learning-based predictions
- Wearable device integration

---

**Last Updated**: January 2026
**Version**: 1.0
