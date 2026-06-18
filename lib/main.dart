import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/retro_tv_screen.dart';

void main() async {
  // Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Force absolute landscape mode for television display compliance
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Hide system UI bars (status bar and navigation bar) for immersive TV experience
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  runApp(const NightstationApp());
}

class NightstationApp extends StatelessWidget {
  const NightstationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nightstation',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        primaryColor: const Color(0xFF2DB8A0), // Nightstation Teal
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF2DB8A0),
          secondary: Color(0xFFFFD700), // EPG Yellow
          surface: Colors.black,
        ),
        fontFamily: 'monospace',
      ),
      home: const NightstationScreen(),
    );
  }
}
