import 'package:url_launcher/url_launcher.dart';

/// Service for handling emergency alerts and notifications
class AlertService {
  static final AlertService _instance = AlertService._internal();

  factory AlertService() => _instance;
  AlertService._internal();

  /// Send SMS to emergency contact
  Future<bool> sendEmergencySMS({
    required String phoneNumber,
    required String message,
  }) async {
    try {
      final smsUri = Uri(scheme: 'sms', path: phoneNumber, queryParameters: {'body': message});
      
      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
        return true;
      }
      print('❌ Cannot launch SMS app');
      return false;
    } catch (e) {
      print('❌ SMS error: $e');
      return false;
    }
  }

  /// Make phone call to emergency contact
  Future<bool> callEmergency({
    required String phoneNumber,
  }) async {
    try {
      final telUri = Uri(scheme: 'tel', path: phoneNumber);
      
      if (await canLaunchUrl(telUri)) {
        await launchUrl(telUri);
        return true;
      }
      print('❌ Cannot launch phone app');
      return false;
    } catch (e) {
      print('❌ Call error: $e');
      return false;
    }
  }

  /// Send email notification
  Future<bool> sendEmergencyEmail({
    required String emailAddress,
    required String subject,
    required String body,
  }) async {
    try {
      final emailUri = Uri(
        scheme: 'mailto',
        path: emailAddress,
        queryParameters: {
          'subject': subject,
          'body': body,
        },
      );

      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
        return true;
      }
      print('❌ Cannot launch email app');
      return false;
    } catch (e) {
      print('❌ Email error: $e');
      return false;
    }
  }

  /// Get appropriate alert message for level
  String getAlertMessage(int level) {
    switch (level) {
      case 1:
        return '✅ Asthma well-controlled. Continue normal daily activities.';
      case 2:
        return '⚠️ Warning: Asthma symptoms worsening. Use rescue inhaler and monitor closely.';
      case 3:
        return '🚨 EMERGENCY: Severe asthma attack. Call emergency services immediately!';
      default:
        return 'Unknown status';
    }
  }

  /// Get action suggestions based on level
  List<String> getActionSuggestions(int level) {
    switch (level) {
      case 1:
        return [
          'Continue prescribed controller medication',
          'Maintain normal activities',
          'Stay hydrated',
          'Avoid known triggers',
          'Keep rescue inhaler nearby',
        ];
      case 2:
        return [
          '1️⃣ Use short-acting bronchodilator (rescue inhaler)',
          '   → 2 puffs, wait 5-10 minutes',
          '2️⃣ Sit upright, stay calm',
          '3️⃣ Avoid physical exertion',
          '4️⃣ Move away from triggers',
          '5️⃣ Recheck breathing and SpO₂ after 15 minutes',
          'If no improvement → escalate to Level 3 ⚠️',
        ];
      case 3:
        return [
          '🚨 IMMEDIATE ACTIONS:',
          '1️⃣ Use rescue inhaler 4-10 puffs (with spacer if available)',
          '2️⃣ Sit upright (DO NOT lie down)',
          '3️⃣ Stay calm, slow breathing if possible',
          '4️⃣ Call emergency services immediately',
          '5️⃣ Notify caregiver / emergency contact',
          '6️⃣ Go to nearest hospital',
          'DO NOT WAIT FOR IMPROVEMENT ⛔',
        ];
      default:
        return [];
    }
  }

  /// Get alert color based on level
  String getAlertColor(int level) {
    switch (level) {
      case 1:
        return '🟢 GREEN';
      case 2:
        return '🟡 YELLOW';
      case 3:
        return '🔴 RED';
      default:
        return 'UNKNOWN';
    }
  }

  /// Get numeric indicator for push notifications
  String getAlertStatus(int level) {
    switch (level) {
      case 1:
        return 'Well-Controlled';
      case 2:
        return 'Warning';
      case 3:
        return 'Emergency';
      default:
        return 'Unknown';
    }
  }
}
