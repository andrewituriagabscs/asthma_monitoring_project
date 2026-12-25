# WiFi-Based ESP32 Integration Guide

## Overview
Your Asthma Monitor app now uses **WiFi communication with ESP32** instead of serial ports. This makes it compatible with Android, iOS, Linux, and Windows.

## Features
✅ Auto-discovery of ESP32 devices on local network  
✅ TCP socket communication for real-time data  
✅ BPM (Heart Rate), SpO₂, and Sound Level monitoring  
✅ Offline data queuing with automatic sync  
✅ Cross-platform support (Android, iOS, Linux, Windows)  

---

## Hardware Setup

### Required Components
- **ESP32 Development Board** (e.g., ESP32-WROOM-32)
- **Heart Rate Sensor** (e.g., MAX30102)
- **SpO₂ Sensor** (e.g., MAX30102 - measures both)
- **Sound Level Sensor** (e.g., LM393 microphone module)
- **WiFi Router** (for connectivity)

### Sensor Connections
```
MAX30102 (BPM & SpO2):
  - SDA → GPIO 21
  - SCL → GPIO 22
  - INT → GPIO 25
  - VCC → 3.3V
  - GND → GND

Sound Sensor (LM393):
  - OUT → GPIO 34 (ADC pin)
  - VCC → 5V (or 3.3V with pulldown)
  - GND → GND
```

---

## ESP32 Firmware Setup

### 1. Arduino IDE Configuration
- **Board**: ESP32 Dev Module
- **Upload Speed**: 921600
- **Flash Size**: 4MB
- **Partition Scheme**: Default 4MB with spiffs

### 2. Required Libraries (Arduino IDE)
```
Tools → Manage Libraries → Search for:
- MAX30100_PulseOximeter (by Beat Gfeller)
- Or MAX30102 library of your choice
```

### 3. Upload Firmware
- Open `ESP32_FIRMWARE.ino` in Arduino IDE
- Update WiFi credentials:
  ```cpp
  const char* SSID = "YOUR_SSID";
  const char* PASSWORD = "YOUR_PASSWORD";
  ```
- Select correct COM port
- Upload sketch

### 4. Verify ESP32 is Running
- Open Serial Monitor (115200 baud)
- Look for output like:
  ```
  WiFi connected!
  IP Address: 192.168.1.100
  TCP Server started on port 5000
  ```
- **Note the IP address** - you'll need this in the app

---

## Mobile App Setup

### First Time Setup
1. **Open Asthma Monitor App**
2. **Tap "WiFi Setup"** (in quick action cards or drawer menu)
3. **Choose one of two options:**

#### Option A: Auto-Scan (Recommended)
- Tap "Auto-Scan for ESP32"
- Wait 30 seconds
- Device will appear in list if on same network
- Tap to select, then "Connect to ESP32"

#### Option B: Manual Entry
- Ensure ESP32 is powered and on WiFi
- Enter ESP32 **IP Address** (from Serial Monitor)
- Enter **Port** (default: 5000)
- Tap "Connect to ESP32"

### Connection Confirmation
- Green banner shows "Connected successfully!"
- Go to "Monitor" page to see real-time data
- Data updates every second

---

## Data Format

### TCP Communication Protocol
ESP32 sends data as **JSON** (recommended):
```json
{"bpm": 72, "spo2": 98, "sound": 45}
```

Or **CSV** format (uncomment in firmware):
```
72,98,45
```

### Data Fields
- **bpm**: Heart Rate (beats per minute) - 0-200
- **spo2**: Oxygen Saturation (%) - 0-100
- **sound**: Sound Level (0-100 or raw value)
- **timestamp**: Auto-added by app

---

## Features Implemented

### 1. WiFi Discovery Service
```dart
// Auto-scan network for ESP32 devices
final devices = await discoveryService.scanNetwork();
```

### 2. WiFi Socket Communication
```dart
// Connect and receive real-time data
final connected = await wifiService.connect(
  host: '192.168.1.100',
  port: 5000,
);

wifiService.dataStream.listen((data) {
  print('BPM: ${data['bpm']}, SpO2: ${data['spo2']}');
});
```

