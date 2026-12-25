import 'package:flutter/material.dart';

class TabPage1 extends StatelessWidget {
  const TabPage1({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Asthma Health Monitor'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.info_outline), text: 'What is Asthma'),
              Tab(icon: Icon(Icons.healing), text: 'Symptoms & Care'),
              Tab(icon: Icon(Icons.warning_amber), text: 'Severity Levels'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            WhatIsAsthmaTab(),
            SymptomsCareTab(),
            SeverityLevelsTab(),
          ],
        ),
      ),
    );
  }
}

// ---------------------- WHAT IS ASTHMA ----------------------
class WhatIsAsthmaTab extends StatefulWidget {
  const WhatIsAsthmaTab({super.key});

  @override
  State<WhatIsAsthmaTab> createState() => _WhatIsAsthmaTabState();
}

class _WhatIsAsthmaTabState extends State<WhatIsAsthmaTab> {
  final Map<int, bool> _expanded = {0: true, 1: false, 2: false, 3: false};

  Widget expandableCard({
    required int index,
    required IconData icon,
    required String title,
    required String shortDescription,
    required String longDescription,
    required Color color,
  }) {
    bool isExpanded = _expanded[index] ?? false;

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _expanded[index] = !isExpanded;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(16),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 30, color: color),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(title,
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: color))),
                    Icon(
                        isExpanded
                            ? Icons.expand_less
                            : Icons.expand_more,
                        color: color)
                  ],
                ),
                const SizedBox(height: 8),
                Text(shortDescription, style: const TextStyle(fontSize: 16)),
                if (isExpanded) ...[
                  const SizedBox(height: 12),
                  Text(longDescription, style: const TextStyle(fontSize: 16))
                ]
              ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("What is Asthma?",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        expandableCard(
          index: 0,
          icon: Icons.info,
          title: "Overview",
          shortDescription: "Asthma is a chronic lung condition affecting airways.",
          longDescription:
              "Asthma is a long-term condition that affects the airways of your lungs. "
              "It causes inflammation and narrowing of the air passages, making breathing difficult. "
              "Symptoms can vary in frequency and intensity, often triggered by allergens, dust, smoke, cold air, exercise, or respiratory infections. "
              "While there is no cure, asthma can be effectively managed with medications, lifestyle adjustments, and monitoring. "
              "Proper care helps prevent flare-ups and maintains normal activity levels.",
          color: Colors.blue,
        ),
        expandableCard(
          index: 1,
          icon: Icons.warning_amber,
          title: "Common Symptoms",
          shortDescription: "Symptoms to watch for in daily life.",
          longDescription:
              "Asthma symptoms may include:\n"
              "• Shortness of breath or difficulty breathing\n"
              "• Wheezing or whistling sound while exhaling\n"
              "• Tightness in the chest, especially during activity or at night\n"
              "• Night-time coughing that disturbs sleep\n"
              "Recognizing these early and monitoring frequency is critical for effective management. "
              "Regularly tracking symptoms helps adjust medications and avoid serious attacks.",
          color: Colors.redAccent,
        ),
        expandableCard(
          index: 2,
          icon: Icons.monitor_heart,
          title: "Monitoring & Care",
          shortDescription: "Steps to take at home.",
          longDescription:
              "At home, individuals with asthma should:\n"
              "• Track symptoms daily using a diary or mobile app.\n"
              "• Avoid known triggers such as smoke, strong odors, pollen, and dust.\n"
              "• Take medications exactly as prescribed by a doctor.\n"
              "• Ensure rescue inhalers are easily accessible.\n"
              "Monitoring peak flow and symptom frequency helps in early detection of flare-ups and prevents severe attacks.",
          color: Colors.orange,
        ),
        expandableCard(
          index: 3,
          icon: Icons.medical_services,
          title: "Prevention Tips",
          shortDescription: "Tips to avoid asthma triggers.",
          longDescription:
              "Prevention strategies include:\n"
              "• Keeping the home environment clean and dust-free.\n"
              "• Washing bedding and curtains regularly to reduce allergens.\n"
              "• Exercising safely, avoiding overexertion, and warming up before activity.\n"
              "• Getting vaccinated for influenza and other respiratory infections.\n"
              "• Regular medical check-ups to adjust medications as needed.\n"
              "By following these preventive measures, the frequency and severity of asthma attacks can be significantly reduced.",
          color: Colors.green,
        ),
      ]),
    );
  }
}

