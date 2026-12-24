import 'dart:math';
import 'package:flutter/material.dart';
import '../models/pixel_skin.dart';
import '../game/painters.dart';

class SkinPreview extends StatefulWidget {
  final PixelSkin skin;
  final bool animate;
  const SkinPreview({super.key, required this.skin, this.animate = true});

  @override
  State<SkinPreview> createState() => _SkinPreviewState();
}

class _SkinPreviewState extends State<SkinPreview>
    with SingleTickerProviderStateMixin {
  static const double _loop = 12.0;
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 12));
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant SkinPreview old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.animate && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final d = min(box.maxWidth, box.maxHeight);
      return Center(
        child: SizedBox(
          width: d,
          height: d,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = widget.animate ? _c.value * _loop : 0.0;
              double phone = 0, walk = 0;
              if (t >= 2 && t < 3) {
                phone = t - 2;
              } else if (t >= 3 && t < 8) {
                phone = 1;
              } else if (t >= 8 && t < 9) {
                phone = 9 - t;
              } else if (t >= 9) {
                walk = (t - 9) * 4.5;
              }
              return CustomPaint(
                painter: PixelCharacterPainter(
                  skin: widget.skin,
                  walkPhase: walk,
                  facingRight: true,
                  clock: t,
                  phone: phone,
                ),
                // MUHIM: shaffof fon — CustomPaint hech narsa chizmaydi
              );
            },
          ),
        ),
      );
    });
  }
}