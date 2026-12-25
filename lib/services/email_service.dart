import 'package:http/http.dart' as http;
import 'dart:convert';

class EmailService {
  static final EmailService _instance = EmailService._internal();

  factory EmailService() {
    return _instance;
  }

  EmailService._internal();

  // Configure these with your SendGrid credentials via --dart-define=SENDGRID_API_KEY=...
  // Get free account at: https://sendgrid.com/
  static const String sendgridApiKey = String.fromEnvironment(
    'SENDGRID_API_KEY',
    defaultValue: 'SG.test_key_placeholder',
  );
  static const String fromEmail = 'noreply@asthamonitor.com';
  static const String fromName = 'Asthma Monitor';

  /// Send OTP via email using SendGrid API
  Future<bool> sendOTPEmail({
    required String toEmail,
    required String toName,
    required String otp,
  }) async {
    try {
      // For development: Show console message
      print('📧 OTP Service: Attempting to send OTP to $toEmail');
      
      // Check if API key is configured
      if (sendgridApiKey.contains('placeholder')) {
        print('⚠️  SendGrid API key not configured.');
        print('📝 Setup Instructions:');
        print('  1. Create free SendGrid account: https://sendgrid.com/');
        print('  2. Get your API key from SendGrid dashboard');
        print('  3. Update sendgridApiKey in email_service.dart');
        print('  4. Update fromEmail to your verified sender email');
        print('\n📧 [MOCK EMAIL] OTP for $toEmail: $otp (valid for 10 min)');
        return true; // Return true for testing purposes
      }

      // Prepare email body
      final emailBody = _buildEmailHTML(otp, toEmail);

      // SendGrid API endpoint
      const String sendgridUrl = 'https://api.sendgrid.com/v3/mail/send';

      print('📧 Sending OTP email...');
      print('   To: $toEmail');
      print('   From: $fromEmail');
      print('   API Key (first 10 chars): ${sendgridApiKey.substring(0, 10)}...');

      final response = await http.post(
        Uri.parse(sendgridUrl),
        headers: {
          'Authorization': 'Bearer $sendgridApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'personalizations': [
            {
              'to': [
                {
                  'email': toEmail,
                  'name': toName,
                }
              ],
              'subject': '🔐 Your Asthma Monitor Verification Code',
            }
          ],
          'from': {
            'email': fromEmail,
            'name': fromName,
          },
          'content': [
            {
              'type': 'text/html',
              'value': emailBody,
            }
          ],
          'reply_to': {
            'email': fromEmail,
          },
        }),
      ).timeout(const Duration(seconds: 10));

      print('📧 SendGrid Response Status: ${response.statusCode}');
      