// ---------------------- SYMPTOMS & CARE (Expandable Cards + Animated Highlight) ----------------------
class SymptomsCareTab extends StatefulWidget {
  const SymptomsCareTab({super.key});

  @override
  State<SymptomsCareTab> createState() => _SymptomsCareTabState();
}

class _SymptomsCareTabState extends State<SymptomsCareTab> {
  final Map<int, bool> _expanded = {};
  int activeCard = -1;

  Widget expandableCard({
    required int index,
    required IconData icon,
    required String title,
    required String shortDescription,
    required String longDescription,
    required Color color,
  }) {
    bool isExpanded = _expanded[index] ?? false;
    bool isActive = activeCard == index;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: isActive ? color.withAlpha(40) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isActive ? color : Colors.grey.shade300, width: 2),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: color.withAlpha(80),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                )
              ]
            : [],
      ),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _expanded[index] = !isExpanded;
            activeCard = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(
              children: [
                Icon(icon, size: 30, color: color),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(title,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold, color: color))),
                Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: color)
              ],
            ),
            const SizedBox(height: 8),
            Text(shortDescription, style: const TextStyle(fontSize: 16)),
            if (isExpanded) ...[
              const SizedBox(height: 12),
              Text(longDescription, style: const TextStyle(fontSize: 16))
            ]
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Common Symptoms",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        expandableCard(
          index: 0,
          icon: Icons.air,
          title: "Shortness of Breath",
          shortDescription: "Rest and use inhaler if prescribed.",
          longDescription:
              "Sit upright, take slow breaths, remain calm, and use inhaler as prescribed. Avoid exertion until breathing normalizes. "
              "Monitor frequency and duration of symptoms. Seek medical attention if it worsens or persists for longer than usual.",
          color: Colors.orange,
        ),
        expandableCard(
          index: 1,
          icon: Icons.warning_amber,
          title: "Wheezing or Whistling",
          shortDescription: "Monitor severity and use inhaler.",
          longDescription:
              "Sit upright and breathe slowly. Use inhaler as prescribed. Keep track of symptom frequency and duration. "
              "Avoid allergens or triggers. Contact your doctor if wheezing increases or is accompanied by shortness of breath or chest tightness.",
          color: Colors.redAccent,
        ),
        expandableCard(
          index: 2,
          icon: Icons.favorite,
          title: "Chest Tightness",
          shortDescription: "Calm your breathing.",
          longDescription:
              "Take deep, slow breaths, avoid physical exertion, and sit in a comfortable position. "
              "Use prescribed medications if symptoms continue. Monitor your peak flow if you have a device. Seek medical advice if tightness persists or worsens.",
          color: Colors.deepOrange,
        ),
        expandableCard(
          index: 3,
          icon: Icons.nightlight_round,
          title: "Night-time Coughing",
          shortDescription: "Track symptoms and adjust environment.",
          longDescription:
              "Keep bedroom clean and free of dust. Avoid triggers before bedtime, elevate your head when sleeping, and use inhaler if necessary. "
              "Monitor frequency of nighttime symptoms. Persistent night-time coughing may indicate worsening asthma and require a doctor's visit.",
          color: Colors.deepPurple,
        ),
        const SizedBox(height: 20),
        const Text("Prevention & Daily Care",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        expandableCard(
          index: 4,
          icon: Icons.cleaning_services,
          title: "Keep Environment Clean",
          shortDescription: "Vacuum and dust regularly.",
          longDescription:
              "Regular cleaning reduces allergens and dust that can trigger asthma attacks. Use air purifiers if needed, avoid strong cleaning chemicals, and ventilate rooms well. "
              "Wash bedding and curtains frequently to prevent dust accumulation.",
          color: Colors.green,
        ),
        expandableCard(
          index: 5,
          icon: Icons.medication,
          title: "Take Medications",
          shortDescription: "Follow prescribed routine.",
          longDescription:
              "Always take medications exactly as prescribed. Keep track of dosage and timing. Never skip doses. Record any changes in symptoms to share with your doctor. "
              "Proper medication adherence helps prevent severe attacks and maintains better control over asthma.",
          color: Colors.green,
        ),
        expandableCard(
          index: 6,
          icon: Icons.smoke_free,
          title: "Avoid Allergens",
          shortDescription: "Minimize exposure.",
          longDescription:
              "Identify triggers like dust, pollen, smoke, pet dander, and strong odors. Avoid them when possible. Wear masks during high pollen days. "
              "Minimizing exposure reduces frequency and intensity of attacks and helps maintain long-term lung health.",
          color: Colors.green,
        ),
        expandableCard(
          index: 7,
          icon: Icons.health_and_safety,
          title: "Carry Inhaler",
          shortDescription: "Always accessible.",
          longDescription:
              "Keep your rescue inhaler with you at all times. Know how to use it correctly. Ensure family, school, or coworkers know its location in case of emergency. "
              "Quick access to inhalers during an attack can prevent severe complications.",
          color: Colors.green,
        ),
      ]),
    );
  }
}

