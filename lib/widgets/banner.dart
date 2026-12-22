import 'package:flutter/material.dart';

class BannerOverlay extends StatelessWidget {
  final String message;
  const BannerOverlay({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 12,
      left: 24,
      right: 24,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2A2F4A), Color(0xFF1A1F35)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFFACC15), width: 2.5),
            boxShadow: const [
              BoxShadow(color: Color(0xFFFFD54F), offset: Offset(0, 0), blurRadius: 14, spreadRadius: 1),
              BoxShadow(color: Color(0xFF000000), offset: Offset(5, 5), blurRadius: 0),
            ],
          ),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFFACC15),
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              fontSize: 14,
              letterSpacing: 0.5,
              decoration: TextDecoration.none,
              shadows: [
                Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}