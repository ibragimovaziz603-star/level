import 'package:flutter/material.dart';

class JumpButton extends StatefulWidget {
  final VoidCallback onTap;
  const JumpButton({super.key, required this.onTap});

  @override
  State<JumpButton> createState() => _JumpButtonState();
}

class _JumpButtonState extends State<JumpButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        widget.onTap();
        setState(() => _pressed = true);
      },
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        scale: _pressed ? 0.92 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF050505), width: 5),
            boxShadow: [
              BoxShadow(color: const Color(0xFF000000), offset: Offset(0, _pressed ? 3 : 9), blurRadius: 0),
              BoxShadow(color: const Color(0xFF000000), offset: Offset(_pressed ? 2 : 6, _pressed ? 2 : 6), blurRadius: 0),
              BoxShadow(
                color: const Color(0xFFEF4444).withAlpha(_pressed ? 210 : 90),
                offset: Offset.zero,
                blurRadius: _pressed ? 24 : 12,
                spreadRadius: _pressed ? 3 : 1,
              ),
            ],
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.5),
              radius: 1.1,
              colors: _pressed
                  ? [const Color(0xFF991B1B), const Color(0xFF7F1D1D)]
                  : [const Color(0xFFF87171), const Color(0xFFEF4444), const Color(0xFF991B1B)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 10, left: 20, right: 20,
                child: Container(
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(_pressed ? 45 : 85),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              Positioned(
                bottom: 12, left: 24, right: 24,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(130),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              Center(
                child: Text(
                  'JUMP',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    fontSize: _pressed ? 16 : 18,
                    letterSpacing: 1.8,
                    shadows: const [
                      Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}