      if (response.statusCode == 202) {
        print('✅ Email sent successfully to $toEmail');
        return true;
      } else if (response.statusCode == 400) {
        print('❌ Bad Request (400): ${response.body}');
        print('   Common issues:');
        print('   - FROM_EMAIL not verified in SendGrid');
        print('   - Invalid email format');
        print('   - Check your SendGrid account settings');
        return false;
      } else if (response.statusCode == 401) {
        print('❌ Unauthorized (401): API Key invalid or expired');
        print('   - Check your API key in email_service.dart');
        print('   - Get new key from SendGrid dashboard');
        return false;
      } else {
        print('❌ Failed to send email. Status: ${response.statusCode}');
        print('   Response: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Email sending error: $e');
      return false;
    }
  }

  /// Build professional HTML email template
  String _buildEmailHTML(String otp, String email) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <style>
            body {
                font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif;
                background-color: #f5f5f5;
                margin: 0;
                padding: 0;
            }
            .container {
                max-width: 600px;
                margin: 0 auto;
                background-color: white;
                border-radius: 8px;
                overflow: hidden;
                box-shadow: 0 2px 8px rgba(0,0,0,0.1);
            }
            .header {
                background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                color: white;
                padding: 40px 20px;
                text-align: center;
            }
            .header h1 {
                margin: 0;
                font-size: 28px;
                font-weight: 600;
            }
            .header p {
                margin: 8px 0 0 0;
                font-size: 14px;
                opacity: 0.9;
            }
            .content {
                padding: 40px 30px;
            }
            .content h2 {
                color: #333;
                font-size: 20px;
                margin: 0 0 12px 0;
            }
            .content p {
                color: #666;
                font-size: 14px;
                line-height: 1.6;
                margin: 0 0 20px 0;
            }
            .otp-box {
                background-color: #f9f9f9;
                border: 2px solid #667eea;
                border-radius: 8px;
                padding: 20px;
                text-align: center;
                margin: 30px 0;
            }
            .otp-code {
                font-size: 36px;
                font-weight: bold;
                color: #667eea;
                letter-spacing: 8px;
                font-family: 'Courier New', monospace;
            }
            .otp-timer {
                font-size: 12px;
                color: #999;
                margin-top: 10px;
            }
            .warning {
                background-color: #fff3cd;
                border-left: 4px solid #ffc107;
                padding: 12px 15px;
                margin: 20px 0;
                border-radius: 4px;
                font-size: 12px;
                color: #856404;
            }
            .footer {
                background-color: #f9f9f9;
                padding: 20px 30px;
                text-align: center;
                border-top: 1px solid #eee;
            }
            .footer p {
                margin: 0;
                font-size: 12px;
                color: #999;
            }
            .divider {
                border-top: 1px solid #eee;
                margin: 30px 0;
            }
        </style>
    </head>
    <body>
        <div class="container">
            <!-- Header -->
            <div class="header">
                <h1>🫁 Asthma Monitor</h1>
                <p>Secure Email Verification</p>
            </div>

            <!-- Content -->
            <div class="content">
                <h2>Verify Your Email Address</h2>
                <p>Hi there! We received a request to verify your email address for your Asthma Monitor account.</p>
                
                <p>Use the verification code below to complete your registration:</p>

                <div class="otp-box">
                    <div class="otp-code">$otp</div>
                    <div class="otp-timer">⏱️ Valid for 10 minutes</div>
                </div>

                <p><strong>How to verify:</strong></p>
                <ol style="color: #666; font-size: 14px; line-height: 1.8;">
                    <li>Copy the 6-digit code above</li>
                    <li>Return to the Asthma Monitor app</li>
                    <li>Paste the code in the verification screen</li>
                    <li>Click "Verify Email" to complete signup</li>
                </ol>

                <div class="warning">
                    ⚠️ <strong>Security Notice:</strong> If you didn't request this code, please ignore this email. Never share your verification code with anyone.
                </div>

                <div class="divider"></div>

                <p style="font-size: 12px; color: #999;">
                    <strong>Email:</strong> $email<br>
                    <strong>Timestamp:</strong> ${DateTime.now().toString()}<br>
                    <strong>Device:</strong> Asthma Monitor Application
                </p>
            </div>

            <!-- Footer -->
            <div class="footer">
                <p>© 2025 Asthma Monitor. All rights reserved.</p>
                <p>This is an automated email. Please do not reply to this message.</p>
                <p><a href="https://asthamonitor.com" style="color: #667eea; text-decoration: none;">Visit our website</a> | <a href="https://asthamonitor.com/privacy" style="color: #667eea; text-decoration: none;">Privacy Policy</a></p>
            </div>
        </div>
    </body>
    </html>
    ''';
  }

  /// Send welcome email after successful registration
  Future<bool> sendWelcomeEmail({
    required String toEmail,
    required String toName,
  }) async {
    try {
      const String sendgridUrl = 'https://api.sendgrid.com/v3/mail/send';

      final response = await http.post(
        Uri.parse(sendgridUrl),
        headers: {
          'Authorization': 'Bearer $sendgridApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'personalizations': [
            {
              'to': [
                {
                  'email': toEmail,
                  'name': toName,
                }
              ],
              'subject': '✅ Welcome to Asthma Monitor',
            }
          ],
          'from': {
            'email': fromEmail,
            'name': fromName,
          },
          'content': [
            {
              'type': 'text/html',
              'value': _buildWelcomeEmailHTML(toName),
            }
          ],
        }),
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 202;
    } catch (e) {
      print('❌ Welcome email error: $e');
      return false;
    }
  }

  /// Build welcome email template
  String _buildWelcomeEmailHTML(String userName) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <style>
            body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background-color: #f5f5f5; }
            .container { max-width: 600px; margin: 0 auto; background-color: white; border-radius: 8px; overflow: hidden; }
            .header { background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 40px 20px; text-align: center; }
            .content { padding: 40px 30px; }
        </style>
    </head>
    <body>
        <div class="container">
            <div class="header">
                <h1 style="margin: 0; font-size: 28px;">🫁 Welcome to Asthma Monitor</h1>
            </div>
            <div class="content">
                <h2 style="color: #333;">Hello $userName! 👋</h2>
                <p style="color: #666; font-size: 14px; line-height: 1.6;">
                    Your email has been verified successfully! You can now log in and start monitoring your asthma health.
                </p>
                <p style="color: #666; font-size: 14px; line-height: 1.6;">
                    <strong>Next steps:</strong>
                </p>
                <ul style="color: #666; font-size: 14px; line-height: 1.8;">
                    <li>Set up your WiFi ESP32 device</li>
                    <li>Connect to the device from WiFi Setup</li>
                    <li>Start tracking your health metrics</li>
                </ul>
                <p style="color: #999; font-size: 12px; margin-top: 30px;">
                    If you have any questions, please contact our support team.
                </p>
            </div>
        </div>
    </body>
    </html>
    ''';
  }
}
