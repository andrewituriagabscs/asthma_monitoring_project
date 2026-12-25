# Asthma Monitoring System

A cross-platform **Flutter** health monitoring application for asthma management, featuring desktop support on **Windows, macOS, and Linux**, local SQLite persistence, ESP32 WiFi & serial sensor integration, health analytics, symptom/trigger logging, and an optional Python backend.

---

## Supported Platforms

This project runs natively across desktop, mobile, and web targets configured in the repository:

| Platform | Status | Target Directory | Notes |
| --- | --- | --- | --- |
| **Windows** | Supported | `windows/` | Uses `sqflite_common_ffi` for local SQLite + `flutter_libserialport` |
| **macOS** | Supported | `macos/` | Uses `sqflite_common_ffi` for local SQLite + `flutter_libserialport` |
| **Linux** | Supported | `linux/` | Uses `sqflite_common_ffi` for local SQLite + `flutter_libserialport` |
| **Android** | Supported | `android/` | Mobile build target |
| **iOS** | Supported | `ios/` | Mobile build target |
| **Web** | Supported | `web/` | Uses `sqflite_common_ffi_web` |

---

## Hardware Prototype & Sensor Setup

### Prototype Hardware Photos

| Environmental & Actuator Prototype | Ultrasonic Sensor Wiring |
| --- | --- |
| ![Hardware prototype with Arduino Uno, DHT11 temperature/humidity sensor, and SG90 micro servo](docs/images/hardware_dht11_servo.jpg) | ![Hardware prototype with Arduino Uno and HC-SR04 ultrasonic sensor](docs/images/hardware_ultrasonic.jpg) |
| Arduino Uno-compatible board wired to a **DHT11** temperature & humidity sensor module and an **SG90** micro servo | Arduino Uno-compatible board wired to an **HC-SR04** ultrasonic sensor |

### Device Communication Supported by the App
- **WiFi (TCP Socket)**: Connects to an ESP32 sensor server (`ESP32_FIRMWARE.ino`, default TCP port `5000`) streaming JSON readings (`bpm`, `spo2`, `sound`).
- **USB Serial (`115200` baud)**: Reads sensor streams (`M:<value>` microphone samples and `V:<bpm>,<spo2>` vitals) in `lib/device_detection_page.dart` with real-time waveform charts (`fl_chart`) and spike detection.

---

## Key Features

- **Real-Time Monitoring Dashboard**: Live heart rate (BPM), oxygen saturation (SpO₂), and sound level display with automatic reconnection (`lib/monitoring.dart`, `lib/monitoring_dashboard.dart`).
- **Device Management & Detection**: WiFi device pairing/discovery and USB serial capture (`lib/device_management.dart`, `lib/device_detection_page.dart`).
- **Health Analytics & History**: Trend charts, statistics, and historical logs backed by local SQLite (`lib/health_analytics_page.dart`, `lib/history_page.dart`, `lib/database_helper.dart`).
- **Symptom, Trigger & Medication Tracking**: Record asthma symptoms, environmental triggers, and medication schedules/alerts (`lib/symptom_trigger_page.dart`, `lib/medication_alerts_page.dart`).
- **Authentication, OTP & Alerts**: User registration/login, OTP email verification, profile management, and SMS alert history (`lib/login_page.dart`, `lib/register_page.dart`, `lib/sms_history_page.dart`).
- **Offline Queue**: Queues backend requests locally in SQLite when offline and syncs when connectivity returns (`lib/services/offline_queue_service.dart`).

---

## Running on Windows, macOS, and Linux

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart SDK `^3.9.2` per `pubspec.yaml`)
- Platform desktop toolchain enabled for your OS:
  - **Windows**: Visual Studio with *Desktop development with C++*
  - **macOS**: Xcode and CocoaPods
  - **Linux**: `clang`, `cmake`, `ninja-build`, `pkg-config`, and GTK 3 development libraries

### Install Dependencies

```bash
git clone https://github.com/andrewituriagabscs/asthma_monitoring_project.git
cd asthma_monitoring_project
flutter pub get
```

### Run on Desktop

**Windows:**
```bash
flutter run -d windows
```

**macOS:**
```bash
flutter run -d macos
```

**Linux:**
```bash
flutter run -d linux
```

### Build Desktop Release Executables

```bash
# Windows
flutter build windows

# macOS
flutter build macos

# Linux
flutter build linux
```

> **Optional SendGrid flag:** To supply a SendGrid API key for client-side OTP email testing in `lib/services/email_service.dart`, pass:
> ```bash
> flutter run -d windows --dart-define=SENDGRID_API_KEY=your_sendgrid_api_key
> ```
> Without it, client-side `EmailService` runs in mock console mode.

---

## Backend (Optional)

The `backend/` directory includes both:
- **Django** email/SMS service (`backend/manage.py`, `backend/asthma_monitoring/settings.py`) — configure `EMAIL_HOST_USER`, `EMAIL_HOST_PASSWORD`, and `DEFAULT_FROM_EMAIL` as environment variables before running.
- **FastAPI + MySQL** Docker setup (`backend/docker-compose.yml`, `backend/api/`) for cloud/API persistence.

---

## Additional Documentation

- [COMPLETE_SETUP.md](COMPLETE_SETUP.md) — End-to-end ESP32, FastAPI, MySQL, and Flutter setup
- [DEVICE_INTEGRATION_GUIDE.md](DEVICE_INTEGRATION_GUIDE.md) — Serial communication protocol and detection thresholds
- [WIFI_SETUP_GUIDE.md](WIFI_SETUP_GUIDE.md) — WiFi ESP32 TCP streaming setup
- [FEATURES_AND_CAPABILITIES.md](FEATURES_AND_CAPABILITIES.md) — Detailed feature breakdown
- [BACKEND_EMAIL_SETUP.md](BACKEND_EMAIL_SETUP.md) — Backend email configuration guide
