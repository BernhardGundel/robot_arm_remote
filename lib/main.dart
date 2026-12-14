import 'package:flutter/material.dart';

import 'ble_controller.dart';
import 'screens/control_screen.dart';
import 'settings.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await ControlSettings.load();
  runApp(RobotRemoteApp(controller: BleController(settings)));
}

class RobotRemoteApp extends StatelessWidget {
  const RobotRemoteApp({super.key, required this.controller});

  final BleController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Roboterarm',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: ControlScreen(controller: controller),
    );
  }
}
