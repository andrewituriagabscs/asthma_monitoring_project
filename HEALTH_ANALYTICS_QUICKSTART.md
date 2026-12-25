# Health Analytics Quick Start Guide

## What Was Added?

A comprehensive **Health Analytics & Insights** system that tracks your asthma health metrics and provides intelligent recommendations.

## 🎯 Key Features

### 1. **Daily Analytics**
- Track your daily health metrics with averages, min/max values
- Includes: Heart Rate, SpO₂, Breathing Rate, Peak Flow
- Cough count and total readings tracked
- Last 30 days of data available

### 2. **Weekly Analytics**  
- See 12-week trends
- Weekly alert count (yellow warnings, red critical)
- Helps identify patterns across weeks

### 3. **Monthly Analytics**
- 12-month historical view
- Best and worst days identified
- Long-term trend analysis

### 4. **Smart Recommendations**
Automatic, AI-generated health advice including:
- ❤️ Heart rate alerts
- 🫁 Low oxygen warnings  
- 💨 Breathing irregularities
- 😷 Frequent cough alerts
- 📊 Peak flow concerns
- 🚨 Multiple alert warnings
- ✅ Positive wellness messages

Each recommendation includes:
- Severity level (Info/Warning/Critical)
- Clear description
- 3-4 specific recommended actions

## 📱 How to Access

### Option 1: Quick Action Button
1. Open the app to **HomePage**
2. Tap the **"📊 Analytics"** button in the quick actions grid
3. Select the tab you want (Daily/Weekly/Monthly/Recommendations)

### Option 2: Drawer Menu
1. Open **HomePage**
2. Tap menu icon (hamburger menu)
3. Find **"Health Analytics"** under "Health Management"
4. Tap to open

### Option 3: Direct Navigation
From anywhere in the app, navigate to `/health_analytics` route

## 📊 What Each Tab Shows

### Daily Tab
```
Last 30 Days of Daily Stats

Example Daily Card:
2026-01-16
❤️ Heart Rate: 78 bpm (min: 72 - max: 85)
🫁 SpO₂: 96.5% (min: 95.2% - max: 98%)
💨 Breathing: 18 br/min (min: 16 - max: 20)
📊 Peak Flow: 420 L/min (min: 410 - max: 440)
😷 Coughs: 2 times (12 readings)
```

### Weekly Tab
```
Last 12 Weeks of Weekly Stats

Example Weekly Card:
Week of 2026-01-09
❤️ Heart Rate: 77 bpm (min: 68 - max: 92)
🫁 SpO₂: 96.2% (min: 94.1% - max: 98%)
💨 Breathing: 17.5 br/min (min: 15 - max: 25)
📊 Peak Flow: 425 L/min (min: 400 - max: 450)
😷 Coughs: 12 times (84 readings)
🚨 Alerts: 2 ⚠️ 0 🔴
```

### Monthly Tab
```
Last 12 Months of Monthly Stats

Example Monthly Card:
2026-01
❤️ Heart Rate: 76 bpm (min: 65 - max: 95)
🫁 SpO₂: 96.4% (min: 93% - max: 98%)
💨 Breathing: 18 br/min (min: 14 - max: 30)
📊 Peak Flow: 430 L/min (min: 390 - max: 460)
😷 Coughs: 45 times (312 readings)
🚨 Alerts: 8 ⚠️ 1 🔴
📈 Best Day: 2026-01-14
📈 Worst Day: 2026-01-08
```

### Recommendations Tab
```
AI-Generated Health Advice

Example Recommendations:

🫁 Low Oxygen Levels Detected [CRITICAL]
Your oxygen saturation dropped to 92.0% today.
Recommended Actions:
✓ Use your rescue inhaler if needed
✓ Contact your doctor if levels remain low
✓ Monitor oxygen levels closely

❤️ Elevated Heart Rate [WARNING]
Your heart rate reached 125 bpm today.
Recommended Actions:
✓ Try relaxation techniques
✓ Avoid strenuous exercise
✓ Stay hydrated

✅ Great Job! Asthma Well Controlled [INFO]
Your metrics look good today. Keep up the good work!
Recommended Actions:
✓ Continue taking your medications
✓ Maintain your current routine
✓ Keep monitoring your health
```

