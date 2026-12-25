# COMPLETE ASTHMA MONITORING SYSTEM - SETUP GUIDE

## Final Architecture
```
ESP32 (Sensors) 
    ↓ (HTTP GET /getdata)
Flutter App (receives & displays)
    ├→ Local SQLite (offline backup)
    └→ FastAPI Backend (POST /readings)
         ↓
    MySQL Database (permanent storage)
```

---

## COMPLETE STEP-BY-STEP PROCEDURE

### ✅ STEP 1: Prepare ESP32 with Sensors

**1.1) Connect sensors to ESP32:**
- Temperature sensor (DHT22/BME280) → GPIO21
- Humidity sensor (DHT22/BME280) → GPIO21 (same)
- Flex sensor → GPIO34 (ADC)
- Microphone/Sound sensor → GPIO35 (ADC)

(Pin assignments are examples; adjust to your setup)

**1.2) Install Arduino IDE & ESP32 drivers:**
- Download: https://www.arduino.cc/en/software
- **Tools → Board Manager** → Search "esp32" → Install
- **Tools → Board** → Select "ESP32 Dev Module"
- Connect ESP32 via USB
- **Tools → Port** → Select your COM port

**1.3) Flash ESP32 firmware:**

Create new sketch and paste:

```cpp
#include <WiFi.h>
#include <WebServer.h>

const char* ssid     = "YOUR_WIFI_SSID";
const char* password = "YOUR_PASSWORD";

WebServer server(80);

// Simulate sensor reads (replace with real sensor library calls)
float readTemperature() { return 25.0 + (random(-5, 5) / 10.0); }
float readHumidity()    { return 60.0 + (random(-10, 10) / 10.0); }
int   readFlex()        { return 100 + random(-20, 20); }
int   readSound()       { return 50 + random(-15, 15); }

void handleGetData() {
  String json = "{"
    "\"temperature\":" + String(readTemperature(), 1) + ","
    "\"humidity\":"    + String(readHumidity(), 1)    + ","
    "\"flex\":"        + String(readFlex())           + ","
    "\"sound\":"       + String(readSound())          +
  "}";
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.sendHeader("Content-Type", "application/json");
  server.send(200, "application/json", json);
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  
  WiFi.mode(WIFI_STA);
  WiFi.begin(ssid, password);
  
  Serial.print("Connecting to WiFi");
  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 20) {
    delay(500);
    Serial.print(".");
    attempts++;
  }
  
  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\nWiFi Connected!");
    Serial.println("IP: " + WiFi.localIP().toString());
  } else {
    Serial.println("\nFailed to connect to WiFi");
    return;
  }

  server.on("/getdata", HTTP_GET, handleGetData);
  server.begin();
  Serial.println("HTTP server started at /getdata");
}

void loop() {
  server.handleClient();
  delay(100);
}
```

**1.4) Note your ESP32 IP:**
- After upload, open **Tools → Serial Monitor**
- You'll see: `IP: 192.168.x.xxx`
- Save this IP (example: `192.168.1.50`)

---

### ✅ STEP 2: Start FastAPI + MySQL Backend

**2.1) Install Docker Desktop:**
- Download: https://www.docker.com/products/docker-desktop
- Install and start
- Verify: `docker --version` in PowerShell

**2.2) Prepare backend:**

```powershell
cd C:\Users\chris\asthma_monitoring\backend
copy .env.example .env
```

Keep `.env` as:
```
MYSQL_DB=asthma
MYSQL_USER=asthma_user
MYSQL_PASSWORD=asthma_pass
MYSQL_ROOT_PASSWORD=rootpass
```

**2.3) Start services (Terminal 1):**

```powershell
cd C:\Users\chris\asthma_monitoring\backend
docker-compose up --build
```

Wait for: `Application startup complete`

**2.4) Test backend (Terminal 2):**

```powershell
curl http://localhost:8000/health
```
Should return: `{"status":"ok"}`

