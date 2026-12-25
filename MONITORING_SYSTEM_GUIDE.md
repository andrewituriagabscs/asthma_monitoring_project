# Real-Time Asthma Monitoring System - Implementation Guide

## 🫁 System Overview

This is a complete real-time asthma monitoring system that integrates ESP32 sensor data with a Flutter mobile app, providing:
- **Live vital signs monitoring** (breathing rate, SpO₂, heart rate, peak flow)
- **Automatic level classification** (Green/Yellow/Red - Well-Controlled/Warning/Emergency)
- **Multi-platform device support** (Bluetooth, WiFi, USB)
- **Emergency alerts** with quick-dial and SMS/email notifications
- **Real-time data logging** for medical history

---

## 📊 3-Level Alert System

### Level 1: 🟢 GREEN - Well-Controlled
**Thresholds:**
- SpO₂ ≥ 95%
- Breathing Rate ≤ 20/min
- Peak Flow ≥ 80% of personal best
- No wheezing/cough detected

**User Actions:**
- Daily care + prevention tips
- Continue controller medication
- Maintain normal activities
- Stay hydrated

**No emergency action required**

---

### Level 2: 🟡 YELLOW - Warning (Mild to Moderate Exacerbation)
**Thresholds:**
- SpO₂: 90-94%
- Breathing Rate: 20-30/min
- Peak Flow: 50-79% of personal best
- Mild wheezing/cough detected
- Chest tightness

**Immediate First Aid (System Displays):**
1. Use rescue inhaler → 2 puffs, wait 5-10 minutes
2. Sit upright, stay calm
3. Avoid physical exertion
4. Move away from triggers
5. Recheck after 15 minutes

**If no improvement → Escalate to Level 3**

---

### Level 3: 🔴 RED - Emergency (Severe/Critical)
**Thresholds:**
- SpO₂ < 90%
- Breathing Rate > 40/min (severe distress)
- Peak Flow < 50% of personal best
- Severe shortness of breath
- Silent chest / loud wheezing
- Using neck/chest muscles to breathe

**Emergency Actions:**
1. Use rescue inhaler 4-10 puffs (with spacer)
2. Sit upright (NOT lying down)
3. **CALL EMERGENCY SERVICES IMMEDIATELY**
4. Notify emergency contact
5. Go to nearest hospital

**⛔ DO NOT WAIT FOR IMPROVEMENT**

---

## 🔧 Technical Architecture

### Core Services

#### 1. **SensorDataService** (`lib/services/sensor_data_service.dart`)
Manages real-time sensor data collection and classification.

**Initialization:**
```dart
final sensorService = SensorDataService();
await sensorService.initialize(
  userId: 'user123',
  deviceId: 'esp32_001',
  deviceIp: '192.168.1.100',  // ESP32 WiFi address
  personalBestPeakFlow: 400.0, // User's baseline
);

// Start monitoring (polls every 2 seconds by default)
await sensorService.startMonitoring();

// Listen to sensor data
sensorService.sensorStream.listen((reading) {
  print('Level: ${reading.levelNumber}, Status: ${reading.levelStatus}');
});

// Listen to alert level changes
sensorService.levelChangeStream.listen((newLevel) {
  // Show alert UI when level changes
});
```

**Features:**
- Polls ESP32 via HTTP GET `/api/sensor/latest`
- Classifies data into Level 1/2/3
- Broadcasts readings to listeners
- Saves all data to local storage
- Auto-detects alert level changes

**Data Format from ESP32:**
```json
{
  "breathing_rate": 18,
  "spo2": 96.5,
  "heart_rate": 72,
  "peak_flow": 380,
  "cough_detected": false,
  "timestamp": "2026-01-07T10:30:00Z"
}
```

---

#### 2. **AlertService** (`lib/services/alert_service.dart`)
Manages emergency notifications and user actions.

**Usage:**
```dart
final alertService = AlertService();

// Send emergency SMS
await alertService.sendEmergencySMS(
  phoneNumber: '+1234567890',
  message: '🚨 Emergency: Severe asthma attack detected. Calling 911.',
);

// Make emergency call
await alertService.callEmergency(phoneNumber: '911');

// Send email alert
await alertService.sendEmergencyEmail(
  emailAddress: 'caregiver@example.com',
  subject: '🚨 Emergency Alert: Asthma Attack',
  body: 'Patient experiencing severe asthma attack. SpO₂: 85%, Peak Flow: 40%',
);

// Get alert suggestions
List<String> actions = alertService.getActionSuggestions(2); // Level 2 actions
```

---

#### 3. **Profile Service Updates** (`lib/services/profile_service.dart`)
Now includes emergency contact and peak flow baseline.

**New Profile Fields:**
```dart
UserProfile(
  // ... existing fields ...
  emergencyContactName: 'John Doe',
  emergencyContactNumber: '+1-555-123-4567',
  emergencyContactEmail: 'john@example.com',
  personalBestPeakFlow: 400.0, // User's peak flow baseline
);
```

---

#### 4. **LocalDataService Updates** (`lib/services/local_data_service.dart`)
Now logs all sensor readings for medical history.

**New Methods:**
```dart
// Insert sensor reading
await _dataService.insertReading(sensorReading);

// Get recent readings (last 50 by default)
List<SensorReading> readings = await _dataService.getReadings(limit: 100);

// Get readings for date range
List<SensorReading> dailyReadings = await _dataService.getReadingsByDateRange(
  DateTime(2026, 1, 7),
  DateTime(2026, 1, 8),
);

// Clear old readings (older than 30 days)
await _dataService.clearOldReadings(olderThanDays: 30);
```

