import 'package:http/http.dart' as http;
import 'dart:convert';

/// Email service that uses Django backend for sending emails
/// This is more reliable than client-side SendGrid
class BackendEmailService {
  static final BackendEmailService _instance = BackendEmailService._internal();

  factory BackendEmailService() => _instance;
  BackendEmailService._internal();

  final String baseUrl = 'http://192.168.1.37:8000'; // Your Django backend (localhost)

  /// Send OTP via backend (recommended)
  Future<bool> sendOTPEmailViaBackend({
    required String toEmail,
    required String toName,
    required String otp,
  }) async {
    try {
      print('📧 Backend: Sending OTP to $toEmail');

      final url = Uri.parse('$baseUrl/api/send-otp-email/');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': toEmail,
          'name': toName,
          'otp': otp,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ OTP sent via backend to $toEmail');
        return true;
      } else {
        print('❌ Backend email failed: ${response.statusCode}');
        print('Response: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Backend email error: $e');
      return false;
    }
  }

  /// Send welcome email via backend
  Future<bool> sendWelcomeEmailViaBackend({
    required String toEmail,
    required String userName,
  }) async {
    try {
      print('📧 Backend: Sending welcome email to $toEmail');

      final url = Uri.parse('$baseUrl/api/send-welcome-email/');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': toEmail,
          'name': userName,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ Welcome email sent via backend to $toEmail');
        return true;
      } else {
        print('❌ Welcome email failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Welcome email error: $e');
      return false;
    }
  }

  /// Send emergency alert via backend
  Future<bool> sendEmergencyAlertViaBackend({
    required String toEmail,
    required String userName,
    required String emergencyContactName,
    required String emergencyContactPhone,
    required int alertLevel,
    required Map<String, dynamic> sensorData,
  }) async {
    try {
      print('🚨 Backend: Sending emergency alert to $toEmail');

      final url = Uri.parse('$baseUrl/api/send-emergency-alert/');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': toEmail,
          'name': userName,
          'emergency_contact_name': emergencyContactName,
          'emergency_contact_phone': emergencyContactPhone,
          'alert_level': alertLevel,
          'sensor_data': sensorData,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ Emergency alert sent to $toEmail');
        return true;
      } else {
        print('❌ Emergency alert failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Emergency alert error: $e');
      return false;
    }
  }
}
