# Health Analytics Architecture & Data Flow

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                    UI Layer (Flutter)                           │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  HealthAnalyticsPage                                     │  │
│  │  ├─ Daily Tab (DailyStats)                              │  │
│  │  ├─ Weekly Tab (WeeklyStats)                            │  │
│  │  ├─ Monthly Tab (MonthlyStats)                          │  │
│  │  └─ Recommendations Tab (HealthRecommendation)          │  │
│  └──────────────────────────────────────────────────────────┘  │
│                         ▲                                       │
│                         │ (displays)                            │
├─────────────────────────┼───────────────────────────────────────┤
│ Business Logic Layer                │                           │
│                                     │                           │
│  ┌──────────────────────────────────▼──────────────────────┐  │
│  │  HealthAnalyticsService                                │  │
│  │  ├─ calculateDailyStats(userId, date)                 │  │
│  │  ├─ getDailyStatistics(userId)                        │  │
│  │  ├─ getWeeklyStatistics(userId)                       │  │
│  │  ├─ getMonthlyStatistics(userId)                      │  │
│  │  └─ generateRecommendations(userId)                   │  │
│  └──────┬──────────────────────────────┬──────────────────┘  │
│         │                              │                      │
│         └──────────────┬───────────────┘                      │
│                        │ (uses)                               │
├────────────────────────┼──────────────────────────────────────┤
│ Data Layer                           │                        │
│                                      │                        │
│  ┌───────────────────────────────────▼──────────────────┐    │
│  │  DatabaseHelper (SQLite)                             │    │
│  │  ├─ insertDailyStats()                               │    │
│  │  ├─ getDailyStats()                                  │    │
│  │  ├─ insertWeeklyStats()                              │    │
│  │  ├─ getWeeklyStats()                                 │    │
│  │  ├─ insertMonthlyStats()                             │    │
│  │  └─ getMonthlyStats()                                │    │
│  └────────┬─────────────────────────────┬───────────────┘    │
│           │                             │                    │
│           └──────────────┬──────────────┘                    │
│                          │ (stores/retrieves)                │
├──────────────────────────┼────────────────────────────────────┤
│ Persistent Storage                   │                       │
│                                      │                       │
│  ┌───────────────────────────────────▼──────────────────┐    │
│  │  SQLite Database (asthma.db)                         │    │
│  │  ├─ readings (existing)                              │    │
│  │  ├─ daily_stats (NEW)                                │    │
│  │  ├─ weekly_stats (NEW)                               │    │
│  │  └─ monthly_stats (NEW)                              │    │
│  └──────────────────────────────────────────────────────┘    │
│                                                               │
└─────────────────────────────────────────────────────────────────┘
```

## 📊 Data Flow Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                      SENSOR DATA FLOW                               │
└─────────────────────────────────────────────────────────────────────┘

  1. Sensor Collection
  ┌─────────────────┐
  │  ESP32 Device   │
  │  ├─ BPM: 85     │
  │  ├─ SpO2: 96%   │
  │  ├─ Breath: 18  │
  │  └─ Peak: 420   │
  └────────┬────────┘
           │
           ▼ (via WiFi)
           
  2. Local Storage
  ┌──────────────────────┐
  │ LocalDataService     │
  │ insertReading()      │
  └────────┬─────────────┘
           │
           ▼
  ┌──────────────────────┐
  │ readings table       │
  │ (raw sensor data)    │
  └────────┬─────────────┘
           │
           ▼ (daily aggregation)
           
  3. Daily Aggregation
  ┌──────────────────────────────────────┐
  │ HealthAnalyticsService               │
  │ calculateDailyStats()                │
  │                                      │
  │ FROM readings (today)                │
  │ CALCULATE:                           │
  │  - AVG/MIN/MAX BPM                   │
  │  - AVG/MIN/MAX SpO2                  │
  │  - AVG/MIN/MAX Breathing             │
  │  - AVG/MIN/MAX Peak Flow             │
  │  - COUNT coughs                      │
  └────────┬─────────────────────────────┘
           │
           ▼
  ┌──────────────────────┐
  │ daily_stats table    │
  │ (aggregated daily)   │
  └────────┬─────────────┘
           │
           ▼ (weekly aggregation)
           
  4. Weekly Aggregation
  ┌──────────────────────────────────────┐
  │ HealthAnalyticsService               │
  │ (internal weekly calculation)        │
  │                                      │
  │ FROM daily_stats (7 days)            │
  │ CALCULATE:                           │
  │  - Aggregate all metrics             │
  │  - Count yellow/red alerts          │
  └────────┬─────────────────────────────┘
           │
           ▼
  ┌──────────────────────┐
  │ weekly_stats table   │
  │ (aggregated weekly)  │
  └────────┬─────────────┘
           │
           ▼ (monthly aggregation)
           
  5. Monthly Aggregation
  ┌──────────────────────────────────────┐
  │ HealthAnalyticsService               │
  │ (internal monthly calculation)       │
  │                                      │
  │ FROM daily_stats (30 days)           │
  │ CALCULATE:                           │
  │  - Aggregate all metrics             │
  │  - Count alerts for month            │
  │  - Find best/worst days              │
  └────────┬─────────────────────────────┘
           │
           ▼
  ┌──────────────────────┐
  │ monthly_stats table  │
  │ (aggregated monthly) │
  └────────┬─────────────┘
           │
           ▼ (analysis)
           
  6. Recommendation Generation
  ┌──────────────────────────────────────┐
  │ HealthAnalyticsService               │
  │ generateRecommendations()            │
  │                                      │
  │ ANALYZE current metrics:             │
  │ ✓ Check SpO2 levels                  │
  │ ✓ Check heart rate                   │
  │ ✓ Check breathing rate               │
  │ ✓ Check cough frequency              │
  │ ✓ Check peak flow                    │
  │ ✓ Check alert trends                 │
  │                                      │
  │ GENERATE recommendations:            │
  │ - Severity level assignment          │
  │ - Action items creation              │
  │ - Message generation                 │
  └────────┬─────────────────────────────┘
           │
           ▼
  ┌──────────────────────────────────────┐
  │ HealthRecommendation List            │
  │ ├─ Low Oxygen (CRITICAL)             │
  │ ├─ Elevated HR (WARNING)             │
  │ ├─ Rapid Breathing (WARNING)         │
  │ └─ Keep Monitoring (INFO)            │
  └────────┬─────────────────────────────┘
           │
           ▼ (display)
           
  7. User Interface
  ┌───────────────────────────────────────┐
  │ HealthAnalyticsPage                   │
  │ ├─ Daily Tab (cards)                  │
  │ ├─ Weekly Tab (cards)                 │
  │ ├─ Monthly Tab (cards)                │
  │ └─ Recommendations Tab (color-coded)  │
  └───────────────────────────────────────┘
```

