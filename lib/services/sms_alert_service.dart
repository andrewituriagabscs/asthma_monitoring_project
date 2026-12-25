import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:developer' as developer;
import '../models/sensor_reading.dart';
import 'sms_history_service.dart';

class SMSAlertService {
  static const String _backendUrl = 'http://192.168.1.37:8000/api';
  static final SMSAlertService _instance = SMSAlertService._internal();
  final SMSHistoryService _historyService = SMSHistoryService();

  factory SMSAlertService() => _instance;
  SMSAlertService._internal();

  /// Send SMS alert to emergency contact via backend
  Future<bool> sendEmergencySMS({
    required String userId,
    required int alertLevel, // 1=Green, 2=Yellow, 3=Red
    required SensorReading reading,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final emergencyPhone = prefs.getString('profile_${userId}_emergency_phone') ?? '';

      if (emergencyPhone.isEmpty) {
        print('⚠️ No emergency phone number configured');
        return false;
      }

      // Generate message
      final message = _generateAlertMessage(alertLevel, reading);

      // Call backend to send SMS
      final response = await http.post(
        Uri.parse('$_backendUrl/send-emergency-alert/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone_number': emergencyPhone,
          'alert_level': alertLevel,
          'spo2': reading.spo2,
          'heart_rate': reading.heartRate,
          'breathing_rate': reading.breathingRate,
          'peak_flow': reading.peakFlow,
        }),
      );

      if (response.statusCode == 200) {
        print('✅ SMS sent to $emergencyPhone (Level $alertLevel)');
        
        // Add to SMS history
        await _historyService.addSMSToHistory(
          userId: userId,
          alertLevel: alertLevel,
          phoneNumber: emergencyPhone,
          message: message,
        );
        
        developer.log('SMS sent successfully', name: 'SMSAlertService');
        return true;
      } else {
        print('❌ SMS send failed: ${response.statusCode}');
        developer.log('SMS failed: ${response.body}', name: 'SMSAlertService');
        return false;
      }
    } catch (e) {
      print('❌ Error sending SMS: $e');
      developer.log('SMS error: $e', name: 'SMSAlertService');
      return false;
    }
  }

  /// Send emergency email to emergency contact
  Future<bool> sendEmergencyEmail({
    required String userId,
    required int alertLevel,
    required SensorReading reading,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final emergencyEmail = prefs.getString('profile_${userId}_emergency_email') ?? '';
      final userName = prefs.getString('user_full_name') ?? 'User';

      if (emergencyEmail.isEmpty) {
        print('⚠️ No emergency email configured');
        return false;
      }

      String subject = _generateEmailSubject(alertLevel, userName);
      // String body = _generateEmailBody(alertLevel, userName, reading); // Removed unused variable

      // TODO: Create backend email endpoint
      print('📧 Email Alert would be sent to: $emergencyEmail');
      print('📧 Subject: $subject');

      return true;
    } catch (e) {
      print('❌ Email Alert Error: $e');
      return false;
    }
  }

  String _generateEmailSubject(int level, String userName) {
    switch (level) {
      case 2:
        return '⚠️ Asthma Warning Alert - $userName';
      case 3:
        return '🚨 ASTHMA EMERGENCY ALERT - $userName - IMMEDIATE ACTION REQUIRED';
      default:
        return 'ℹ️ Asthma Status Update - $userName';
    }
  }

  String _generateAlertMessage(int level, SensorReading reading) {
    String levelEmoji = level == 3 ? '🔴 RED' : level == 2 ? '🟡 YELLOW' : '🟢 GREEN';
    String levelName = level == 3 ? 'EMERGENCY' : level == 2 ? 'WARNING' : 'OK';
    
    return '$levelEmoji - Asthma Alert: O2=${reading.spo2.toStringAsFixed(1)}%, HR=${reading.heartRate.toStringAsFixed(0)} bpm. $levelName';
  }}