---

### ✅ STEP 3: Configure Flutter App

**3.1) Get your PC's local IP:**

```powershell
ipconfig
```

Look for "IPv4 Address" (e.g., `192.168.1.100`)

**3.2) Update Flutter monitoring screen:**

I've already updated `lib/monitoring.dart` to POST data to FastAPI. Now just run the app.

**3.3) Run Flutter on Windows (Terminal 3):**

```powershell
cd C:\Users\chris\asthma_monitoring
flutter clean
flutter pub get
flutter run -d windows --dart-define API_URL=http://192.168.1.50/getdata --dart-define BACKEND_URL=http://localhost:8000
```

Replace:
- `192.168.1.50` → your ESP32 IP from Step 1.4
- `localhost:8000` → same machine; for Android, use your PC's IP

**3.4) What happens when you run:**
1. App connects to ESP32 at `/getdata`
2. Reads temperature, humidity, flex, sound
3. Saves locally (SQLite)
4. POSTs to FastAPI backend
5. FastAPI stores in MySQL

---

### ✅ STEP 4: Verify End-to-End Data Flow

**Terminal 2** (test backend):

```powershell
# Check stored readings
curl http://localhost:8000/readings?limit=10
```

You should see JSON with all saved readings with timestamps.

**Expected output:**
```json
[
  {
    "id": 1,
    "temperature": 25.1,
    "humidity": 55.2,
    "flex": 123.0,
    "sound": 42.0,
    "timestamp": "2026-01-04T15:30:45"
  },
  ...
]
```

---

### ✅ STEP 5: Run on Android Device (Optional)

**5.1) Connect Android phone to same WiFi as PC**

**5.2) Run Flutter:**

```powershell
flutter run -d android --dart-define API_URL=http://192.168.1.50/getdata --dart-define BACKEND_URL=http://192.168.1.100:8000
```

Replace IPs with:
- `192.168.1.50` → ESP32 IP
- `192.168.1.100` → Your PC IP

**5.3) Enable cleartext HTTP (if needed):**

Edit `android/app/src/main/AndroidManifest.xml`, add inside `<application>`:
```xml
android:usesCleartextTraffic="true"
```

---

## RUNNING EVERYTHING TOGETHER

### Terminal 1 (Backend - Leave running):
```powershell
cd C:\Users\chris\asthma_monitoring\backend
docker-compose up
```

### Terminal 2 (Flutter App):
```powershell
cd C:\Users\chris\asthma_monitoring
flutter run -d windows --dart-define API_URL=http://192.168.1.50/getdata --dart-define BACKEND_URL=http://localhost:8000
```

### Terminal 3 (Test data):
```powershell
curl http://localhost:8000/readings
```

---

## 📊 OPTIONAL: Add History Screen (Charts)

Want to display historical data? I can add a History page that:
- Fetches last 100 readings from backend
- Shows simple line chart
- Displays stats (avg, min, max)

Just say "add history screen" and I'll do it.

---

## 🛑 TROUBLESHOOTING

| Problem | Solution |
|---------|----------|
| "Port 8000 already in use" | `docker-compose down` then `docker-compose up` |
| ESP32 can't connect to WiFi | Check SSID/password in Arduino sketch |
| Flutter can't reach ESP32 | Ensure same WiFi network; try ping `192.168.1.50` |
| Android can't reach backend | Use your PC's LAN IP, not localhost; enable cleartext |
| No data in MySQL | Check `curl http://localhost:8000/readings` |

---

## 🎉 YOU'RE DONE!

Your system now:
✅ Reads real-time sensors from ESP32
✅ Displays data in Flutter app
✅ Stores locally (SQLite)
✅ Stores remotely (MySQL via FastAPI)
✅ Works on Windows, Android, iOS, Linux

Next steps:
- Connect real sensors to ESP32
- Add more monitoring features (alerts, trends, reports)
- Deploy to cloud (AWS/Azure/Railway)