## 🔄 Request/Response Flow

```
User Opens Health Analytics Page
        │
        ▼
HealthAnalyticsPage initState()
        │
        ├─ loadData() called
        │
        ├─ Get SharedPreferences → userId
        │
        ├─ HealthAnalyticsService.getDailyStatistics(userId)
        │       │
        │       └─ DatabaseHelper.getDailyStats(userId)
        │               │
        │               └─ Query: SELECT * FROM daily_stats WHERE user_id = ?
        │               │
        │               └─ Return List<Map<String, dynamic>>
        │       │
        │       └─ Parse to List<DailyStats>
        │       │
        │       └─ Return to Page
        │
        ├─ HealthAnalyticsService.getWeeklyStatistics(userId)
        │       │
        │       └─ Similar flow...
        │
        ├─ HealthAnalyticsService.getMonthlyStatistics(userId)
        │       │
        │       └─ Similar flow...
        │
        └─ HealthAnalyticsService.generateRecommendations(userId)
                │
                ├─ calculateDailyStats(today)
                │       │
                │       └─ Query readings for today
                │       │
                │       └─ Calculate averages/min/max
                │       │
                │       └─ Store in daily_stats
                │       │
                │       └─ Return DailyStats object
                │
                ├─ Analyze DailyStats
                │
                ├─ Check each threshold
                │
                ├─ Create HealthRecommendation objects
                │
                └─ Return List<HealthRecommendation>
        │
        ▼
setState() updates UI with all data
        │
        ▼
Page renders with:
├─ Daily tab content
├─ Weekly tab content
├─ Monthly tab content
└─ Recommendations tab content
```

## 💾 Database Schema Relationships

```
readings (existing)
├─ id
├─ temperature
├─ humidity
├─ flex
├─ sound
└─ timestamp
      │
      ├──────────────────────┐
      │ (aggregated into)    │
      ▼                      ▼
   daily_stats          weekly_stats
   ├─ user_id          ├─ user_id
   ├─ stat_date        ├─ week_start
   ├─ avg_bpm          ├─ week_end
   ├─ min_bpm          ├─ avg_bpm
   ├─ max_bpm          ├─ (all metrics)
   ├─ avg_spo2         ├─ yellow_alert_count
   ├─ (all metrics)    ├─ red_alert_count
   ├─ cough_count      └─ ...
   ├─ readings_count       │
   └─ ...                  │
      │                    │
      └───────────┬────────┘
                  │
         (further aggregated)
                  │
                  ▼
            monthly_stats
            ├─ user_id
            ├─ month_year
            ├─ avg_bpm
            ├─ (all metrics)
            ├─ yellow_alert_count
            ├─ red_alert_count
            ├─ best_day_date
            ├─ worst_day_date
            └─ ...
```

