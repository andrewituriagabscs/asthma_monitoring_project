import 'package:flutter/material.dart';

class FirstAidSuggestion {
  final String title;
  final List<String> steps;
  final String icon;
  final Color color;
  final int minSeverityLevel;

  const FirstAidSuggestion({
    required this.title,
    required this.steps,
    required this.icon,
    required this.color,
    required this.minSeverityLevel,
  });
}

class AlertRuleService {
  static final AlertRuleService _instance = AlertRuleService._internal();

  factory AlertRuleService() {
    return _instance;
  }

  AlertRuleService._internal();

  // First aid suggestions by symptom type and severity
  static final Map<String, List<FirstAidSuggestion>> _firstAidSuggestions = {
    'wheezing': [
      const FirstAidSuggestion(
        title: '⚠️ Mild Wheezing (Level 1-3)',
        steps: [
          'Sit down and try to relax',
          'Breathe slowly and deeply',
          'Use your rescue inhaler if available',
          'Avoid triggers (smoke, cold air)',
          'Stay hydrated with warm water',
        ],
        icon: '🫁',
        color: Color(0xFF4CAF50),
        minSeverityLevel: 1,
      ),
      const FirstAidSuggestion(
        title: '🔴 Moderate Wheezing (Level 4-6)',
        steps: [
          'Use rescue inhaler immediately',
          'Sit upright to help breathing',
          'Stay calm and breathe slowly',
          'Contact your doctor if no improvement in 15 mins',
          'Have someone nearby for help',
          'Avoid strenuous activity',
        ],
        icon: '🫁',
        color: Color(0xFFFFC107),
        minSeverityLevel: 4,
      ),
      const FirstAidSuggestion(
        title: '🚨 Severe Wheezing (Level 7-10)',
        steps: [
          '⚠️ SEEK MEDICAL ATTENTION IMMEDIATELY',
          'Call emergency services (911/999)',
          'Use rescue inhaler right away',
          'Sit upright and try to stay calm',
          'Have your medical history ready',
          'Do NOT delay - get professional help',
        ],
        icon: '🚑',
        color: Color(0xFFF44336),
        minSeverityLevel: 7,
      ),
    ],
    'cough': [
      const FirstAidSuggestion(
        title: '⚠️ Mild Cough (Level 1-3)',
        steps: [
          'Stay hydrated - drink water regularly',
          'Use honey or throat lozenges',
          'Avoid irritants (smoke, dust)',
          'Rest and let your body recover',
          'Use humidifier if available',
        ],
        icon: '🤧',
        color: Color(0xFF4CAF50),
        minSeverityLevel: 1,
      ),
      const FirstAidSuggestion(
        title: '🔴 Persistent Cough (Level 4-6)',
        steps: [
          'Consult your doctor',
          'Consider asthma medication',
          'Avoid known triggers',
          'Get adequate rest',
          'Monitor for worsening symptoms',
          'Keep a symptom log',
        ],
        icon: '🤧',
        color: Color(0xFFFFC107),
        minSeverityLevel: 4,
      ),
      const FirstAidSuggestion(
        title: '🚨 Severe Cough (Level 7-10)',
        steps: [
          'Contact healthcare provider urgently',
          'May indicate serious condition',
          'Get medical evaluation',
          'Monitor oxygen levels if possible',
          'Be ready to go to emergency room',
        ],
        icon: '⚠️',
        color: Color(0xFFF44336),
        minSeverityLevel: 7,
      ),
    ],
    'shortness_of_breath': [
      const FirstAidSuggestion(
        title: '⚠️ Mild SOB (Level 1-3)',
        steps: [
          'Sit down immediately',
          'Practice deep breathing exercises',
          'Relax and avoid panic',
          'Use quick-relief inhaler',
          'Rest until breathing normalizes',
        ],
        icon: '💨',
        color: Color(0xFF4CAF50),
        minSeverityLevel: 1,
      ),
      const FirstAidSuggestion(
        title: '🔴 Moderate SOB (Level 4-6)',
        steps: [
          'Use rescue inhaler immediately',
          'Sit in upright position',
          'Call your doctor right away',
          'Monitor for improvement',
          'Limit physical activity',
          'Keep emergency contact nearby',
        ],
        icon: '💨',
        color: Color(0xFFFFC107),
        minSeverityLevel: 4,
      ),
      const FirstAidSuggestion(
        title: '🚨 Severe SOB (Level 7-10)',
        steps: [
          '⚠️ CALL EMERGENCY SERVICES NOW',
          'Severe shortness of breath is dangerous',
          'Sit upright and stay calm',
          'Take rescue medication',
          'Do not attempt to drive',
          'Emergency care is needed immediately',
        ],
        icon: '🚑',
        color: Color(0xFFF44336),
        minSeverityLevel: 7,
      ),
    ],
    'chest_tightness': [
      const FirstAidSuggestion(
        title: '⚠️ Mild Tightness (Level 1-3)',
        steps: [
          'Sit down and rest',
          'Breathe slowly and deeply',
          'Use relaxation techniques',
          'Use prescribed inhaler',
          'Monitor for other symptoms',
        ],
        icon: '❤️',
        color: Color(0xFF4CAF50),
        minSeverityLevel: 1,
      ),
      const FirstAidSuggestion(
        title: '🔴 Moderate Tightness (Level 4-6)',
        steps: [
          'Use rescue inhaler immediately',
          'Contact healthcare provider',
          'Sit upright and stay still',
          'Avoid physical exertion',
          'Monitor vital signs if possible',
          'Have medication nearby',
        ],
        icon: '❤️',
        color: Color(0xFFFFC107),
        minSeverityLevel: 4,
      ),
      const FirstAidSuggestion(
        title: '🚨 Severe Tightness (Level 7-10)',
        steps: [
          '⚠️ SEEK EMERGENCY CARE IMMEDIATELY',
          'Chest tightness can be serious',
          'Call 911/999 or emergency services',
          'Take rescue medication',
          'Do not drive yourself',
          'Inform emergency responders of asthma history',
        ],
        icon: '🚑',
        color: Color(0xFFF44336),
        minSeverityLevel: 7,
      ),
    ],
  };

  /// Get first aid suggestions based on symptom type and severity
  FirstAidSuggestion? getFirstAidSuggestion(String symptomType, int severity) {
    if (!_firstAidSuggestions.containsKey(symptomType)) {
      return null;
    }

    final suggestions = _firstAidSuggestions[symptomType] ?? [];
    
    // Find the most appropriate suggestion for the severity level
    FirstAidSuggestion? bestMatch;
    for (final suggestion in suggestions) {
      if (severity >= suggestion.minSeverityLevel) {
        bestMatch = suggestion;
      }
    }
    
    return bestMatch;
  }

  /// Check if symptom requires emergency attention
  bool isEmergency(int severity) {
    return severity >= 7;
  }

  /// Get color based on severity
  Color getSeverityColor(int severity) {
    if (severity >= 7) return const Color(0xFFF44336); // Red - Emergency
    if (severity >= 4) return const Color(0xFFFFC107); // Orange - Moderate
    return const Color(0xFF4CAF50); // Green - Mild
  }

  /// Get severity label
  String getSeverityLabel(int severity) {
    if (severity >= 7) return 'SEVERE ⚠️';
    if (severity >= 4) return 'MODERATE 🔴';
    return 'MILD ✓';
  }
}
