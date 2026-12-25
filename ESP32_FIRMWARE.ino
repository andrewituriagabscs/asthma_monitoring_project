/*
 * ESP32 WiFi Sensor Server for Asthma Monitor
 * Sends BPM, SpO2, and Sound Level data via TCP
 * 
 * Hardware Requirements:
 * - ESP32 Development Board
 * - Heart Rate Sensor (e.g., MAX30102 or pulse sensor)
 * - SpO2 Sensor (e.g., MAX30102)
 * - Sound Level Sensor (e.g., LM393)
 * 
 * Connections:
 * - MAX30102: SDA=21, SCL=22, INT=25
 * - Sound Sensor: A0=GPIO34 (ADC pin)
 */

#include <WiFi.h>
#include "MAX30100_PulseOximeter.h"  // For BPM and SpO2

// WiFi Configuration
const char* SSID = "YOUR_SSID";
const char* PASSWORD = "YOUR_PASSWORD";
const int PORT = 5000;

// Server
WiFiServer wifiServer(PORT);
WiFiClient client;

// Sensors
PulseOximeter pox;
const int SOUND_PIN = 34;  // ADC pin for sound sensor

// Sensor Data
volatile int BPM = 0;
volatile int SpO2 = 98;
volatile int soundLevel = 0;

// Callback for sensor
void onBeatDetected() {
  Serial.println("Beat!");
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  
  // Initialize WiFi
  Serial.println("\nStarting WiFi...");
  WiFi.begin(SSID, PASSWORD);
  
  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 20) {
    delay(500);
    Serial.print(".");
    attempts++;
  }
  
  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\nWiFi connected!");
    Serial.print("IP Address: ");
    Serial.println(WiFi.localIP());
  } else {
    Serial.println("\nFailed to connect to WiFi");
  }
  
  // Start TCP Server
  wifiServer.begin();
  Serial.println("TCP Server started on port 5000");
  
  // Initialize MAX30102 Sensor
  if (!pox.begin()) {
    Serial.println("FAILED");
    while (1);
  }
  pox.setOnBeatDetectedCallback(onBeatDetected);
  Serial.println("MAX30102 initialized");
}

void loop() {
  // Check for new client connection
  if (!client.connected()) {
    client = wifiServer.available();
    if (client) {
      Serial.println("New client connected");
    }
  }
  
  // Update sensor readings
  pox.update();
  
  // Get BPM and SpO2
  if (pox.getHeartRate() > 0) {
    BPM = (int)pox.getHeartRate();
    SpO2 = (int)pox.getSpO2();
  }
  
  // Read sound level (0-4095, convert to 0-100)
  int rawSound = analogRead(SOUND_PIN);
  soundLevel = map(rawSound, 0, 4095, 0, 100);
  
  // Send data to client if connected
  if (client && client.connected()) {
    // Send as JSON
    String jsonData = "{\"bpm\":" + String(BPM) + 
                      ",\"spo2\":" + String(SpO2) + 
                      ",\"sound\":" + String(soundLevel) + "}";
    
    client.println(jsonData);
    
    // Or send as CSV (uncomment to use)
    // client.println(String(BPM) + "," + String(SpO2) + "," + String(soundLevel));
  }
  
  delay(1000);  // Send data every second
}

/*
 * Arduino IDE Setup:
 * 1. Board: ESP32 Dev Module
 * 2. Upload Speed: 921600
 * 3. Flash Size: 4MB
 * 4. Partition Scheme: Default 4MB with spiffs
 */