## 🎯 Class Hierarchy

```
HealthAnalyticsService
├─ DailyStats
│  ├─ date: String
│  ├─ avgBpm: double?
│  ├─ minBpm: double?
│  ├─ maxBpm: double?
│  ├─ avgSpo2: double?
│  ├─ minSpo2: double?
│  ├─ maxSpo2: double?
│  ├─ avgBreathingRate: double?
│  ├─ minBreathingRate: double?
│  ├─ maxBreathingRate: double?
│  ├─ avgPeakFlow: double?
│  ├─ minPeakFlow: double?
│  ├─ maxPeakFlow: double?
│  ├─ coughCount: int
│  ├─ readingsCount: int
│  └─ fromMap(Map): DailyStats
│
├─ WeeklyStats
│  ├─ weekStart: String
│  ├─ weekEnd: String
│  ├─ (all metrics like DailyStats)
│  ├─ yellowAlerts: int
│  ├─ redAlerts: int
│  └─ fromMap(Map): WeeklyStats
│
├─ MonthlyStats
│  ├─ monthYear: String
│  ├─ (all metrics like DailyStats)
│  ├─ yellowAlerts: int
│  ├─ redAlerts: int
│  ├─ bestDay: String?
│  ├─ worstDay: String?
│  └─ fromMap(Map): MonthlyStats
│
└─ HealthRecommendation
   ├─ title: String
   ├─ description: String
   ├─ severity: String
   ├─ icon: String
   └─ actions: List<String>
```

## 🔀 Service Integration Points

```
HealthAnalyticsService
        │
        ├─ uses LocalDataService
        │  └─ getReadingsByDateRange()
        │     └─ get raw sensor data
        │
        ├─ uses DatabaseHelper
        │  ├─ insertDailyStats()
        │  ├─ getDailyStats()
        │  ├─ insertWeeklyStats()
        │  ├─ getWeeklyStats()
        │  ├─ insertMonthlyStats()
        │  └─ getMonthlyStats()
        │
        └─ creates SensorReading objects
           └─ from raw data in LocalDataService
           
HealthAnalyticsPage
        │
        ├─ uses HealthAnalyticsService
        │  ├─ calculateDailyStats()
        │  ├─ getDailyStatistics()
        │  ├─ getWeeklyStatistics()
        │  ├─ getMonthlyStatistics()
        │  └─ generateRecommendations()
        │
        ├─ uses SharedPreferences
        │  └─ getString('user_id')
        │
        └─ displays models
           ├─ DailyStats
           ├─ WeeklyStats
           ├─ MonthlyStats
           └─ HealthRecommendation
```

## 📱 Widget Tree Structure

```
HealthAnalyticsPage (StatefulWidget)
├─ Scaffold
│  ├─ AppBar
│  │  └─ TabBar (4 tabs)
│  │     ├─ Daily
│  │     ├─ Weekly
│  │     ├─ Monthly
│  │     └─ Recommendations
│  │
│  └─ TabBarView (4 tabs)
│     │
│     ├─ Daily Tab
│     │  └─ ListView.builder
│     │     └─ DailyStatCard
│     │        ├─ Title (date)
│     │        └─ StatRow (metric, value, range) x5
│     │
│     ├─ Weekly Tab
│     │  └─ ListView.builder
│     │     └─ WeeklyStatCard
│     │        ├─ Title (week range)
│     │        └─ StatRow (metric, value, range) x6
│     │
│     ├─ Monthly Tab
│     │  └─ ListView.builder
│     │     └─ MonthlyStatCard
│     │        ├─ Title (month)
│     │        └─ StatRow (metric, value, range) x7
│     │
│     └─ Recommendations Tab
│        └─ ListView.builder
│           └─ RecommendationCard
│              ├─ Header (icon + title + description)
│              ├─ Divider
│              └─ Actions (CheckCircle + action text) x3-4
```

---

**This architecture provides**:
- ✅ Clear separation of concerns
- ✅ Scalable data model
- ✅ Efficient database queries
- ✅ Responsive UI updates
- ✅ Easy to test and maintain
- ✅ Ready for future enhancements

**Date**: January 16, 2026
