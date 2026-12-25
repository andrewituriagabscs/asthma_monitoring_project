import 'package:flutter/material.dart';
import '../services/demo_data_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DemoDataDialog extends StatefulWidget {
  const DemoDataDialog({Key? key}) : super(key: key);

  @override
  State<DemoDataDialog> createState() => _DemoDataDialogState();
}

class _DemoDataDialogState extends State<DemoDataDialog> {
  bool _isGenerating = false;
  String _status = '';

  Future<void> _generateDemo() async {
    setState(() {
      _isGenerating = true;
      _status = 'Generating 720+ sample readings...';
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? 'demo_user';
      final demoService = DemoDataService();

      final count = await demoService.generateDemoData(
        userId: userId,
        deviceId: 'ESP32-001',
        readingsPerHour: 30,
      );

      setState(() {
        _status = demoService.getSummaryMessage(count);
        _isGenerating = false;
      });

      // Auto-close after 3 seconds
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _status = '❌ Error: $e';
        _isGenerating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('📊 Generate Demo Data?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This will create sample sensor readings for the last 24 hours with mixed health levels (Green/Yellow/Red).',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 16),
          const Text(
            'You can then:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('• View real-time graphs in Monitoring Dashboard'),
          const Text('• Analyze trends in Summary Report'),
          const Text('• See alert levels and health breakdown'),
          const SizedBox(height: 16),
          if (_isGenerating)
            Column(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 12),
                Text(_status, style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
              ],
            )
          else if (_status.isNotEmpty)
            Text(
              _status,
              style: TextStyle(
                fontSize: 12,
                color: _status.contains('✅') ? Colors.green : Colors.red,
                fontFamily: 'monospace',
              ),
            ),
        ],
      ),
      actions: [
        if (!_isGenerating)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        if (!_isGenerating)
          ElevatedButton(
            onPressed: _generateDemo,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
            ),
            child: const Text('Generate Demo', style: TextStyle(color: Colors.white)),
          ),
      ],
    );
  }
}
