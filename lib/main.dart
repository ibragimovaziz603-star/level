import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'skins/sprites.dart';
import 'skins/entry_screen.dart';
import 'app/app.dart';
import 'screens/hub_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await loadAllSprites();
  await EntryScreen.preload();
  await HubScreen.preload();
  runApp(const PixelDevilApp());
}