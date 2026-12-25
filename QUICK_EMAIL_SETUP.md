# QUICK_EMAIL_SETUP.md

# Quick Setup: 5 Minutes to Working OTP Emails

## TL;DR - Pick One Path

### Path 1: Gmail (Easiest) ⭐ RECOMMENDED

**Time: 3 minutes**

1. Open Gmail → Settings → Security → App passwords
2. Select "Mail" and "Windows Computer"  
3. Copy 16-character password
4. Edit `backend/asthma_monitoring/settings.py`:

```python
EMAIL_BACKEND = 'django.core.mail.backends.smtp.EmailBackend'
EMAIL_HOST = 'smtp.gmail.com'
EMAIL_PORT = 587
EMAIL_USE_TLS = True
EMAIL_HOST_USER = 'your-gmail@gmail.com'
EMAIL_HOST_PASSWORD = 'xxxx xxxx xxxx xxxx'  # Paste 16-char password here
DEFAULT_FROM_EMAIL = 'your-gmail@gmail.com'
```

5. Save and run Django server
6. Done! 🎉

### Path 2: SendGrid

**Time: 5 minutes**

1. Create account: https://sendgrid.com/
2. Dashboard → Settings → API Keys → Create API Key
3. Settings → Sender Authentication → Verify Email
4. Edit settings.py:

```python
EMAIL_BACKEND = 'sendgrid_backend.SendgridBackend'
SENDGRID_API_KEY = 'SG.your_key_here'
DEFAULT_FROM_EMAIL = 'verified-email@example.com'
```

5. `pip install sendgrid-django`
6. Done! 🎉

### Path 3: AWS SES

**Time: 10 minutes**

See [BACKEND_EMAIL_SETUP.md](BACKEND_EMAIL_SETUP.md) for detailed AWS SES setup

## Test It Works

```bash
# Start Django
cd backend
python manage.py runserver

# In another terminal, test OTP email
curl -X POST http://localhost:8000/api/send-otp-email/ \
  -H "Content-Type: application/json" \
  -d '{
    "email": "your-email@gmail.com",
    "name": "Test User",
    "otp": "123456"
  }'

# Expected:
# {"success": true, "message": "OTP sent to your-email@gmail.com"}
```

Check your email inbox (or spam) - you should see the OTP email!

## Test in Flutter App

```bash
# Terminal 1: Start Django backend
cd backend
python manage.py runserver 0.0.0.0:8000

# Terminal 2: Start Flutter app
flutter run

# In app:
# 1. Go to Register page
# 2. Enter your email
# 3. Click "Send OTP"
# 4. Check email for OTP code
# 5. Enter code to register
```

## Troubleshooting

**"Email not received"**
- Check spam/junk folder
- Gmail: Make sure you created 16-char app password (not regular password)
- SendGrid: Verify your sender email was confirmed

**"Django error: Email backend error"**
- Check settings.py EMAIL variables are correct
- Make sure password doesn't have typos
- Gmail users: Use the 16-character app password WITH spaces

**"Connection refused"**
- Make sure Django server is running on 0.0.0.0:8000
- Check `http://192.168.1.34:8000/` is accessible from Flutter app

## What Happened?

**Before (Broken):**
- Flutter app tried to send emails directly via SendGrid
- Hardcoded API key was invalid
- Users never received OTP ❌

**After (Fixed):**
- Flutter app sends OTP request to Django backend
- Django backend sends emails using real email provider
- Users receive OTP emails ✅

## Files Changed

```
NEW:
- lib/services/backend_email_service.dart
- backend/api/email_service.py
- backend/api/views/email_views.py

MODIFIED:
- lib/services/otp_service.dart

DOCUMENTATION:
- BACKEND_EMAIL_SETUP.md (detailed guide)
- PHASE_20_BACKEND_EMAIL_FIX.md (what changed)
- QUICK_EMAIL_SETUP.md (this file)
```

## Email Providers Comparison

| Feature | Gmail | SendGrid | AWS SES |
|---------|-------|----------|---------|
| **Cost** | Free | Free tier available | Pay per email |
| **Setup Time** | 3 min | 5 min | 10 min |
| **Reliability** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **Scalability** | Medium | High | Very High |
| **Best For** | Small apps | Growing apps | Enterprise |
| **Recommended** | ✅ For now | ✅ If scaling | For production |

## Next: Register & Test

Once email is working:

1. ✅ Run Flutter app
2. ✅ Go to Register page
3. ✅ Enter email
4. ✅ Click "Send OTP"
5. ✅ Receive OTP in email
6. ✅ Enter OTP to register
7. ✅ Create multi-account test

## Still Having Issues?

Check detailed guide: [BACKEND_EMAIL_SETUP.md](BACKEND_EMAIL_SETUP.md)

Or see Django logs:
```bash
# Terminal running: python manage.py runserver
# Look for: ✅ OTP email sent to ...
# or: ❌ Failed to send OTP email: ...
```

---

**Status: Ready to Configure** ⏳

Choose your email provider above and follow the 3-5 minute setup!
