import 'package:flutter/material.dart';
import 'services/local_data_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/theme_service.dart';
import 'widgets/demo_data_dialog.dart';
import 'dart:convert';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final LocalDataService _dataService = LocalDataService();
  String _userEmail = 'User';
  String _userFirstName = 'User';
  int _symptomCount = 0;
  int _triggerCount = 0;
  int _medicationCount = 0;

  @override
  void initState() {
    super.initState();
    _initializeUser();
    _loadData();
  }

  Future<void> _initializeUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId != null) {
        LocalDataService.setCurrentUser(userId);
      }
    } catch (e) {
      print('Error initializing user: $e');
    }
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString('user_email') ?? 'User';
      final firstName = prefs.getString('user_full_name')?.split(' ')[0] ?? 'User';
      final symptoms = await _dataService.getSymptoms();
      final triggers = await _dataService.getTriggers();
      final medications = await _dataService.getMedications();
      
      if (mounted) {
        setState(() {
          _userEmail = email;
          _userFirstName = firstName;
          _symptomCount = symptoms.length;
          _triggerCount = triggers.length;
          _medicationCount = medications.length;
        });
      }
    } catch (e) {
      debugPrint('Error loading home data: $e');
    }
  }

  Future<String?> _getProfileImage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId != null) {
        return prefs.getString('profile_${userId}_image');
      }
    } catch (e) {
      debugPrint('Error loading profile image: $e');
    }
    return null;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isError ? message : '✓ $message'),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      ),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Logout')),
        ],
      ),
    ) ?? false;
    
    if (confirm && mounted) {
      try {
        // Clear user from LocalDataService
        LocalDataService.clearCurrentUser();
        
        // Clear all user data from shared preferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('user_id');
        await prefs.remove('user_email');
        await prefs.remove('user_full_name');
        await prefs.remove('user_name');
        await prefs.remove('auth_token');
        
        // Also clear profile-related keys
        final userId = prefs.getString('user_id');
        if (userId != null) {
          await prefs.remove('profile_${userId}_name');
          await prefs.remove('profile_${userId}_contact');
          await prefs.remove('profile_${userId}_image');
          await prefs.remove('profile_${userId}_emergency_name');
          await prefs.remove('profile_${userId}_emergency_phone');
          await prefs.remove('profile_${userId}_emergency_email');
          await prefs.remove('profile_${userId}_peak_flow');
        }
        
        _showSnackBar('Logged out successfully');
        
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/login');
        }
      } catch (e) {
        _showSnackBar('Logout error: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asthma Monitoring'),
        backgroundColor: Colors.blue.shade600,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.dataset_outlined),
            onPressed: () => showDialog(context: context, builder: (_) => const DemoDataDialog()),
            tooltip: 'Generate Demo Data',
          ),
          Consumer<ThemeService>(
            builder: (context, themeService, _) {
              return IconButton(
                icon: Icon(themeService.isDarkMode ? Icons.light_mode : Icons.dark_mode),
                onPressed: () => themeService.toggleTheme(),
                tooltip: 'Toggle Theme',
              );
            },
          ),
          FutureBuilder<String?>(
            future: _getProfileImage(),
            builder: (context, snapshot) {
              return IconButton(
                icon: snapshot.hasData && snapshot.data != null
                    ? CircleAvatar(
                        radius: 15,
                        backgroundImage: MemoryImage(base64Decode(snapshot.data!)),
                      )
                    : const Icon(Icons.person),
                onPressed: () => Navigator.pushNamed(context, '/profile'),
                tooltip: 'My Profile',
              );
            },
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      drawer: _buildDrawer(),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quick Actions', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    _buildQuickActionsGrid(),
                    const SizedBox(height: 12),
                    Text('Recent Activity', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    _buildActivitySummary(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.blue.shade600, Colors.blue.shade400]),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Welcome, $_userFirstName!', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          Text(DateTime.now().toString().split(' ')[0], style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatusCard('Symptoms', _symptomCount.toString(), Colors.orange),
              _buildStatusCard('Triggers', _triggerCount.toString(), Colors.red),
              _buildStatusCard('Medications', _medicationCount.toString(), Colors.green),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(String label, String count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
      child: Column(
        children: [
          Text(count, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 1.4,
      children: [
        _buildQuickActionCard(' SMS Alerts', Icons.notifications, Colors.red, () => Navigator.pushNamed(context, '/sms-history')),
        _buildQuickActionCard('Symptom', Icons.sentiment_dissatisfied, Colors.orange, () => Navigator.pushNamed(context, '/symptom_trigger')),
        _buildQuickActionCard('📊 Analytics', Icons.analytics, Colors.purple, () => Navigator.pushNamed(context, '/health_analytics')),
        _buildQuickActionCard('💊 Medication', Icons.medication, Colors.pink, () => Navigator.pushNamed(context, '/medication_alerts')),
      ],
    );
  }

  Widget _buildQuickActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color.withOpacity(0.85), color.withOpacity(0.7)]),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [BoxShadow(color: color.withOpacity(0.25), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: Colors.white),
            const SizedBox(height: 6),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildActivitySummary() {
    return Consumer<ThemeService>(
      builder: (context, themeService, _) {
        final isDark = themeService.isDarkMode;
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1F3A) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade600, size: 16),
                  const SizedBox(width: 6),
                  Text('Local Data', style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 6),
              _activityRow('Total Symptoms', '$_symptomCount'),
              _activityRow('Total Triggers', '$_triggerCount'),
              _activityRow('Total Medications', '$_medicationCount'),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? Colors.green.shade900.withValues(alpha: 0.3) : Colors.green.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: isDark ? Colors.green.shade400 : Colors.green.shade600, size: 12),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('✓ Data stored locally', style: TextStyle(color: isDark ? Colors.green.shade400 : Colors.green.shade700, fontSize: 10)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: Container(
        decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.blue.shade600, Colors.blue.shade400])),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.blue.shade800, Colors.blue.shade600])),
              child: GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/profile');
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FutureBuilder<String?>(
                      future: _getProfileImage(),
                      builder: (context, snapshot) {
                        return CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.white24,
                          backgroundImage: snapshot.hasData && snapshot.data != null
                              ? MemoryImage(base64Decode(snapshot.data!))
                              : null,
                          child: snapshot.hasData && snapshot.data != null
                              ? null
                              : const Icon(Icons.account_circle, size: 40, color: Colors.white),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(_userEmail, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            _drawerItem('Home', Icons.home, () => Navigator.pop(context)),
            _drawerItem('My Profile', Icons.person, () => Navigator.pushNamed(context, '/profile')),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Health Management', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.bold)),
            ),
            _drawerItem('Symptoms & Triggers', Icons.warning, () => Navigator.pushNamed(context, '/symptom_trigger')),
            _drawerItem('Medications & Alerts', Icons.medication, () => Navigator.pushNamed(context, '/medication_alerts')),
            _drawerItem('History', Icons.history, () => Navigator.pushNamed(context, '/history')),
            _drawerItem('Health Analytics', Icons.analytics, () => Navigator.pushNamed(context, '/health_analytics')),
            _drawerItem('Asthma Education', Icons.school, () => Navigator.pushNamed(context, '/asthma_education')),
            _drawerItem('Device Check', Icons.devices_outlined, () => Navigator.pushNamed(context, '/device_detection')),
            _drawerItem('Devices', Icons.devices, () => Navigator.pushNamed(context, '/device_management')),
            const Divider(),
            _drawerItem('Settings', Icons.settings, () {}),
            _drawerItem('Logout', Icons.logout, _logout),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(String title, IconData icon, VoidCallback onTap) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: Colors.white, size: 20),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 13)),
      onTap: onTap,
    );
  }

  Widget _activityRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
          Text(value, style: TextStyle(color: Colors.blue.shade600, fontWeight: FontWeight.bold, fontSize: 12)),
        ],
      ),
    );
  }
}
