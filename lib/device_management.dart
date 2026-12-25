import 'package:flutter/material.dart';

class DeviceManagementPage extends StatefulWidget {
  const DeviceManagementPage({super.key});

  @override
  State<DeviceManagementPage> createState() => _DeviceManagementPageState();
}

class _DeviceManagementPageState extends State<DeviceManagementPage> {
  List<Map<String, dynamic>> _devices = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      // Mock local devices - in real app, load from SharedPreferences
      final devices = [
        {'id': '1', 'name': 'Main ESP32', 'mac': 'AA:BB:CC:DD:EE:FF', 'status': 'connected', 'lastSync': DateTime.now().toString()},
        {'id': '2', 'name': 'Backup Device', 'mac': 'AA:BB:CC:DD:EE:GG', 'status': 'disconnected', 'lastSync': DateTime.now().subtract(const Duration(hours: 2)).toString()},
      ];
      if (mounted) setState(() => _devices = devices);
    } catch (e) {
      _showSnackBar('Error loading devices: $e', isError: true);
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

  void _showAddDeviceDialog() {
    final nameController = TextEditingController();
    final macController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Device'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Device Name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: macController,
              decoration: InputDecoration(
                labelText: 'MAC Address (AA:BB:CC:DD:EE:FF)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isEmpty || macController.text.isEmpty) {
                _showSnackBar('Please fill all fields', isError: true);
                return;
              }
              _addDevice(nameController.text, macController.text);
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _addDevice(String name, String mac) {
    final newDevice = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'name': name,
      'mac': mac,
      'status': 'disconnected',
      'lastSync': DateTime.now().toString(),
    };
    setState(() => _devices.add(newDevice));
    _showSnackBar('Device "$name" added successfully');
  }

  void _deleteDevice(int index) {
    final deviceName = _devices[index]['name'];
    setState(() => _devices.removeAt(index));
    _showSnackBar('Device "$deviceName" removed');
  }

  void _showDeviceDetail(Map<String, dynamic> device) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(device['name']),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('MAC Address:', device['mac']),
            _detailRow('Status:', device['status']),
            _detailRow('Last Sync:', _formatTime(device['lastSync'])),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1),
          const SizedBox(width: 8),
          Expanded(child: Text(value, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  String _formatTime(String timestamp) {
    try {
      final dt = DateTime.parse(timestamp);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Management'),
        backgroundColor: Colors.teal.shade600,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadDevices),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _devices.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _devices.length,
                  itemBuilder: (context, index) {
                    final device = _devices[index];
                    final isConnected = device['status'] == 'connected';
                    return _buildDeviceCard(device, index, isConnected);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDeviceDialog,
        backgroundColor: Colors.teal.shade600,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.devices_other, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text('No Devices Connected', style: TextStyle(color: Colors.grey.shade600, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Add a device to get started', style: TextStyle(color: Colors.grey.shade500)),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: _showAddDeviceDialog, child: const Text('Add Device')),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(Map<String, dynamic> device, int index, bool isConnected) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: isConnected ? Colors.green : Colors.orange)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (isConnected ? Colors.green : Colors.orange).withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.devices, color: isConnected ? Colors.green : Colors.orange),
        ),
        title: Text(device['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${device['mac']}\nStatus: ${device['status']}'),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            PopupMenuItem(child: const Text('View Details'), onTap: () => _showDeviceDetail(device)),
            PopupMenuItem(child: const Text('Delete'), onTap: () => _deleteDevice(index)),
          ],
        ),
        onTap: () => _showDeviceDetail(device),
      ),
    );
  }
}
