# Asthma Monitoring System - Complete Setup Guide

## Architecture Overview
```
ESP32 (Sensors) → HTTP → FastAPI Backend → MySQL Database
                                    ↑
                                    └── Flutter App (displays & stores locally)
```

---

## PHASE 1: ESP32 Setup

### Step 1.1: Install Arduino IDE
- Download from: https://www.arduino.cc/en/software
- Install and open
- Go to **Tools → Board Manager** → Search "ESP32" → Install "esp32 by Espressif"

### Step 1.2: Connect ESP32 to PC
- Plug ESP32 via USB cable
- In Arduino IDE: **Tools → Port** → Select the COM port
- **Tools → Board** → Select "ESP32 Dev Module"

### Step 1.3: Flash ESP32 with sensor code
Create a new sketch and paste this code:

```cpp
#include <WiFi.h>
#include <WebServer.h>
#include <ESPmDNS.h>

// WiFi credentials
const char* ssid     = "YOUR_WIFI_SSID";
const char* password = "YOUR_WIFI_PASSWORD";

// Backend URL (change to your PC's IP later)
const char* backendUrl = "http://192.168.1.100:8000/readings";

WebServer server(80);

// TODO: Connect real sensors to these pins
// For now, simulate sensor data
float readTemperature() { return 24.5 + (random(-10, 10) / 10.0); }
float readHumidity()    { return 55.0 + (random(-20, 20) / 10.0); }
int   readFlex()        { return 120 + random(-20, 20); }
int   readSound()       { return 45 + random(-10, 10); }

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
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\nConnected!");
  Serial.println("IP: " + WiFi.localIP().toString());

  if (MDNS.begin("esp32")) {
    Serial.println("mDNS responder started: http://esp32.local/getdata");
  }

  server.on("/getdata", HTTP_GET, handleGetData);
  server.begin();
  Serial.println("HTTP server started");
}

void loop() {
  server.handleClient();
}
```

### Step 1.4: Update WiFi credentials
Replace:
- `YOUR_WIFI_SSID` with your WiFi network name
- `YOUR_WIFI_PASSWORD` with your WiFi password

### Step 1.5: Upload to ESP32
- Click **Upload** button (→)
- Wait for "Done uploading"
- Open **Tools → Serial Monitor** to see the IP address ESP32 got
- Note this IP (e.g., `192.168.1.50`)

---

## PHASE 2: Backend Setup (FastAPI + MySQL)

### Step 2.1: Install Docker Desktop
- Download: https://www.docker.com/products/docker-desktop
- Install and start
- Verify: `docker --version`

### Step 2.2: Prepare backend
```powershell
cd C:\Users\chris\asthma_monitoring\backend
copy .env.example .env
```

Open `.env` and keep as-is (or change passwords):
```
MYSQL_DB=asthma
MYSQL_USER=asthma_user
MYSQL_PASSWORD=asthma_pass
MYSQL_ROOT_PASSWORD=rootpass
```

### Step 2.3: Start docker-compose
```powershell
docker-compose up --build
```

Wait for: `Application startup complete` and `Uvicorn running on http://0.0.0.0:8000`

### Step 2.4: Test backend (new PowerShell)
```powershell
curl http://localhost:8000/health
```
Should return: `{"status":"ok"}`

---

## PHASE 3: Flask/Relay Server (Optional - bridges ESP32 to FastAPI)

If your ESP32 can directly reach your PC, skip this. Otherwise:

Create `backend/relay.py`:
```python
from flask import Flask
import requests

app = Flask(__name__)
BACKEND_URL = "http://localhost:8000/readings"
ESP32_URL = "http://192.168.1.50/getdata"  # ESP32 IP from Step 1.5

@app.route('/relay', methods=['GET'])
def relay():
    try:
        resp = requests.get(ESP32_URL, timeout=5)
        data = resp.json()
        # Forward to FastAPI backend
        requests.post(BACKEND_URL, json=data)
        return data
    except Exception as e:
        return {"error": str(e)}, 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
```

Run:
```powershell
pip install flask requests
python backend/relay.py
```

(Optional; use only if ESP32 can't reach FastAPI directly)

---

## PHASE 4: Flutter Configuration

### Step 4.1: Update monitoring.dart to use backend
Your app already saves readings locally. Now point it to the backend.

In Flutter, when you run:
```powershell
flutter run -d windows --dart-define API_URL=http://localhost:8000/readings
```

The app will:
1. Fetch from ESP32 (or relay server) at `http://192.168.1.50/getdata`
2. Save locally (SQLite)
3. **POST to the backend** via monitoring.dart's `_persistReading()` method

But wait—we need to change monitoring.dart to also POST to the backend, not just local DB.

### Step 4.2: Update monitoring.dart to POST to backend
I'll update the `_persistReading` method to also send to your FastAPI.

---

## PHASE 5: Wire Flutter → Backend

Let me update monitoring.dart to POST data to FastAPI instead of just local DB:
