import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ExportSharingPage extends StatefulWidget {
  const ExportSharingPage({super.key});

  @override
  State<ExportSharingPage> createState() => _ExportSharingPageState();
}

class _ExportSharingPageState extends State<ExportSharingPage>
    with SingleTickerProviderStateMixin {
  final String backendUrl = String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'http://localhost:8000',
  );

  String? _jwtToken;
  late TabController _tabController;

  // Export data
  List<Map<String, dynamic>> _readings = [];
  bool _loadingReadings = false;

  // Sharing data
  List<Map<String, dynamic>> _shares = [];
  bool _loadingShares = false;
  final _doctorNameController = TextEditingController();
  final _doctorEmailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadJwtAndFetchData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _doctorNameController.dispose();
    _doctorEmailController.dispose();
    super.dispose();
  }

  Future<void> _loadJwtAndFetchData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    if (token != null && mounted) {
      setState(() => _jwtToken = token);
      await _fetchReadings(token);
      await _fetchShares(token);
    }
  }

  Future<void> _fetchReadings(String token) async {
    setState(() => _loadingReadings = true);
    try {
      final response = await http
          .get(
            Uri.parse('$backendUrl/readings?limit=500'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 && mounted) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _readings = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      // Silently fail
    } finally {
      setState(() => _loadingReadings = false);
    }
  }

  Future<void> _fetchShares(String token) async {
    setState(() => _loadingShares = true);
    try {
      final response = await http
          .get(
            Uri.parse('$backendUrl/doctor-shares'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 && mounted) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _shares = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      // Silently fail
    } finally {
      setState(() => _loadingShares = false);
    }
  }

  String _generateCSV() {
    if (_readings.isEmpty) return '';

    List<String> lines = [
      'timestamp,device_id,temperature,humidity,flex,sound,bpm,spo2',
    ];

    for (final reading in _readings) {
      lines.add(
        '${reading['timestamp']},${reading['device_id']},${reading['temperature']},${reading['humidity']},${reading['flex']},${reading['sound']},${reading['bpm'] ?? ''},${reading['spo2'] ?? ''}',
      );
    }

    return lines.join('\n');
  }

  Future<void> _exportCSV() async {
    final csv = _generateCSV();
    if (csv.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No data to export')),
      );
      return;
    }

    // Copy to clipboard
    await Clipboard.setData(ClipboardData(text: csv));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('CSV copied to clipboard (${_readings.length} readings)'),
        ),
      );
    }
  }

  Future<void> _createShare() async {
    if (_jwtToken == null) return;

    if (_doctorNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter doctor name')),
      );
      return;
    }

    try {
      final response = await http
          .post(
            Uri.parse('$backendUrl/doctor-shares'),
            headers: {
              'Authorization': 'Bearer $_jwtToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'doctor_name': _doctorNameController.text,
              'doctor_email':
                  _doctorEmailController.text.isEmpty ? null : _doctorEmailController.text,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 && mounted) {
        _doctorNameController.clear();
        _doctorEmailController.clear();
        await _fetchShares(_jwtToken!);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Share link created!')),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${response.statusCode}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _copyShareLink(String shareToken) {
    final link = '$backendUrl/doctor-shares/$shareToken';
    Clipboard.setData(ClipboardData(text: link));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share link copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Export & Sharing'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              if (_jwtToken != null) {
                _fetchReadings(_jwtToken!);
                _fetchShares(_jwtToken!);
              }
            },
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildExportTab(),
          _buildSharingTab(),
        ],
      ),
      bottomNavigationBar: TabBar(
        controller: _tabController,
        labelColor: Theme.of(context).colorScheme.primary,
        tabs: const [
          Tab(icon: Icon(Icons.file_download), text: 'Export'),
          Tab(icon: Icon(Icons.share), text: 'Share'),
        ],
      ),
    );
  }

  Widget _buildExportTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Export Data',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Download your readings as CSV. You can import this into spreadsheet apps or send to your doctor.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _exportCSV,
                      icon: const Icon(Icons.download),
                      label: const Text('Export as CSV'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Readings Summary',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _loadingReadings
                      ? const Center(child: CircularProgressIndicator())
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total Readings: ${_readings.length}'),
                            const SizedBox(height: 8),
                            if (_readings.isNotEmpty)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Latest: ${_readings.first['timestamp']}',
                                  ),
                                  Text(
                                    'Oldest: ${_readings.last['timestamp']}',
                                  ),
                                ],
                              ),
                          ],
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSharingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Create Share Link',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Generate a secure link to share your data with a doctor.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _doctorNameController,
                    decoration: const InputDecoration(
                      labelText: 'Doctor Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _doctorEmailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Doctor Email (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _createShare,
                      icon: const Icon(Icons.link),
                      label: const Text('Create Share Link'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Active Shares',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          _loadingShares
              ? const Center(child: CircularProgressIndicator())
              : _shares.isEmpty
                  ? const Text('No shares created yet')
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _shares.length,
                      itemBuilder: (context, index) {
                        final share = _shares[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            leading:
                                const Icon(Icons.person, color: Colors.blue),
                            title: Text(share['doctor_name'] ?? 'Doctor'),
                            subtitle: Text(
                              'Created: ${share['created_at']}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () =>
                                  _copyShareLink(share['share_token']),
                            ),
                          ),
                        );
                      },
                    ),
        ],
      ),
    );
  }
}
