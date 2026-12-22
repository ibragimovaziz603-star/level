import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class FloorTheme {
  final Color dirtMain, dirtDark, dirtLight, grassTop, grassHighlight, grassEdge;
  const FloorTheme({
    required this.dirtMain,
    required this.dirtDark,
    required this.dirtLight,
    required this.grassTop,
    required this.grassHighlight,
    required this.grassEdge,
  });

  static const classic = FloorTheme(
    dirtMain: Color(0xFF6B4423),
    dirtDark: Color(0xFF4E3018),
    dirtLight: Color(0xFF82552E),
    grassTop: Color(0xFF5B8C32),
    grassHighlight: Color(0xFF74A843),
    grassEdge: Color(0xFF446B23),
  );

  static const darkBrown = FloorTheme(
    dirtMain: Color(0xFF3B2412),
    dirtDark: Color(0xFF28170A),
    dirtLight: Color(0xFF4D3019),
    grassTop: Color(0xFF5A3A1E),
    grassHighlight: Color(0xFF6F4A28),
    grassEdge: Color(0xFF422913),
  );
}

class FloorBlock extends PositionComponent {
  bool visible = true;
  bool falling = false;
  double fallVy = 0;
  double alpha = 1.0;

  final double baseX;
  final double baseY;
  final double baseWidth;
  final bool showSteps;
  final FloorTheme theme;

  FloorBlock({
    required this.baseX,
    required this.baseY,
    required this.baseWidth,
    required double height,
    this.showSteps = true,
    this.theme = FloorTheme.classic,
  }) : super(position: Vector2(baseX, baseY), size: Vector2(baseWidth, height));

  void triggerFallAnim() {
    if (falling || !visible) return;
    falling = true;
    fallVy = 45;
  }

  void restoreGeometry() {
    position.setValues(baseX, baseY);
    size.x = baseWidth;
    visible = true;
    falling = false;
    fallVy = 0;
    alpha = 1.0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (falling && visible) {
      fallVy += 720 * dt;
      position.y += fallVy * dt;
      alpha = (alpha - dt * 1.5).clamp(0.0, 1.0);
      if (position.y > baseY + 320) {
        visible = false;
        falling = false;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!visible || size.x <= 0 || alpha <= 0) return;
    final a = alpha.clamp(0.0, 1.0);
    final w = size.x + 1.2;
    final h = size.y;

    const stepW = 14.0;
    const stepH = 22.0;
    const numSteps = 5;
    final double stepZoneW = showSteps ? numSteps * stepW : 0.0;

    final poly = Path()..moveTo(-0.6, 0);
    if (showSteps && w > stepZoneW + 20) {
      final flatEnd = w - stepZoneW;
      poly.lineTo(flatEnd, 0);
      double curX = flatEnd;
      double curY = 0;
      for (int i = 0; i < numSteps; i++) {
        curY += stepH;
        poly.lineTo(curX, curY);
        curX += stepW;
        poly.lineTo(curX, curY);
      }
      poly.lineTo(curX, h);
    } else {
      poly.lineTo(w, 0);
      poly.lineTo(w, h);
    }
    poly.lineTo(-0.6, h);
    poly.close();

    canvas.drawPath(poly, Paint()..color = const Color(0xFF050505).withAlpha((a * 255).round()));
  }
}

class TempWallComponent extends PositionComponent {
  bool active = false;
  double timer = 0;
  final VoidCallback? onExpired;

  TempWallComponent({
    required super.position,
    required super.size,
    this.onExpired,
  });

  void spawnFor(double seconds) {
    active = true;
    timer = seconds;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (active) {
      timer -= dt;
      if (timer <= 0) {
        active = false;
        timer = 0;
        onExpired?.call();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, size.y),
      Paint()..color = const Color(0xFF050505),
    );
  }
}