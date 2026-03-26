import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/settings_service.dart';
import 'services/ha_websocket_service.dart';
import 'screens/setup_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsService()),
        ChangeNotifierProvider(create: (_) => HaWebSocketService()),
      ],
      child: const ThermoApp(),
    ),
  );
}

class ThermoApp extends StatelessWidget {
  const ThermoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thermo HA',
      theme: ThemeData(
        useMaterial3: true,
        primarySwatch: Colors.blue,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: const SetupScreen(),
    );
  }
}