---

## 📱 UI Components Required

### 1. **Monitoring Dashboard Page**
- Real-time vital signs display
- Large level indicator (Green/Yellow/Red)
- Current reading: breathing, SpO₂, pulse, peak flow
- Last updated timestamp
- Quick action buttons

### 2. **Alert Modal Popup**
Displays when level changes:
- Alert icon (🟢/🟡/🔴)
- Status message
- List of action steps
- Quick action buttons (Close / Call Emergency / View History)

### 3. **Alert Banner**
Persistent top banner showing current alert level with color-coded background.

### 4. **Sound Alarm**
Play alarm sound for Level 2 and Level 3 alerts:
- Level 2: Warning beep (2 times)
- Level 3: Continuous alarm + vibration

### 5. **Real-Time Graph**
- 30-minute rolling chart
- Lines for: SpO₂, breathing rate, pulse
- Color-coded zones (green/yellow/red)
- Touch to see exact values

### 6. **History Page**
- All readings with timestamps
- Filter by date range
- Export as CSV for doctor
- Statistics: average, min, max values

---

## 🔌 ESP32 Connection Options

### Option 1: WiFi (Recommended)
ESP32 hosted on local network (192.168.x.x)
- **Endpoint:** `http://{ESP32_IP}:5000/api/sensor/latest`
- **Pros:** Cross-platform, no special drivers, wireless
- **Cons:** Requires WiFi network

### Option 2: Bluetooth
Direct Bluetooth connection (future enhancement)
- **Pros:** Works without WiFi, lower latency
- **Cons:** Requires Bluetooth permissions, platform-specific

### Option 3: USB Serial
Direct USB connection via serial (future enhancement)
- **Pros:** Most reliable, no WiFi needed
- **Cons:** Limited to devices with USB OTG

---

## 🎯 Implementation Checklist

- [x] SensorReading model with level classification
- [x] SensorDataService for real-time polling
- [x] AlertService for notifications
- [x] Profile updates (emergency contact + peak flow)
- [x] LocalDataService sensor logging
- [ ] Monitoring Dashboard Page UI
- [ ] Alert Modal Popup
- [ ] Alert Banner
- [ ] Sound alarm integration
- [ ] Real-time graph display
- [ ] History page with statistics
- [ ] ESP32 WiFi communication testing

---

## 🚀 Quick Start (Integration Steps)

### Step 1: Update Profile Page
Add emergency contact and peak flow fields to profile editing.

### Step 2: Create Monitoring Page
Display real-time sensor data with live updates.

### Step 3: Add Alert UI
Modal popup + banner + sound for level changes.

### Step 4: Connect to ESP32
Provide device IP/port in device management.

### Step 5: Test with Mock Data
Manually submit readings to test alert system.

---

## 📝 Example: Complete Alert Flow

```dart
// 1. Initialize
final sensorService = SensorDataService();
await sensorService.initialize(
  userId: _userId,
  deviceId: 'esp32_01',
  deviceIp: '192.168.1.100',
  personalBestPeakFlow: 400,
);

// 2. Start monitoring
await sensorService.startMonitoring();

// 3. Listen for alerts
sensorService.levelChangeStream.listen((newLevel) {
  if (newLevel == 3) {
    // EMERGENCY - Show critical alert
    _showEmergencyModal();
    _playAlarmSound();
    
    // Auto-notify emergency contact
    final profile = await _profileService.getUserProfile(_userId);
    if (profile?.emergencyContactNumber != null) {
      await AlertService().callEmergency(
        phoneNumber: profile!.emergencyContactNumber!,
      );
    }
  } else if (newLevel == 2) {
    // WARNING - Show yellow alert
    _showWarningBanner();
  }
});

// 4. Real-time display
sensorService.sensorStream.listen((reading) {
  setState(() {
    currentReading = reading;
    _updateGraph(reading);
  });
});
```

---

## 🔐 Data Privacy & Security

- ✅ All sensor data stored locally with user-specific keys
- ✅ Multi-account support with complete data isolation
- ✅ Emergency contact info encrypted in profile
- ✅ Data can be exported with permission only
- ✅ Old data auto-purged after 30 days

---

## 📞 Emergency Contact Integration

When Level 3 (Emergency) is detected:

1. **Modal Alert** displays immediately
2. **Big Red "CALL NOW" Button** → dials emergency contact automatically
3. **Auto SMS** → sends "🚨 Emergency: Severe asthma attack detected" message
4. **Email Notification** → notifies caregivers with readings
5. **Sound Alarm** → continuous alert with vibration

---

## ✅ System Status

**Completed:**
- ✅ Sensor data models
- ✅ Real-time monitoring service
- ✅ Alert classification logic
- ✅ Emergency notification system
- ✅ Data logging infrastructure
- ✅ Profile extensions

**Ready to Implement:**
- Dashboard UI with real-time graph
- Alert popup/banner/sound
- Device connection page
- History analytics

**Next Phase:**
- ESP32 firmware integration
- Bluetooth/USB support
- Push notifications
- Cloud backup

---

## 📚 Resources

- **ESP32 Sensor Data Format:** See SensorReading.fromJson()
- **Alert Logic:** See AsthmaThresholds.classifyLevel()
- **Data Storage:** See LocalDataService sensor methods
- **Emergency Actions:** See AlertService.getActionSuggestions()
