import 'package:flutter/material.dart';
import 'router.dart';

class PixelDevilApp extends StatelessWidget {
  const PixelDevilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pixel Devil',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E1428),
        fontFamily: 'monospace',
      ),
      home: const AppRouter(),
    );
  }
}