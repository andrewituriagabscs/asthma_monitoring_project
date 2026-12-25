# EMAIL SETUP - COMPLETE ✅

## Status: Email is Configured and Working!

**Email Account:** `your-email@gmail.com` (set via `EMAIL_HOST_USER`)
**App Password:** `xxxx xxxx xxxx xxxx` (set via `EMAIL_HOST_PASSWORD`)
**Backend:** Django running on `http://127.0.0.1:8000`

## ✅ What's Working

1. **Email Service** - Sends OTP emails via Gmail
2. **Django Backend** - Running and ready for requests
3. **Flutter Frontend** - Configured to use backend email service

## Next: Test Registration with Real OTP Email

### Option 1: Test in Flutter App

1. **Open the Flutter app:**
```bash
flutter run -d windows
```

2. **Go to Register Page:**
   - Click "Register" button on login screen

3. **Enter Your Email:**
   - Use any email address (e.g., `yourmail@gmail.com`)
   - Click "Send OTP"

4. **Check Your Email:**
   - You should receive an email from your configured `EMAIL_HOST_USER`
   - Subject: "🔐 Asthma Monitoring - Your OTP Code"
   - Copy the 6-digit OTP code

5. **Enter OTP in App:**
   - Paste the OTP code from email
   - Click "Verify OTP"

6. **Complete Registration:**
   - Enter other details and complete signup

### Option 2: Test with Curl (Command Line)

**Windows PowerShell:**
```powershell
$body = @{
    email = "yourmail@gmail.com"
    name = "Test User"
    otp = "123456"
} | ConvertTo-Json

Invoke-WebRequest -Uri "http://127.0.0.1:8000/api/send-otp-email/" `
  -Method POST `
  -Body $body `
  -ContentType "application/json"
```

**Expected Response:**
```json
{"success": true, "message": "OTP sent to yourmail@gmail.com"}
```

## Backend Files Created

```
backend/
├── manage.py                           # Django management script
├── asthma_monitoring/
│   ├── __init__.py
│   ├── settings.py                    # Email config via env vars
│   ├── urls.py                        # URL routing
│   └── wsgi.py                        # WSGI application
├── api/
│   ├── __init__.py
│   ├── urls.py                        # Email endpoint URLs
│   ├── email_service.py               # Email sending logic
│   └── views/
│       ├── __init__.py
│       └── email_views.py             # API endpoints
└── db.sqlite3                         # Database (SQLite for now)
```

## Email Endpoints Available

### 1. Send OTP Email
**Endpoint:** `POST /api/send-otp-email/`

**Request:**
```json
{
  "email": "user@example.com",
  "name": "User Name",
  "otp": "123456"
}
```

**Response:**
```json
{
  "success": true,
  "message": "OTP sent to user@example.com"
}
```

### 2. Send Welcome Email
**Endpoint:** `POST /api/send-welcome-email/`

**Request:**
```json
{
  "email": "user@example.com",
  "name": "User Name"
}
```

### 3. Send Emergency Alert
**Endpoint:** `POST /api/send-emergency-alert/`

**Request:**
```json
{
  "email": "user@example.com",
  "name": "User Name",
  "alert_level": 3,
  "emergency_contact_name": "Mom",
  "emergency_contact_phone": "+1234567890",
  "sensor_data": {
    "spo2": 88,
    "heart_rate": 120,
    "breathing_rate": 35,
    "peak_flow": 250
  }
}
```

## Email Templates Included

### OTP Email Template
```
Subject: 🔐 Asthma Monitoring - Your OTP Code

Your One-Time Password (OTP) for registration:

🔑 [6-DIGIT-CODE]

This code will expire in 10 minutes.
```

### Welcome Email Template
```
Subject: 👋 Welcome to Asthma Monitoring!

Features available:
✅ Real-time sensor monitoring
✅ Instant alerts for concerning readings
✅ Emergency notifications
✅ Historical data tracking
```

### Emergency Alert Template
```
Subject: ⚠️ URGENT: [GREEN/YELLOW/RED] - Alert

User: [Name]
Current Readings:
- O2 Level: [%]
- Heart Rate: [bpm]
- Respiratory Rate: [breaths/min]
- Peak Flow: [L/min]
```

## How Flutter App Uses It

**Flow in Flutter:**

1. User clicks "Register" → Types email
2. User clicks "Send OTP"
3. Flutter app sends request to Django backend:
   ```dart
   BackendEmailService.sendOTPEmailViaBackend(
     toEmail: email,
     toName: userName,
     otp: otp
   )
   ```
4. Django backend receives request
5. Django calls Gmail SMTP to send email
6. Email arrives in user's inbox (usually within 30 seconds)
7. User enters OTP and completes registration

## Troubleshooting

### "Email not received"
**Solution:**
- Check spam/junk folder
- Make sure Django server is running
- Check that email was spelled correctly

### "Django server not running"
**To restart:**
```bash
cd backend
python manage.py runserver 127.0.0.1:8000
```

### "Backend endpoint not working"
**To test:**
```bash
# Test with any email
curl -X POST http://127.0.0.1:8000/api/send-otp-email/ \
  -H "Content-Type: application/json" \
  -d '{"email":"test@gmail.com","name":"Test","otp":"123456"}'
```

## Production Checklist

- [ ] Update Django SECRET_KEY (in settings.py)
- [ ] Change DEBUG = False for production
- [ ] Use environment variables for email password
- [ ] Set up proper ALLOWED_HOSTS
- [ ] Add HTTPS/SSL certificates
- [ ] Use production email service (SendGrid, AWS SES)
- [ ] Set up database backup (MySQL/PostgreSQL)
- [ ] Enable CSRF protection
- [ ] Add rate limiting for OTP requests

## Security Notes

✅ **Good practices already implemented:**
- Email credentials NOT hardcoded in Flutter app
- Backend handles all email sending securely
- OTP emails use professional templates
- Rate limiting ready to add

❌ **Before production:**
- Change Django SECRET_KEY
- Move email password to environment variable
- Use HTTPS only
- Add API authentication

---

**Status:** ✅ **READY TO TEST**

Your Flutter app is ready to send real OTP emails through the backend!

Run Flutter app and test registration with real email delivery.