// ---------------------- SEVERITY LEVELS ----------------------
class SeverityLevelsTab extends StatefulWidget {
  const SeverityLevelsTab({super.key});

  @override
  State<SeverityLevelsTab> createState() => _SeverityLevelsTabState();
}

class _SeverityLevelsTabState extends State<SeverityLevelsTab> {
  double severity = 0.0;

  Widget severityCard({
    required Color color,
    required IconData icon,
    required String title,
    required String homeAction,
    required String doctorAction,
    required String prevention,
    required bool isActive,
  }) {
    final cardColor = isActive ? color.withAlpha(30) : Colors.grey.withAlpha(100);
    final iconColor = isActive ? color : Colors.grey;
    final titleColor = isActive ? color : Colors.grey.shade700;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? color : Colors.grey.shade400,
          width: isActive ? 2.5 : 1,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: color.withAlpha(80),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                )
              ]
            : [],
      ),
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            Icon(icon, size: 30, color: iconColor),
            const SizedBox(width: 12),
            Text(title,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: titleColor)),
          ],
        ),
        const SizedBox(height: 12),
        Text("✅ What to do at home:",
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isActive ? Colors.black : Colors.grey.shade700)),
        Text(homeAction,
            style: TextStyle(color: isActive ? Colors.black : Colors.grey.shade700)),
        const SizedBox(height: 6),
        Text("🩺 When to consult a doctor:",
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isActive ? Colors.black : Colors.grey.shade700)),
        Text(doctorAction,
            style: TextStyle(color: isActive ? Colors.black : Colors.grey.shade700)),
        const SizedBox(height: 6),
        Text("💡 Preventive tips:",
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isActive ? Colors.black : Colors.grey.shade700)),
        Text(prevention,
            style: TextStyle(color: isActive ? Colors.black : Colors.grey.shade700)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    int activeIndex = 0;
    if (severity < 0.25) {
      activeIndex = 0;
    } else if (severity < 0.5) {
      activeIndex = 1;
    } else if (severity < 0.75) {
      activeIndex = 2;
    } else {
      activeIndex = 3;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        const Text("Asthma Severity Levels",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        Slider(
          value: severity,
          min: 0,
          max: 1,
          divisions: 100,
          label: severity < 0.25
              ? "Normal"
              : severity < 0.5
                  ? "Mild"
                  : severity < 0.75
                      ? "Moderate"
                      : "Severe",
          onChanged: (value) => setState(() => severity = value),
        ),
        const SizedBox(height: 16),
        severityCard(
          color: Colors.green,
          icon: Icons.check_circle,
          title: "Normal",
          homeAction: "Maintain healthy habits, avoid triggers, exercise regularly.",
          doctorAction: "Routine checkups only.",
          prevention: "Keep environment clean and avoid smoke or strong odors.",
          isActive: activeIndex == 0,
        ),
        severityCard(
          color: Colors.orange,
          icon: Icons.info,
          title: "Level 1 – Mild",
          homeAction: "Use inhaler as needed, rest if symptoms appear.",
          doctorAction: "Consult doctor if symptoms become more frequent.",
          prevention: "Avoid triggers such as allergens, dust, or cold air.",
          isActive: activeIndex == 1,
        ),
        severityCard(
          color: Colors.deepOrange,
          icon: Icons.warning,
          title: "Level 2 – Moderate",
          homeAction: "Use prescribed medication, limit physical activity.",
          doctorAction: "Seek medical advice promptly for symptom management.",
          prevention: "Follow asthma action plan and monitor breathing closely.",
          isActive: activeIndex == 2,
        ),
        severityCard(
          color: Colors.red,
          icon: Icons.error,
          title: "Level 3 – Severe",
          homeAction: "Sit upright, use emergency inhaler if available.",
          doctorAction: "Call emergency services immediately or go to hospital.",
          prevention: "Avoid triggers, and keep rescue inhaler and medications ready.",
          isActive: activeIndex == 3,
        ),
      ]),
    );
  }
}
