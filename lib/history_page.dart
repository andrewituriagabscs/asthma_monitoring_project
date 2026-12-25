import 'package:flutter/material.dart';
import 'services/local_data_service.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final LocalDataService _dataService = LocalDataService();
  List<Map<String, dynamic>> _symptoms = [];
  List<Map<String, dynamic>> _triggers = [];
  List<Map<String, dynamic>> _medications = [];
  bool _isLoading = false;
  String _selectedTab = 'symptoms';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final symptoms = await _dataService.getSymptoms();
      final triggers = await _dataService.getTriggers();
      final medications = await _dataService.getMedications();
      print('✅ [HISTORY] Data loaded: ${symptoms.length} symptoms, ${triggers.length} triggers, ${medications.length} medications');
      if (mounted) {
        setState(() {
          _symptoms = symptoms;
          _triggers = triggers;
          _medications = medications;
        });
      }
    } catch (e) {
      print('❌ [HISTORY] Error loading data: $e');
      _showSnackBar('Error loading history: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isError ? message : '✓ $message'),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      ),
    );
  }

  String _formatTime(String? timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      final dt = DateTime.parse(timestamp);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return timestamp;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History & Records'),
        backgroundColor: Colors.purple.shade600,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  _buildTabSelector(),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _buildContent(),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildTabSelector() {
    return Container(
      color: Colors.purple.shade600,
      child: Row(
        children: [
          _buildTabButton('Symptoms', 'symptoms', Colors.orange),
          _buildTabButton('Triggers', 'triggers', Colors.red),
          _buildTabButton('Medications', 'medications', Colors.blue),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label, String tab, Color color) {
    final isSelected = _selectedTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: isSelected ? color : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedTab) {
      case 'symptoms':
        return _buildSymptomsList();
      case 'triggers':
        return _buildTriggersList();
      case 'medications':
        return _buildMedicationsList();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildSymptomsList() {
    if (_symptoms.isEmpty) {
      return _buildEmptyState('No Symptoms Recorded', 'Start tracking your symptoms', Icons.sentiment_satisfied);
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _symptoms.length,
      itemBuilder: (context, index) {
        final symptom = _symptoms[index];
        final severity = symptom['severity'] as int;
        final color = severity > 7 ? Colors.red : severity > 4 ? Colors.orange : Colors.yellow;
        return _buildHistoryCard(
          title: symptom['type'].toString().replaceAll('_', ' ').toUpperCase(),
          subtitle: 'Severity: ${symptom['severity']}/10',
          time: _formatTime(symptom['timestamp']),
          icon: Icons.sentiment_dissatisfied,
          color: color,
          details: symptom['description'] ?? 'No notes',
        );
      },
    );
  }

  Widget _buildTriggersList() {
    if (_triggers.isEmpty) {
      return _buildEmptyState('No Triggers Recorded', 'Log triggers to track what affects you', Icons.shield);
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _triggers.length,
      itemBuilder: (context, index) {
        final trigger = _triggers[index];
        return _buildHistoryCard(
          title: trigger['type'].toString().replaceAll('_', ' ').toUpperCase(),
          subtitle: 'Trigger logged',
          time: _formatTime(trigger['timestamp']),
          icon: Icons.warning_amber,
          color: Colors.red,
          details: trigger['description'] ?? 'No notes',
        );
      },
    );
  }

  Widget _buildMedicationsList() {
    if (_medications.isEmpty) {
      return _buildEmptyState('No Medications Recorded', 'Start logging your medications', Icons.medication);
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _medications.length,
      itemBuilder: (context, index) {
        final med = _medications[index];
        return _buildHistoryCard(
          title: med['name'],
          subtitle: '${med['dose']} ${med['unit']}',
          time: _formatTime(med['timestamp']),
          icon: Icons.medication,
          color: Colors.blue,
          details: med['description'] ?? 'No notes',
        );
      },
    );
  }

  Widget _buildHistoryCard({
    required String title,
    required String subtitle,
    required String time,
    required IconData icon,
    required Color color,
    required String details,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(subtitle, style: TextStyle(color: Colors.grey.shade600)),
            Text(time, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showDetailDialog(title, details, time),
      ),
    );
  }

  void _showDetailDialog(String title, String details, String time) {
    print('📋 [HISTORY] Displaying result: Title=$title, Time=$time');
    print('📝 [HISTORY] Details: $details');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Time: $time', style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 12),
            const Text('Details:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(details),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
      child: Column(
        children: [
          Icon(icon, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
        ],
      ),
    );
  }
}