### 3. Offline Queue Service
Data is **automatically saved locally** when offline and synced when reconnected.

### 4. Real-time Monitoring Dashboard
- Live BPM, SpO₂, and Sound Level display
- Connection status indicator
- Auto-reconnection on WiFi failure

### 5. Device Persistence
Device details saved in SharedPreferences:
- ESP32 IP address
- Port number
- Device name

---

## Troubleshooting

### "No ESP32 devices found"
✓ Check ESP32 is powered on  
✓ Verify WiFi connection on ESP32 (check Serial Monitor)  
✓ Ensure phone is on **same WiFi network** as ESP32  
✓ Check WiFi network doesn't block device-to-device communication  

### "Connection failed"
✓ Verify IP address and port are correct  
✓ Check ESP32 Serial Monitor for errors  
✓ Ensure TCP server is running on ESP32 (see startup messages)  

### "Data not updating"
✓ Check WiFi connection is stable  
✓ Verify ESP32 is sending data (Serial Monitor shows "Beat!" messages)  
✓ Look for "New client connected" in ESP32 Serial Monitor  
✓ Try manual reconnection (tap "Reconnect" button)  

### "WiFi keeps disconnecting"
✓ Check WiFi signal strength (move closer to router)  
✓ Reduce interference (avoid microwaves, etc.)  
✓ Ensure power supply to ESP32 is stable (use 5V/2A adapter)  

---

## Offline Data Sync

When ESP32 is unreachable:
1. Data is **queued locally** on the device
2. A banner shows "Offline mode"
3. When reconnected, tap "Sync Offline Data" in drawer
4. All queued data syncs to backend automatically

---

## Extending the System

### Adding More Sensors
Update `ESP32_FIRMWARE.ino`:
```cpp
// Add temperature, humidity, etc.
String jsonData = "{\"bpm\":" + String(BPM) + 
                  ",\"spo2\":" + String(SpO2) + 
                  ",\"sound\":" + String(soundLevel) + 
                  ",\"temperature\":" + String(temp) + "}";
```

Update `wifi_service.dart` to parse new fields:
```dart
final parsedData = {
  'bpm': (jsonData['bpm'] ?? 0).toInt(),
  'spo2': (jsonData['spo2'] ?? 0).toInt(),
  'sound': (jsonData['sound'] ?? 0).toDouble(),
  'temperature': (jsonData['temperature'] ?? 0).toDouble(),
  'timestamp': DateTime.now().millisecondsSinceEpoch,
};
```

### Changing Port Number
Update both:
1. **ESP32 firmware**: `const int PORT = 5000;`
2. **WiFiConnectionPage**: Default entry field value

### Using MQTT Instead of TCP
Replace `wifi_service.dart` with MQTT client:
```dart
import 'package:mqtt_client/mqtt_client.dart';
// Implement MQTT connection
```

---

## Security Notes

⚠️ **Current Implementation** (for development):
- No authentication on ESP32
- WiFi should be secure (WPA2/WPA3)
- Suitable for local network only

### For Production
Consider:
- TLS/SSL encryption
- API authentication token
- Rate limiting
- Device certification

---

## Performance Metrics

- **Update Frequency**: Every 1 second
- **Latency**: <100ms (local network)
- **Bandwidth**: ~100 bytes/sec per device
- **Concurrent Devices**: 1 (configured for single ESP32)

---

## App Navigation

### Pages Using WiFi
- **Monitoring Dashboard**: Displays real-time BPM, SpO₂, sound
- **WiFi Connection**: Connect to/discover ESP32 devices
- **History & Charts**: Shows past readings (stored locally)
- **Device Management**: Manage ESP32 connection settings

### Offline Features
- **Offline Queue Service**: Queues data when disconnected
- **Local Database**: SQLite for persistent storage
- **Sync on Connect**: Auto-sync queued data

---

## Next Steps

1. ✅ Upload firmware to ESP32
2. ✅ Connect ESP32 to WiFi
3. ✅ Note ESP32 IP address
4. ✅ Open app and use "WiFi Setup"
5. ✅ View real-time data in "Monitor" page
6. ✅ Explore offline mode by disconnecting WiFi

---

**For support**, check Serial Monitor output on ESP32 and app console logs.
