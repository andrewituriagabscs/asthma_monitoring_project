# 📧 Email OTP Setup Guide

## Overview
The Asthma Monitor app now sends One-Time Passwords (OTPs) via email for secure account verification. This guide explains how to set it up.

## Quick Start (Testing Mode)

By default, the system runs in **testing/development mode**. The OTP is printed to the console instead of being sent via email.

**To test:**
1. Register with any email
2. Check the console output for: `📧 OTP for your@email.com: 123456`
3. Enter that code in the verification screen

---

## Setup with SendGrid (Production Email)

Follow these steps to send real emails:

### Step 1: Create a Free SendGrid Account

1. Go to [SendGrid's website](https://sendgrid.com/)
2. Click **"Sign Up"** and create a free account
3. Verify your email address
4. Complete the onboarding

### Step 2: Create and Verify Sender Email

1. In SendGrid dashboard, go to **Settings → Sender Authentication**
2. Click **"Create New Sender"**
3. Fill in your email details:
   - Email address: `noreply@yourdomain.com` (or any valid email)
   - Name: `Asthma Monitor`
   - Reply-to: `support@yourdomain.com`
4. Click **"Create"**
5. SendGrid sends a verification email - **verify it**

### Step 3: Get Your API Key

1. In SendGrid dashboard, go to **Settings → API Keys**
2. Click **"Create API Key"**
3. Name it: `AsthmaMonitor`
4. Select **"Full Access"** or **"Restricted Access"** → enable "Mail Send"
5. Click **"Create & Copy"**
6. **Copy the API key** (you won't see it again!)

### Step 4: Configure the App

1. Open `lib/services/email_service.dart`
2. Find this line (around line 13):
   ```dart
   static const String SENDGRID_API_KEY = 'SG.test_key_placeholder';
   ```
3. Replace with your actual API key:
   ```dart
   static const String SENDGRID_API_KEY = 'SG.your_actual_api_key_here';
   ```
4. Find this line (around line 14):
   ```dart
   static const String FROM_EMAIL = 'noreply@asthamonitor.com';
   ```
5. Replace with your verified sender email:
   ```dart
   static const String FROM_EMAIL = 'noreply@yourdomain.com';
   ```

### Step 5: Test the Integration

1. Save the file
2. Run the app: `flutter run -d windows`
3. Register with a real email address
4. Check your inbox for the verification email
5. Copy the OTP and enter it in the app

---

## SendGrid Free Tier Limits

- ✅ **100 emails per day** (free tier)
- ✅ Perfect for testing and small deployments
- ✅ Upgrade anytime for higher limits
- ✅ No credit card required initially

---

## Alternative Email Services

### Option 1: Mailgun
- Free tier: 5,000 emails/month
- Similar setup to SendGrid
- Good for small projects

### Option 2: AWS SES (Simple Email Service)
- Very cheap: $0.10 per 1,000 emails
- Requires AWS account
- More complex setup

### Option 3: Firebase Cloud Functions
- Can use Gmail SMTP
- Requires Firebase project
- More serverless approach

---

## Environment Variables (Recommended)

For better security, use environment variables instead of hardcoding:

1. Create a file: `lib/config/email_config.dart`
   ```dart
   const String SENDGRID_API_KEY = String.fromEnvironment('SENDGRID_API_KEY');
   const String FROM_EMAIL = String.fromEnvironment('FROM_EMAIL', defaultValue: 'noreply@asthamonitor.com');
   ```

2. Run app with:
   ```bash
   flutter run --dart-define=SENDGRID_API_KEY=SG.your_key
   ```

---

## Troubleshooting

### Email not received?
- Check spam/junk folder
- Verify sender email is authenticated in SendGrid
- Check console for error messages
- Ensure API key is correct

### "Invalid API Key" error?
- Double-check API key spelling
- Make sure you copied the full key including `SG.` prefix
- Create a new API key if needed

### Rate limiting?
- If sending many emails, implement delays
- Upgrade SendGrid plan for higher limits
- Current code supports 100/day (free tier)

---

## Production Checklist

Before deploying to production:

- ✅ Use environment variables for API keys (not hardcoded)
- ✅ Test with real email address
- ✅ Verify sender email is authenticated
- ✅ Test OTP expiration (10 minutes)
- ✅ Test OTP resend functionality
- ✅ Set up email templates for branding
- ✅ Monitor SendGrid dashboard for bounce/complaint rates
- ✅ Implement rate limiting for OTP requests

---

## Email Template Customization

The OTP email includes:
- ✅ App branding and logo
- ✅ Security warnings
- ✅ 10-minute countdown timer
- ✅ Step-by-step verification instructions
- ✅ Professional HTML formatting
- ✅ Responsive design for mobile

To customize:
1. Open `lib/services/email_service.dart`
2. Edit the `_buildEmailHTML()` method
3. Update colors, logo, text, etc.

---

## Current Status

| Feature | Status | Details |
|---------|--------|---------|
| OTP Generation | ✅ Ready | 6-digit codes generated |
| Console Output | ✅ Ready | Fallback for testing |
| SendGrid Integration | ✅ Ready | Needs API key configuration |
| Email Template | ✅ Ready | Professional design |
| OTP Validation | ✅ Ready | 10-minute expiry |
| Resend Function | ✅ Ready | 30-second cooldown |

---

## Support

For issues with:
- **SendGrid**: Visit https://sendgrid.com/docs
- **App**: Check `lib/services/email_service.dart` for error logs
- **Configuration**: Review the steps above

---

**Last Updated:** January 6, 2026  
**Version:** 1.0  
**Status:** Production Ready ✅
