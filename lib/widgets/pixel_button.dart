import 'package:flutter/material.dart';

Widget pixelButton({
  required String label,
  required Color color,
  required VoidCallback onTap,
  IconData? icon,
  bool compact = false,
}) {
  final darker = Color.lerp(color, Colors.black, 0.35)!;
  final brighter = Color.lerp(color, Colors.white, 0.18)!;
  return GestureDetector(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        boxShadow: const [
          BoxShadow(color: Color(0xFF000000), offset: Offset(5, 5), blurRadius: 0),
        ],
        border: Border.all(color: Colors.black, width: 3),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 22,
          vertical: compact ? 10 : 14,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [brighter, color, darker],
          ),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: compact ? 16 : 18),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              softWrap: false,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: compact ? 13 : 16,
                letterSpacing: compact ? 1.0 : 1.5,
                fontFamily: 'monospace',
                decoration: TextDecoration.none,   // ← QO'SHILDI
              ),
            ),
          ],
        ),
      ),
    ),
  );
}