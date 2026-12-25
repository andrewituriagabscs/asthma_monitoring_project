import 'package:flutter/material.dart';
import 'services/local_data_service.dart';

class MedicationAlertsPage extends StatefulWidget {
  const MedicationAlertsPage({super.key});

  @override
  State<MedicationAlertsPage> createState() => _MedicationAlertsPageState();
}

class _MedicationAlertsPageState extends State<MedicationAlertsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final LocalDataService _dataService = LocalDataService();

  final _medNameController = TextEditingController();
  final _medDoseController = TextEditingController();
  String? _selectedUnit = 'mg';
  List<Map<String, dynamic>> _medicationHistory = [];
  bool _loadingMeds = false;

  String? _selectedMetric;
  final _thresholdController = TextEditingController();
  String? _selectedOperator = 'above';
  List<Map<String, dynamic>> _alerts = [];
  bool _loadingAlerts = false;

  static const List<String> dosageUnits = ['mg', 'ml', 'puff', 'tablet', 'capsule'];
  static const List<String> metricTypes = ['sound', 'bpm', 'spo2'];
  static const List<String> operatorTypes = ['above', 'below'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _medNameController.dispose();
    _medDoseController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _loadMedications();
    await _loadAlerts();
  }

  Future<void> _loadMedications() async {
    if (!mounted) return;
    setState(() => _loadingMeds = true);
    try {
      final medications = await _dataService.getMedications();
      if (mounted) {
        setState(() => _medicationHistory = medications);
      }
    } catch (e) {
      _showSnackBar('Error loading medications', isError: true);
    } finally {
      if (mounted) setState(() => _loadingMeds = false);
    }
  }

  Future<void> _loadAlerts() async {
    if (!mounted) return;
    setState(() => _loadingAlerts = true);
    try {
      final alerts = await _dataService.getAlerts();
      if (mounted) {
        setState(() => _alerts = alerts);
      }
    } catch (e) {
      _showSnackBar('Error loading alerts', isError: true);
    } finally {
      if (mounted) setState(() => _loadingAlerts = false);
    }
  }

  Future<void> _logMedication() async {
    if (_medNameController.text.isEmpty) {
      _showErrorDialog('Please enter medication name');
      return;
    }

    try {
      final success = await _dataService.addMedication(
        name: _medNameController.text,
        dose: _medDoseController.text.isEmpty ? 'Not specified' : _medDoseController.text,
        unit: _selectedUnit ?? 'mg',
        dosageTime: DateTime.now().toIso8601String(),
      );

      if (success && mounted) {
        _showSnackBar('Medication logged successfully', isError: false);
        _medNameController.clear();
        _medDoseController.clear();
        await _loadMedications();
      }
    } catch (e) {
      _showErrorDialog('Error: ${e.toString()}');
    }
  }

  Future<void> _createAlert() async {
    if (_selectedMetric == null || _thresholdController.text.isEmpty) {
      _showErrorDialog('Please select a metric and enter a threshold value');
      return;
    }

    try {
      final success = await _dataService.addAlert(
        metric: _selectedMetric!,
        threshold: double.parse(_thresholdController.text),
        operator: _selectedOperator ?? 'above',
      );

      if (success && mounted) {
        _showSnackBar('Alert created successfully', isError: false);
        _thresholdController.clear();
        setState(() {
          _selectedMetric = null;
          _selectedOperator = 'above';
        });
        await _loadAlerts();
      }
    } catch (e) {
      _showErrorDialog('Please enter a valid numeric threshold value');
    }
  }

  Future<void> _deleteAlert(int alertId) async {
    try {
      final success = await _dataService.deleteAlert(alertId);
      if (success && mounted) {
        _showSnackBar('Alert deleted', isError: false);
        await _loadAlerts();
      }
    } catch (e) {
      _showErrorDialog('Error deleting alert');
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notice'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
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

  void _showMedicationDetail(Map<String, dynamic> med) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(med['name'] ?? 'Medication'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Dose', '${med['dose']} ${med['unit']}'),
            _detailRow('Time', _formatTime(med['timestamp'])),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAlertDetail(Map<String, dynamic> alert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${alert['metric'].toString().toUpperCase()} Alert'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Condition', '${alert['operator']} ${alert['threshold']}'),
            _detailRow('Created', _formatTime(alert['timestamp'])),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteAlert(alert['id']);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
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
        title: const Text('Medications & Alerts'),
        backgroundColor: Colors.blue.shade600,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: TabBarView(controller: _tabController, children: [
        _buildMedicationTab(),
        _buildAlertTab(),
      ]),
      bottomNavigationBar: TabBar(
        controller: _tabController,
        labelColor: Colors.blue.shade600,
        unselectedLabelColor: Colors.grey,
        tabs: const [
          Tab(icon: Icon(Icons.medication), text: 'Medications'),
          Tab(icon: Icon(Icons.notifications), text: 'Alerts'),
        ],
      ),
    );
  }

  Widget _buildMedicationTab() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Log Medication', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _medNameController,
                      decoration: InputDecoration(
                        labelText: 'Name',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        prefixIcon: const Icon(Icons.medication, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _medDoseController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Dose',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              prefixIcon: const Icon(Icons.straighten, size: 20),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedUnit,
                            items: dosageUnits.map((u) => DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontSize: 13)))).toList(),
                            onChanged: (val) => setState(() => _selectedUnit = val),
                            decoration: InputDecoration(
                              labelText: 'Unit',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: ElevatedButton.icon(
                        onPressed: _logMedication,
                        icon: const Icon(Icons.add_circle, size: 18),
                        label: const Text('Log', style: TextStyle(fontSize: 14)),
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: Colors.blue.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, color: Colors.blue.shade600, size: 20),
                    const SizedBox(width: 6),
                    Text('History', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                if (_loadingMeds)
                  const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
                else if (_medicationHistory.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      children: [
                        Icon(Icons.medication, size: 36, color: Colors.grey.shade400),
                        const SizedBox(height: 6),
                        Text('No medications logged', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _medicationHistory.length,
                    itemBuilder: (context, index) {
                      final med = _medicationHistory[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          leading: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(color: Colors.blue.shade100, borderRadius: BorderRadius.circular(6)),
                            child: Icon(Icons.medication, color: Colors.blue.shade600, size: 18),
                          ),
                          title: Text(med['name'] ?? 'Med', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          subtitle: Text('${med['dose']} ${med['unit']} • ${_formatTime(med['timestamp'])}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                          trailing: const Icon(Icons.chevron_right, size: 18),
                          onTap: () => _showMedicationDetail(med),
                          minLeadingWidth: 30,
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

  Widget _buildAlertTab() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Create Alert', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: _selectedMetric,
                      items: metricTypes.map((m) => DropdownMenuItem(value: m, child: Text(m.toUpperCase(), style: const TextStyle(fontSize: 13)))).toList(),
                      onChanged: (val) => setState(() => _selectedMetric = val),
                      decoration: InputDecoration(
                        labelText: 'Metric',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        prefixIcon: const Icon(Icons.show_chart, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedOperator,
                            items: operatorTypes.map((op) => DropdownMenuItem(value: op, child: Text(op.toUpperCase(), style: const TextStyle(fontSize: 13)))).toList(),
                            onChanged: (val) => setState(() => _selectedOperator = val),
                            decoration: InputDecoration(
                              labelText: 'Condition',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _thresholdController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Threshold',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: ElevatedButton.icon(
                        onPressed: _createAlert,
                        icon: const Icon(Icons.add_alert, size: 18),
                        label: const Text('Create', style: TextStyle(fontSize: 14)),
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: Colors.red.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.notifications, color: Colors.red.shade600, size: 20),
                    const SizedBox(width: 6),
                    Text('Alerts', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                if (_loadingAlerts)
                  const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
                else if (_alerts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      children: [
                        Icon(Icons.notifications_off, size: 36, color: Colors.grey.shade400),
                        const SizedBox(height: 6),
                        Text('No alerts configured', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      ],
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _alerts.length,
                    itemBuilder: (context, index) {
                      final alert = _alerts[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          leading: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(6)),
                            child: Icon(Icons.notifications_active, color: Colors.red.shade600, size: 18),
                          ),
                          title: Text('${alert['metric'].toString().toUpperCase()} ${alert['operator']} ${alert['threshold']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          subtitle: Text('Created ${_formatTime(alert['timestamp'])}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                          trailing: const Icon(Icons.chevron_right, size: 18),
                          onTap: () => _showAlertDetail(alert),
                          minLeadingWidth: 30,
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
