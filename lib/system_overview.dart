import 'package:flutter/material.dart';

class SystemOverviewPage extends StatelessWidget {
  const SystemOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = <_Entry>[
      _Entry('Home', Icons.home, '/home'),
      _Entry('Login', Icons.login, '/login'),
      _Entry('Register', Icons.app_registration, '/register'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('System Overview')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final e = entries[i];
              return Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  leading: Icon(e.icon, color: Theme.of(context).colorScheme.primary),
                  title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('Route: ${e.route}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, e.route),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Entry {
  final String title;
  final IconData icon;
  final String route;
  const _Entry(this.title, this.icon, this.route);
}
