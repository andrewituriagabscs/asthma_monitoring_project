# Phase 1 - Quick Start Guide

## What's Been Done

✅ **Complete Backend Implementation**
- User authentication with JWT tokens
- Device management system (add/edit/delete ESP32s)
- Multi-user data isolation (users can only see their own devices and readings)
- MySQL database with proper schema

✅ **Professional Flutter UI**
- Modern gradient-based login/register screens with validation
- Home dashboard with quick action cards
- Device management interface
- Token-based session management

## Next: Quick Testing

### 1. Start the Backend
```bash
cd backend
docker-compose up --build
```
Wait for MySQL and FastAPI to start (~30 seconds).

### 2. Test in Flutter

#### Option A: Run on Windows
```bash
flutter clean
flutter pub get
flutter run -d windows
```

#### Option B: Run on Android (with device connected)
```bash
flutter run -d emulator-5554
```

#### Option C: Run with custom backend URL
```bash
flutter run -d windows --dart-define=BACKEND_URL=http://YOUR_PC_IP:8000
```

### 3. Test the Flow

1. **Register**: 
   - Email: test@example.com
   - Password: password123
   - Full Name: Test User
   - Auto-redirects to Home

2. **Home Dashboard**:
   - Shows logged-in email
   - Quick action cards visible

3. **Manage Devices**:
   - Click "Devices" card or drawer menu
   - Click "Add Device" button
   - Enter device name (e.g., "ESP32-Bedroom")
   - Enter IP (e.g., 192.168.1.100)
   - Set temp thresholds (36.0°C - 37.0°C)
   - Verify device appears in list

4. **Monitor**:
   - Click "Monitor" card or drawer menu
   - Should show real-time data from ESP32
   - (Will show error if no real device connected; that's OK for now)

## Backend Endpoints (Ready to Use)

### Auth
```
POST /register
POST /login
GET /me
```

### Devices
```
GET /devices (returns your devices)
POST /devices (add device)
```

### Readings
```
GET /readings (returns your readings, optionally filter by device_id)
POST /readings (save sensor reading)
```

## Current Limitations

❌ **Monitoring.dart** - Not yet updated to use auth token
- Still trying to fetch from mock Flask server on port 5000
- Needs to be updated to POST readings to FastAPI with auth

❌ **ESP32 Hardware** - Not connected
- App will show error in Monitor screen if no real device running
- Mock server instructions in COMPLETE_SETUP.md

## What's Missing for Phase 1 Complete

1. **Update monitoring.dart**:
   - Load auth token from SharedPreferences
   - Let user select which device to monitor
   - Send device_id when POSTing readings
   - Use FastAPI backend URL instead of Flask mock

2. **Error Handling**:
   - Better error messages for device not found
   - Timeout handling

3. **Testing**:
   - Full end-to-end flow test
   - Multiple user testing
   - Device deletion and re-add testing

## Pro Tips

1. If login fails: Make sure backend is running (`docker-compose ps`)
2. If devices won't load: Check auth token is being sent (look at app output)
3. If "Device not found" error: Delete device and re-add it
4. To logout: Click menu button → Logout (clears token from phone storage)
5. Multiple users: Register different emails, each gets their own devices

## Architecture Diagram

```
Flutter App
  ├── LoginPage (email/password) → Backend /login → JWT Token
  ├── RegisterPage (new account) → Backend /register → Auto-login
  ├── HomePage (main screen)
  │   ├── Monitor → MonitoringPage (real-time sensor data)
  │   ├── Devices → DeviceManagementPage (add/delete ESP32s)
  │   └── Logout → Delete token, return to LoginPage
  └── Offline: Uses SQLite for local readings storage
  
Backend (FastAPI)
  ├── /register, /login, /me → User authentication
  ├── /devices → Device CRUD (user isolated)
  ├── /readings → Sensor data (user + device isolated)
  └── Database: MySQL (users, devices, readings tables)

Hardware
  └── ESP32 → Sends sensor data → Flutter reads via Backend
```

## FAQ

**Q: Can I test without the ESP32?**
A: Yes! Backend is fully functional. Devices can be added, just won't receive sensor data without hardware.

**Q: Where's my data stored?**
A: On MySQL server in Docker. Persistent across app restarts.

**Q: Why do I need to login every time?**
A: Token stored in SharedPreferences (local). Should persist across app launches. If not: register again.

**Q: Can I see other users' devices?**
A: No. Backend enforces user isolation via JWT sub claim.

**Q: What if I forget my password?**
A: Phase 2 feature. For now: register new account with different email.

---

**Ready?** Start backend → Run Flutter → Register → Explore! 🚀
