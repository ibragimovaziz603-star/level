import 'package:flutter/material.dart';

class MoveButton extends StatefulWidget {
  final IconData icon;
  final bool isLeft;
  final void Function(bool) onState;

  const MoveButton({
    super.key,
    required this.icon,
    required this.isLeft,
    required this.onState,
  });

  @override
  State<MoveButton> createState() => _MoveButtonState();
}

class _MoveButtonState extends State<MoveButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final glowColor = widget.isLeft ? const Color(0xFF38BDF8) : const Color(0xFFF472B6);
    return Listener(
      onPointerDown: (_) {
        widget.onState(true);
        setState(() => _pressed = true);
      },
      onPointerUp: (_) {
        widget.onState(false);
        setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        widget.onState(false);
        setState(() => _pressed = false);
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 70),
        curve: Curves.easeOut,
        scale: _pressed ? 0.93 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          width: 86,
          height: 86,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF050505), width: 4),
            boxShadow: [
              BoxShadow(color: const Color(0xFF000000), offset: Offset(0, _pressed ? 2 : 8), blurRadius: 0),
              BoxShadow(color: const Color(0xFF000000), offset: Offset(_pressed ? 2 : 5, _pressed ? 2 : 5), blurRadius: 0),
              if (_pressed)
                BoxShadow(color: glowColor.withAlpha(160), offset: Offset.zero, blurRadius: 20, spreadRadius: 2),
            ],
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _pressed
                  ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                  : [const Color(0xFF64748B), const Color(0xFF334155), const Color(0xFF1E293B)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 7, left: 10, right: 10,
                child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(_pressed ? 35 : 95),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                bottom: 7, left: 10, right: 10,
                child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(_pressed ? 170 : 115),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Center(
                child: Icon(
                  widget.icon,
                  color: _pressed
                      ? (widget.isLeft ? const Color(0xFF7DD3FC) : const Color(0xFFF9A8D4))
                      : Colors.white,
                  size: 46,
                  shadows: const [
                    Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}