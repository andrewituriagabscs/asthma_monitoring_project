import 'package:flutter/material.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'database_helper.dart';
import 'package:flutter/foundation.dart';
import 'homepage.dart';
import 'system_overview.dart';
import 'device_management.dart';
import 'symptom_trigger_page.dart';
import 'history_page.dart';
import 'medication_alerts_page.dart';
import 'device_detection_page.dart';
import 'profile_page.dart';
import 'sms_history_page.dart';
import 'asthma_education.dart';
import 'health_analytics_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'services/theme_service.dart';
import 'services/local_data_service.dart';

// Toggle to show System Overview screen for quick navigation
const bool systemOverviewMode = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await DatabaseHelper.instance.database;
  }
  final themeService = ThemeService();
  await themeService.init();
  runApp(MyApp(themeService: themeService));
}

class MyApp extends StatelessWidget {
  final ThemeService themeService;

  const MyApp({super.key, required this.themeService});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: themeService,
      child: Consumer<ThemeService>(
        builder: (context, themeService, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Asthma Monitor',
            theme: themeService.lightTheme,
            darkTheme: themeService.darkTheme,
            themeMode: themeService.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const AuthGate(),
            routes: {
              '/overview': (_) => const SystemOverviewPage(),
              '/home': (_) => const HomePage(),
              '/login': (_) => const LoginPage(),
              '/register': (_) => const RegisterPage(),
              '/devices': (_) => const DeviceManagementPage(),
              '/device_management': (_) => const DeviceManagementPage(),
              '/symptom_trigger': (_) => const SymptomTriggerPage(),
              '/history': (_) => const HistoryPage(),
              '/medication_alerts': (_) => const MedicationAlertsPage(),
              '/device_detection': (_) => const DeviceDetectionPage(),
              '/health_analytics': (_) => const HealthAnalyticsPage(),
              '/sms-history': (_) {
                final prefs = SharedPreferences.getInstance();
                return FutureBuilder(
                  future: prefs,
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      final userId = snapshot.data?.getString('user_id') ?? '';
                      final userName = snapshot.data?.getString('user_name') ?? '';
                      return SMSHistoryPage(userId: userId, userName: userName);
                    }
                    return const Scaffold(body: Center(child: CircularProgressIndicator()));
                  },
                );
              },
              '/asthma_education': (_) => const TabPage1(),
              '/profile': (_) {
                final prefs = SharedPreferences.getInstance();
                return FutureBuilder(
                  future: prefs,
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      final userEmail = snapshot.data?.getString('user_email') ?? '';
                      final userId = snapshot.data?.getString('user_id') ?? '';
                      return ProfilePage(userId: userId, userEmail: userEmail);
                    }
                    return const Scaffold(body: Center(child: CircularProgressIndicator()));
                  },
                );
              },
            },
          );
        },
      ),
    );
  }
}

// Gate to determine if user is logged in or needs to login
class AuthGate extends StatefulWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _isChecking = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 800)); // Simulate auth check

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final email = prefs.getString('user_email');
    final userId = prefs.getString('user_id');

    // Restore user session if exists
    if (userId != null) {
      LocalDataService.setCurrentUser(userId);
    }

    setState(() {
      _isLoggedIn = token != null && email != null;
      _isChecking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blue.shade600,
                Colors.cyan.shade400,
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.favorite,
                    size: 64,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 32),
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                  strokeWidth: 3,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Asthma Monitor',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Initializing...',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return systemOverviewMode
        ? const SystemOverviewPage()
        : (_isLoggedIn ? const HomePage() : const LoginPage());
  }
}