## 🔄 How It Works

1. **Data Collection**: Your device sensors record health metrics
2. **Storage**: Readings stored in local database
3. **Calculation**: At end of day, daily statistics are calculated
4. **Aggregation**: Weekly/monthly stats aggregate daily data
5. **Analysis**: System analyzes patterns and trends
6. **Recommendations**: AI generates personalized health advice
7. **Visualization**: You view everything in Health Analytics page

## ✨ Example Workflow

```
User starts monitoring asthma
↓
Sensor records: BPM 85, SpO2 95%, Breathing 18
↓
Multiple readings throughout day
↓
End of day: Daily stats calculated
  - Average BPM: 82
  - Average SpO2: 96%
  - Average Breathing: 17
↓
Recommendations generated based on data
↓
User opens Health Analytics
↓
User reviews daily/weekly/monthly trends
↓
User sees personalized recommendations
↓
User takes recommended actions
↓
Health improves, trends show positive change
```

## 📈 Normal Health Ranges

| Metric | Good | Warning | Critical |
|--------|------|---------|----------|
| Heart Rate | 60-100 bpm | 100-120 | >120 |
| SpO₂ | >95% | 90-95% | <90% |
| Breathing | 12-20 /min | 20-35 | >40 |
| Peak Flow | >80% baseline | 60-80% | <50% |

## 🎨 Color Coding

- 🟢 **Green**: Info/Tips - Everything looking good
- 🟡 **Yellow**: Warning - Monitor closely, take action
- 🔴 **Red**: Critical - Requires immediate attention

## 💡 Tips for Best Results

1. **Enable continuous monitoring** - More readings = better analytics
2. **Check daily** - See your metrics refresh throughout the day
3. **Review weekly** - Spot patterns and trends
4. **Act on recommendations** - Follow suggestions for better health
5. **Share with doctor** - Print or screenshot for medical visits
6. **Track triggers** - Correlate events with spikes in metrics

## 🆘 When to Seek Medical Help

- SpO₂ consistently below 95%
- Multiple red alerts in one week
- Heart rate frequently >120 bpm
- Breathing rate above 40 breaths/min
- Peak flow <50% of your baseline
- Recommendations say "Contact your doctor"

## 📱 Database

The app uses three database tables:
- **daily_stats**: Daily statistics (last 30 days usually)
- **weekly_stats**: Weekly aggregates (last 12 weeks)
- **monthly_stats**: Monthly summaries (up to 12 months)

All data stored locally on your device for privacy.

## 🚀 Getting Started

### First Time Use
1. Open the app and start monitoring
2. Record at least a few readings
3. Wait for the day to end (or manually access analytics)
4. Navigate to Health Analytics
5. Check your stats and recommendations!

### Daily Routine
1. **Morning**: Check yesterday's daily stats
2. **Throughout day**: Monitor real-time metrics
3. **Evening**: Review today's daily stats and recommendations
4. **Weekly**: Check weekly trends and alert counts
5. **Monthly**: Analyze long-term progress

## 🎯 Next Steps

1. ✅ Start using Health Analytics
2. ✅ Review your daily metrics
3. ✅ Follow recommendations
4. ✅ Track improvements over time
5. ✅ Share data with your doctor

---

**Need Help?** See `HEALTH_ANALYTICS_GUIDE.md` for detailed documentation
**Questions?** Check `IMPLEMENTATION_SUMMARY_ANALYTICS.md` for technical details

---

**Status**: ✅ Ready to Use
**Date**: January 16, 2026
