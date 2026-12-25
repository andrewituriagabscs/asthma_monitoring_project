import 'package:flutter/material.dart';
import 'services/local_data_service.dart';
import 'services/alert_rule_service.dart';

class SymptomTriggerPage extends StatefulWidget {
  const SymptomTriggerPage({super.key});

  @override
  State<SymptomTriggerPage> createState() => _SymptomTriggerPageState();
}

class _SymptomTriggerPageState extends State<SymptomTriggerPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final LocalDataService _dataService = LocalDataService();

  String? _selectedSymptom;
  int _symptomSeverity = 5;
  final _symptomDescController = TextEditingController();
  List<Map<String, dynamic>> _symptomHistory = [];
  bool _loadingSymptoms = false;

  String? _selectedTrigger;
  final _triggerDescController = TextEditingController();
  List<Map<String, dynamic>> _triggerHistory = [];
  bool _loadingTriggers = false;

  static const List<String> symptomTypes = [
    'wheezing', 'cough', 'shortness_of_breath', 'chest_tightness', 'throat_irritation', 'fatigue', 'other',
  ];

  static const List<String> triggerTypes = [
    'pollen', 'exercise', 'cold_air', 'dust', 'pet', 'stress', 'allergen_food', 'pollution', 'smoke', 'other',
  ];

  static const Map<String, IconData> symptomIcons = {
    'wheezing': Icons.air, 'cough': Icons.coronavirus, 'shortness_of_breath': Icons.favorite_border,
    'chest_tightness': Icons.favorite, 'throat_irritation': Icons.person, 'fatigue': Icons.hotel, 'other': Icons.help_outline,
  };

  static const Map<String, IconData> triggerIcons = {
    'pollen': Icons.eco, 'exercise': Icons.fitness_center, 'cold_air': Icons.ac_unit, 'dust': Icons.cloud,
    'pet': Icons.pets, 'stress': Icons.psychology, 'allergen_food': Icons.restaurant, 'pollution': Icons.factory,
    'smoke': Icons.smoking_rooms, 'other': Icons.help_outline,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _symptomDescController.dispose();
    _triggerDescController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _loadSymptoms();
    await _loadTriggers();
  }

  Future<void> _loadSymptoms() async {
    if (!mounted) return;
    setState(() => _loadingSymptoms = true);
    try {
      final symptoms = await _dataService.getSymptoms();
      if (mounted) setState(() => _symptomHistory = symptoms);
    } catch (e) {
      _showSnackBar('Error loading symptoms', isError: true);
    } finally {
      if (mounted) setState(() => _loadingSymptoms = false);
    }
  }

  Future<void> _loadTriggers() async {
    if (!mounted) return;
    setState(() => _loadingTriggers = true);
    try {
      final triggers = await _dataService.getTriggers();
      if (mounted) setState(() => _triggerHistory = triggers);
    } catch (e) {
      _showSnackBar('Error loading triggers', isError: true);
    } finally {
      if (mounted) setState(() => _loadingTriggers = false);
    }
  }

  Future<void> _logSymptom() async {
    if (_selectedSymptom == null) {
      _showErrorDialog('Please select a symptom');
      return;
    }

    try {
      final success = await _dataService.addSymptom(
        symptomType: _selectedSymptom!,
        severity: _symptomSeverity,
        description: _symptomDescController.text.isEmpty ? '' : _symptomDescController.text,
      );

      if (success && mounted) {
        _showSnackBar('Symptom logged successfully', isError: false);
        
        // Show first aid suggestions based on symptom severity
        final alertService = AlertRuleService();
        final suggestion = alertService.getFirstAidSuggestion(_selectedSymptom!, _symptomSeverity);
        
        if (suggestion != null && mounted) {
          _showFirstAidDialog(suggestion, alertService.isEmergency(_symptomSeverity));
        }
        
        _symptomDescController.clear();
        setState(() {
          _selectedSymptom = null;
          _symptomSeverity = 5;
        });
        await _loadSymptoms();
      }
    } catch (e) {
      _showErrorDialog('Error: ${e.toString()}');
    }
  }

  Future<void> _logTrigger() async {
    if (_selectedTrigger == null) {
      _showErrorDialog('Please select a trigger');
      return;
    }

    try {
      final success = await _dataService.addTrigger(
        triggerType: _selectedTrigger!,
        description: _triggerDescController.text.isEmpty ? '' : _triggerDescController.text,
      );

      if (success && mounted) {
        _showSnackBar('Trigger logged successfully', isError: false);
        _triggerDescController.clear();
        setState(() => _selectedTrigger = null);
        await _loadTriggers();
      }
    } catch (e) {
      _showErrorDialog('Error: ${e.toString()}');
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notice'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  void _showFirstAidDialog(FirstAidSuggestion suggestion, bool isEmergency) {
    showDialog(
      context: context,
      barrierDismissible: !isEmergency,
      builder: (context) => AlertDialog(
        backgroundColor: suggestion.color.withValues(alpha: 0.1),
        title: Row(
          children: [
            Text(suggestion.icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                suggestion.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: suggestion.color,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isEmergency)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade300, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Text('🚨', style: TextStyle(fontSize: 24)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'EMERGENCY: Seek immediate medical attention',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (isEmergency) const SizedBox(height: 16),
              const Text(
                'Recommended Steps:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              ...suggestion.steps.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: suggestion.color,
                        ),
                        child: Center(
                          child: Text(
                            '${entry.key + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ),
        ),
        actions: [
          if (!isEmergency)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK, Got it'),
            )
          else
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Understood - Seek Help Now'),
            ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isError ? message : '✓ $message'),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      ),
    );
  }

  void _showSymptomDetail(Map<String, dynamic> symptom) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(symptomIcons[symptom['type']] ?? Icons.help, color: Colors.orange.shade600),
            const SizedBox(width: 8),
            Expanded(child: Text(symptom['type'].toString().replaceAll('_', ' ').toUpperCase())),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Severity', '${symptom['severity']}/10', Colors.orange),
            _detailRow('Time', _formatTime(symptom['timestamp']), Colors.blue),
            if (symptom['description'] != null && symptom['description'].toString().isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Text('Notes', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(symptom['description']),
                ],
              ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showTriggerDetail(Map<String, dynamic> trigger) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(triggerIcons[trigger['type']] ?? Icons.help, color: Colors.red.shade600),
            const SizedBox(width: 8),
            Expanded(child: Text(trigger['type'].toString().replaceAll('_', ' ').toUpperCase())),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Time', _formatTime(trigger['timestamp']), Colors.blue),
            if (trigger['description'] != null && trigger['description'].toString().isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Text('Notes', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(trigger['description']),
                ],
              ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 70, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey))),
          Expanded(child: Text(value, style: TextStyle(fontWeight: FontWeight.w500, color: color))),
        ],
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
        title: const Text('Symptoms & Triggers'),
        backgroundColor: Colors.orange.shade600,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: TabBarView(controller: _tabController, children: [
        _buildSymptomTab(),
        _buildTriggerTab(),
      ]),
      bottomNavigationBar: TabBar(
        controller: _tabController,
        labelColor: Colors.orange.shade600,
        unselectedLabelColor: Colors.grey,
        tabs: const [
          Tab(icon: Icon(Icons.sentiment_dissatisfied), text: 'Symptoms'),
          Tab(icon: Icon(Icons.warning), text: 'Triggers'),
        ],
      ),
    );
  }

  Widget _buildSymptomTab() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.orange.shade600, Colors.orange.shade400], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Log Symptom', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.orange.shade600)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedSymptom,
                      items: symptomTypes
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Row(children: [
                                  Icon(symptomIcons[s], size: 20, color: Colors.orange.shade600),
                                  const SizedBox(width: 8),
                                  Text(s.replaceAll('_', ' ')),
                                ]),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedSymptom = val),
                      decoration: InputDecoration(labelText: 'Symptom Type', prefixIcon: const Icon(Icons.sentiment_dissatisfied), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                    ),
                    const SizedBox(height: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Severity Level', style: Theme.of(context).textTheme.bodyMedium),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(20)),
                              child: Text('$_symptomSeverity/10', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          value: _symptomSeverity.toDouble(),
                          min: 1,
                          max: 10,
                          divisions: 9,
                          activeColor: Colors.orange.shade600,
                          onChanged: (val) => setState(() => _symptomSeverity = val.toInt()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _symptomDescController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Additional Notes (optional)',
                        hintText: 'Describe any additional details...',
                        prefixIcon: const Icon(Icons.notes),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _logSymptom,
                        icon: const Icon(Icons.add_circle),
                        label: const Text('Log Symptom', style: TextStyle(fontSize: 16)),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, color: Colors.orange.shade600),
                    const SizedBox(width: 8),
                    Text('Symptom History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                if (_loadingSymptoms)
                  const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                else if (_symptomHistory.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                    child: Column(
                      children: [
                        Icon(Icons.sentiment_satisfied, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text('No symptoms logged yet', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text('Start tracking your symptoms to maintain health records', style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _symptomHistory.length,
                    itemBuilder: (context, index) {
                      final symptom = _symptomHistory[index];
                      final severity = symptom['severity'] as int;
                      final color = severity > 7 ? Colors.red : severity > 4 ? Colors.orange : Colors.yellow;

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: color.withValues(alpha: 0.3), width: 2)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                            child: Icon(symptomIcons[symptom['type']] ?? Icons.help, color: color),
                          ),
                          title: Text(symptom['type'].toString().replaceAll('_', ' ').toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Severity: ${symptom['severity']}/10 • ${_formatTime(symptom['timestamp'])}', style: TextStyle(color: Colors.grey.shade600)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _showSymptomDetail(symptom),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTriggerTab() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.red.shade600, Colors.red.shade400], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Log Trigger', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.red.shade600)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedTrigger,
                      items: triggerTypes
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Row(children: [
                                  Icon(triggerIcons[t], size: 20, color: Colors.red.shade600),
                                  const SizedBox(width: 8),
                                  Text(t.replaceAll('_', ' ')),
                                ]),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedTrigger = val),
                      decoration: InputDecoration(labelText: 'Trigger Type', prefixIcon: const Icon(Icons.warning), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _triggerDescController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Additional Notes (optional)',
                        hintText: 'Describe the trigger and circumstances...',
                        prefixIcon: const Icon(Icons.notes),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _logTrigger,
                        icon: const Icon(Icons.add_circle),
                        label: const Text('Log Trigger', style: TextStyle(fontSize: 16)),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, color: Colors.red.shade600),
                    const SizedBox(width: 8),
                    Text('Trigger History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                if (_loadingTriggers)
                  const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                else if (_triggerHistory.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                    child: Column(
                      children: [
                        Icon(Icons.shield, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text('No triggers logged yet', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text('Track triggers to identify what affects your health', style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _triggerHistory.length,
                    itemBuilder: (context, index) {
                      final trigger = _triggerHistory[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.red.withValues(alpha: 0.3), width: 2)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(8)),
                            child: Icon(triggerIcons[trigger['type']] ?? Icons.help, color: Colors.red.shade600),
                          ),
                          title: Text(trigger['type'].toString().replaceAll('_', ' ').toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(_formatTime(trigger['timestamp']), style: TextStyle(color: Colors.grey.shade600)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _showTriggerDetail(trigger),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
