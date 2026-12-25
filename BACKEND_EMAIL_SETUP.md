# BACKEND_EMAIL_SETUP.md

# Django Backend Email Configuration Guide

This guide explains how to set up email sending on your Django backend for the Asthma Monitoring app.

## Overview

Instead of sending emails directly from the Flutter app with a hardcoded API key, the backend now handles all email sending. This is more secure and reliable.

**Email Flow:**
```
Flutter App → POST /api/send-otp-email/ → Django Backend → Email Provider → User's Inbox
```

## Email Providers (Choose One)

### Option 1: Gmail SMTP (Easiest - Free)

1. **Enable 2-Step Verification on Gmail:**
   - Go to https://myaccount.google.com/
   - Click "Security" in the left sidebar
   - Enable "2-Step Verification"

2. **Create App Password:**
   - Go to https://myaccount.google.com/apppasswords
   - Select "Mail" and "Windows Computer"
   - Google will generate a 16-character password

3. **Update Django settings.py:**

```python
# settings.py

# Email Configuration (Gmail)
EMAIL_BACKEND = 'django.core.mail.backends.smtp.EmailBackend'
EMAIL_HOST = 'smtp.gmail.com'
EMAIL_PORT = 587
EMAIL_USE_TLS = True
EMAIL_HOST_USER = 'your-email@gmail.com'  # Your Gmail address
EMAIL_HOST_PASSWORD = 'xxxx xxxx xxxx xxxx'  # 16-character app password (with spaces)

# From email for outgoing messages
DEFAULT_FROM_EMAIL = 'your-email@gmail.com'
```

### Option 2: SendGrid (More Reliable - Free Tier Available)

1. **Create SendGrid Account:**
   - Go to https://sendgrid.com/
   - Sign up for free account
   - Verify your email

2. **Get API Key:**
   - Go to Dashboard → Settings → API Keys
   - Create new API key with "Mail Send" permission
   - Copy the key

3. **Verify Sender Email:**
   - Go to Settings → Sender Authentication
   - Verify your domain or single sender email

4. **Update Django settings.py:**

```python
# settings.py

# Email Configuration (SendGrid)
EMAIL_BACKEND = 'sendgrid_backend.SendgridBackend'
SENDGRID_SANDBOX_MODE_IN_DEBUG = False

# Make sure to install: pip install sendgrid-django
```

Then in environment variables:
```bash
SENDGRID_API_KEY=SG.your_actual_api_key_here
```

### Option 3: AWS SES (Production Grade)

1. **Set up AWS SES:**
   - Create AWS account
   - Go to Simple Email Service (SES)
   - Verify sender email address
   - Request production access

2. **Create IAM credentials:**
   - Create IAM user with SES permission
   - Get Access Key and Secret Key

3. **Install boto3:**
```bash
pip install boto3
```

4. **Update Django settings.py:**

```python
# settings.py

# Email Configuration (AWS SES)
EMAIL_BACKEND = 'django_ses.SESBackend'

# AWS credentials (use environment variables in production)
AWS_ACCESS_KEY_ID = 'your-access-key'
AWS_SECRET_ACCESS_KEY = 'your-secret-key'
AWS_SES_REGION_NAME = 'us-east-1'  # Or your region
AWS_SES_REGION_ENDPOINT = 'email.us-east-1.amazonaws.com'

DEFAULT_FROM_EMAIL = 'noreply@yourdomain.com'
```

## Installation & Setup

### 1. Install email dependencies:

```bash
# For Gmail (built-in, no extra package needed)
# For SendGrid:
pip install sendgrid-django

# For AWS SES:
pip install django-ses boto3
```

### 2. Add email URLs to backend/api/urls.py:

```python
# backend/api/urls.py

from django.urls import path
from api.views.email_views import (
    send_otp_email,
    send_welcome_email,
    send_emergency_alert,
)

urlpatterns = [
    # ... existing URLs ...
    
    # Email endpoints
    path('send-otp-email/', send_otp_email, name='send_otp_email'),
    path('send-welcome-email/', send_welcome_email, name='send_welcome_email'),
    path('send-emergency-alert/', send_emergency_alert, name='send_emergency_alert'),
]
```

### 3. Verify Django settings are configured correctly:

```python
# settings.py - Make sure these are set

# Database configuration (should already exist)
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.mysql',
        'NAME': 'asthma_monitoring',
        'USER': 'root',
        'PASSWORD': 'your_password',
        'HOST': '192.168.1.34',
        'PORT': '3306',
    }
}

# CORS settings (for Flutter app)
CORS_ALLOWED_ORIGINS = [
    "http://localhost:8000",
    "http://192.168.1.34:8000",
]

# Email configuration (add your choice)
EMAIL_BACKEND = 'django.core.mail.backends.smtp.EmailBackend'
EMAIL_HOST = 'smtp.gmail.com'
EMAIL_PORT = 587
EMAIL_USE_TLS = True
EMAIL_HOST_USER = 'your-email@gmail.com'
EMAIL_HOST_PASSWORD = 'your-app-password'
DEFAULT_FROM_EMAIL = 'your-email@gmail.com'
```

### 4. Run migrations (if using database):

```bash
cd backend
python manage.py migrate
```

### 5. Test the email endpoint:

```bash
# Using curl to test OTP email
curl -X POST http://localhost:8000/api/send-otp-email/ \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "name": "John Doe",
    "otp": "123456"
  }'

# Expected response:
# {"success": true, "message": "OTP sent to test@example.com"}
```

## Testing the Flow

### 1. Test from Flutter App:

1. Run the app:
```bash
flutter run
```

2. Go to Register page
3. Enter test email: `your-email@gmail.com`
4. Click "Send OTP"
5. Check your email inbox
6. You should receive email with OTP code within 30 seconds

### 2. Test from Django Admin:

```python
# python manage.py shell
from api.email_service import EmailService

# Test OTP email
success = EmailService.send_otp_email(
    email='test@example.com',
    name='John',
    otp='123456'
)
print(f"OTP email sent: {success}")

# Test welcome email
success = EmailService.send_welcome_email(
    email='test@example.com',
    name='John'
)
print(f"Welcome email sent: {success}")
```

## Troubleshooting

### "Gmail says app password is incorrect"
- Make sure to use the 16-character password WITH spaces
- Don't use your regular Gmail password

### "SendGrid says invalid API key"
- Make sure API key is correct (starts with `SG.`)
- API key should have "Mail Send" permission
- Sender email must be verified in SendGrid

### "Emails not appearing in inbox"
- Check spam/junk folder
- Make sure sender email is verified
- Check backend logs: `python manage.py runserver`

### "SSL certificate error"
- Make sure `EMAIL_USE_TLS = True` in settings
- Port should be 587 (not 465)

## Email Templates

The email service includes professional HTML templates for:

1. **OTP Emails** - Green branding, clear OTP display, 10-minute expiry warning
2. **Welcome Emails** - Personalized message, feature list, getting started guide
3. **Emergency Alerts** - Red branding, sensor readings, emergency contact info

## Security Best Practices

✅ **Do:**
- Store email credentials in environment variables (not in code)
- Use app passwords for Gmail (not main password)
- Use HTTPS for API endpoints
- Limit email sending rate to prevent abuse
- Log all email sends for audit trail

❌ **Don't:**
- Commit API keys to Git
- Use hardcoded credentials in code
- Send sensitive data in plain text emails
- Allow unrestricted API access

## Next Steps

1. Choose an email provider
2. Update Django settings.py with credentials
3. Add URLs to backend/api/urls.py
4. Test endpoints with curl or Postman
5. Test from Flutter app

Questions? Check the endpoint documentation at `/api/` endpoint list.
