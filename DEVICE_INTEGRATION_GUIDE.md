# Device Integration - Complete Setup Guide

## Overview
Successfully integrated device functionality from the updated folder into your main asthma_monitoring system. The device can now communicate via serial connection to detect vitals and breathing patterns.

## What Was Integrated

### 1. **New Dependencies Added**
Added to `pubspec.yaml`:
- `flutter_libserialport: ^0.3.0` - Serial communication with ESP32 device
- `flutter_blue_plus: 1.25.0` - Bluetooth support (available for future use)

### 2. **New Files Created**

#### `lib/device_detection_page.dart` (538 lines)
Complete device detection interface with:
- **Serial Port Connection**: Auto-detect and connect to available COM ports
- **Microphone Data Collection**: 15-second collection with spike detection
  - Displays real-time waveform chart
  - Detects breathing patterns via spike analysis
  - Severity levels: Normal, Mild, Moderate, Severe
- **Vitals Data Collection**: 30-second collection of vital signs
  - Real-time BPM (Heart Rate) display with circular progress
  - Real-time SpO₂ (Oxygen Saturation) display with circular progress
  - Visual progress bars
- **Results Tab**: Combined analysis with recommendations
  - Overall risk level calculation
  - Medical recommendations based on readings
  - Try Again button for re-testing

**Key Features**:
- Tabbed interface (Microphone, Vitals, Results)
- Port dropdown selection
- Connect/Disconnect buttons
- Real-time data streaming from device
- Reset individual sections (Mic or Vitals only)
- Guards against concurrent collection attempts

#### `lib/services/device_data_service.dart`
Singleton service for vital signs data management:
- BPM data storage and averaging
- SpO₂ data storage and averaging
- Completion checking (120 samples = 2 minutes)
- Data clearing functionality

### 3. **Updated Existing Files**

#### `lib/main.dart`
- Added import for `device_detection_page.dart`
- Added route: `'/device_detection': (_) => const DeviceDetectionPage()`
- Available via `Navigator.pushNamed(context, '/device_detection')`

#### `lib/homepage.dart`
- Replaced "Add Trigger" button with "Device Check" button
  - Icon: `Icons.devices_outlined`
  - Color: Teal
  - Route: `/device_detection`
- Added "Device Check" to drawer menu
- Quick access to device vitals collection

## Device Communication Protocol

### Serial Configuration
- **Baudrate**: 115200
- **Data Bits**: 8
- **Stop Bits**: 1
- **Parity**: None

### Data Format
The device sends data in the following formats:

**Microphone Data**:
```
M:<value>
```
Example: `M:1024`

**Vitals Data**:
```
V:<bpm>,<spo2>
```
Example: `V:78,98`

## Device Detection Algorithm

### Microphone Analysis
- Collects 200 samples maximum over 15 seconds
- Analyzes spike patterns (window size: 10 samples ≈ 0.5 seconds)
- Spike threshold: 400 units
- Breathing levels:
  - **Normal**: 0-1 spikes
  - **Mild**: 1-20 spikes
  - **Moderate**: 20-50 spikes
  - **Severe**: 50+ spikes

### Overall Risk Assessment
Based on combined vital signs:
- **Level 1 (Normal)**: BPM 60-100, SpO₂ ≥95%, Breathing Normal
- **Level 2 (Monitor)**: BPM 70-90, SpO₂ ≥95%, Breathing Moderate
- **Level 3 (High Risk)**: BPM <60 or >100, SpO₂ <90, Breathing Severe

## How to Use the Device Feature

### From Homepage
1. Click "Device Check" button in Quick Actions grid
2. Device Detection page opens

### From Drawer Menu
1. Open drawer (swipe left or menu icon)
2. Tap "Device Check"
3. Device Detection page opens

### Using Device Detection
1. **Select Port**: Choose your device's COM port from dropdown
2. **Connect**: Click "Connect" button
3. **Microphone Test**:
   - Click "Start Mic" button
   - Wait 15 seconds for collection
   - View waveform chart with spike detection
   - Breathing level appears automatically
4. **Vitals Test**:
   - Click "Start Vitals" button
   - Wait 30 seconds for collection
   - View BPM and SpO₂ in circular progress indicators
5. **View Results**:
   - Switch to "Results" tab
   - See combined analysis
   - Get health recommendations
6. **Try Again**:
   - Individual reset buttons available
   - Or start fresh test

## Build Status
✅ **0 Compilation Errors**
✅ **All dependencies resolved**
✅ **Ready for testing**

## Testing Checklist

- [ ] Device connects via serial port
- [ ] Microphone data displays in chart
- [ ] Breathing level detected correctly
- [ ] Vitals display BPM and SpO₂
- [ ] Results tab shows recommendations
- [ ] Device Check accessible from homepage
- [ ] Device Check accessible from drawer
- [ ] Navigation works correctly
- [ ] No crashes during testing
- [ ] Data resets properly

## Files Modified Summary

### New Files (Created)
- `lib/device_detection_page.dart` - Device UI and logic
- `lib/services/device_data_service.dart` - Data management

### Modified Files
- `pubspec.yaml` - Added device communication packages
- `lib/main.dart` - Added route and import
- `lib/homepage.dart` - Added device detection button and menu item

### Analysis Results
- Total lines analyzed: 1000+
- Compilation errors: 0
- Integration status: ✅ Complete
- Ready to test: ✅ Yes

## Next Steps

1. **Connect your ESP32 device** via USB
2. **Run the app**: `flutter run -d windows` (or your target platform)
3. **Test Device Detection** feature
4. **Verify serial communication** works
5. **Validate algorithm** results match expected outputs
6. **Android/iOS builds** (when ready)

## Notes

- Device data is collected in real-time and displayed live
- Both microphone and vitals must complete for results analysis
- Individual sections can be reset without losing the other
- Connection is maintained until explicitly disconnected
- App automatically handles malformed serial data

---

**Status**: ✅ Ready for Testing
**Integrated**: January 7, 2026
**From Source**: (Updated)asthma_monitoring_project
