import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_service.dart';
import '../services/ha_websocket_service.dart';
import '../widgets/thermostat_card.dart';
import '../widgets/compact_thermostat_tile.dart';
import 'setup_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _showHidden = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _connectToHa();
    });
  }

  void _connectToHa() {
    final settings = context.read<SettingsService>();
    final haService = context.read<HaWebSocketService>();

    if (settings.url != null && settings.token != null) {
      haService.connect(settings.url!, settings.token!);
    }
  }

  void _logout() {
    final settings = context.read<SettingsService>();
    final haService = context.read<HaWebSocketService>();
    
    haService.disconnect();
    settings.clearSettings();

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SetupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Thermostats'),
          actions: [
            IconButton(
              icon: Icon(_showHidden ? Icons.visibility : Icons.visibility_off),
              tooltip: _showHidden ? 'Hide hidden thermostats' : 'Show hidden thermostats',
              onPressed: () {
                setState(() {
                  _showHidden = !_showHidden;
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Reconnect',
              onPressed: () => _connectToHa(),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: _logout,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.grid_view), text: 'Cards'),
              Tab(icon: Icon(Icons.list), text: 'Compact'),
            ],
          ),
        ),
        body: Consumer2<HaWebSocketService, SettingsService>(
        builder: (context, haService, settings, child) {
          if (!haService.isConnected && haService.error.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Connecting to Home Assistant...'),
                ],
              ),
            );
          }

          if (haService.error.isNotEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 60),
                    const SizedBox(height: 16),
                    Text(
                      'Connection Error',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      haService.error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _connectToHa,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final visibleClimates = haService.climates.where((entity) {
            final isHidden = settings.isHidden(entity.entityId);
            return _showHidden || !isHidden;
          }).toList();

          if (visibleClimates.isEmpty) {
            return const Center(
              child: Text(
                'No thermostats found.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }

          return TabBarView(
            children: [
              // Tab 1: Cards View
              ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: visibleClimates.length,
                itemBuilder: (context, index) {
                  final entity = visibleClimates[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: ThermostatCard(entity: entity),
                  );
                },
              ),
              // Tab 2: Compact View
              ListView.builder(
                itemCount: visibleClimates.length,
                itemBuilder: (context, index) {
                  final entity = visibleClimates[index];
                  return CompactThermostatTile(entity: entity);
                },
              ),
            ],
          );
        },
      ),
    ),
    );
  }
}
