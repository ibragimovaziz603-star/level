import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'devil_game.dart';
import 'painters.dart' show PixelDoorPainter;

class _TreeParticle {
  double x, y, vx, vy, size, life;
  Color color;
  _TreeParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.life,
  });
}

class InteractiveMinecraftTree extends PositionComponent
    with TapCallbacks, HasGameReference<DevilPixelGame> {
  final bool isBirch;
  final double groundY;
  bool broken = false;
  final List<_TreeParticle> _particles = [];
  final Random _rng = Random();

  static const double _u = 16.0;

  InteractiveMinecraftTree({
    required this.isBirch,
    required double trunkX,
    required this.groundY,
  }) : super(
          position: Vector2(trunkX - 3 * _u, groundY - 10 * _u),
          size: Vector2(7 * _u, 10 * _u),
        );

  Rect get canopyWalkRect {
    final topY = position.y + 1.2 * _u;
    return Rect.fromLTWH(position.x + 0.6 * _u, topY, 5.8 * _u, 14);
  }

  void restoreTree() {
    broken = false;
    _particles.clear();
  }

  void breakTree() {
    if (broken) return;
    broken = true;
    for (int i = 0; i < 28; i++) {
      final isLeaf = i < 18;
      final col = isLeaf
          ? (i % 3 == 0 ? const Color(0xFF5D993A) : const Color(0xFF3E6B29))
          : (isBirch ? const Color(0xFFE5E7EB) : const Color(0xFF6D4C2F));
      _particles.add(_TreeParticle(
        x: size.x * 0.5 + (_rng.nextDouble() - 0.5) * 44,
        y: size.y * 0.45 + (_rng.nextDouble() - 0.5) * 48,
        vx: (_rng.nextDouble() - 0.5) * 190,
        vy: -60 - _rng.nextDouble() * 140,
        size: 6 + _rng.nextDouble() * 6,
        color: col,
        life: 0.75 + _rng.nextDouble() * 0.35,
      ));
    }
    game.onBanner?.call(
      isBirch ? 'Qayin daraxti buzildi!' : 'Eman daraxti buzildi!',
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!broken) breakTree();
  }

  void _px(Canvas canvas, double x, double y, double w, double h, Color color) {
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
  }

  @override
  void update(double dt) {
    super.update(dt);
    for (final p in List<_TreeParticle>.from(_particles)) {
      p.vy += 460 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      if (p.life <= 0) _particles.remove(p);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    for (final p in _particles) {
      final a = p.life.clamp(0.0, 1.0);
      _px(
        canvas,
        p.x,
        p.y,
        p.size,
        p.size,
        p.color.withAlpha((a * 255).round()),
      );
    }

    if (broken) return;

    final trunkX = 3.0 * _u;
    final baseY = size.y;

    for (int i = 1; i <= 6; i++) {
      final y = baseY - i * _u;
      if (isBirch) {
        _px(canvas, trunkX, y, _u, _u, const Color(0xFFF1F5F9));
        _px(
          canvas,
          trunkX + _u * 0.72,
          y,
          _u * 0.28,
          _u,
          const Color(0xFFCBD5E1),
        );
        _px(
          canvas,
          trunkX + _u * 0.18,
          y + _u * 0.3,
          _u * 0.4,
          _u * 0.16,
          const Color(0xFF27272A),
        );
        if (i % 2 == 0) {
          _px(
            canvas,
            trunkX + _u * 0.42,
            y + _u * 0.65,
            _u * 0.32,
            _u * 0.16,
            const Color(0xFF27272A),
          );
        }
      } else {
        _px(canvas, trunkX, y, _u, _u, const Color(0xFF744F2E));
        _px(
          canvas,
          trunkX + _u * 0.7,
          y,
          _u * 0.3,
          _u,
          const Color(0xFF52351C),
        );
        _px(
          canvas,
          trunkX + _u * 0.22,
          y + _u * 0.15,
          _u * 0.18,
          _u * 0.7,
          const Color(0xFF5A3B20),
        );
      }
    }

    final topY = 1.2 * _u;
    final leafDark = isBirch ? const Color(0xFF2E5222) : const Color(0xFF274A1C);
    final leafMid = isBirch ? const Color(0xFF41702D) : const Color(0xFF3A6627);
    final leafLight = isBirch ? const Color(0xFF5A943B) : const Color(0xFF518734);

    final rows = [
      (2, 0, 3, leafLight),
      (1, 1, 5, leafMid),
      (0, 2, 7, leafMid),
      (1, 3, 5, leafDark),
      (2, 4, 3, leafDark),
    ];
    for (final (dx, dy, wBlocks, col) in rows) {
      for (int b = 0; b < wBlocks; b++) {
        final bx = (dx + b) * _u;
        final by = topY + dy * _u;
        _px(canvas, bx, by, _u, _u, col);
        if ((b + dy) % 2 == 0) {
          _px(canvas, bx + 2, by + 2, _u * 0.42, _u * 0.42, leafLight);
        }
      }
    }
  }
}

class MinecraftSceneryComponent extends PositionComponent {
  final double groundY;

  MinecraftSceneryComponent({required this.groundY}) : super() {
    position = Vector2.zero();
  }

  void _px(Canvas canvas, double x, double y, double w, double h, Color color) {
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
  }

  void _drawGrassTuft(
    Canvas canvas,
    double x,
    double baseY, {
    bool withFlower = false,
  }) {
    const g1 = Color(0xFF4B7C2A);
    const g2 = Color(0xFF689F38);
    _px(canvas, x, baseY - 8, 3, 8, g1);
    _px(canvas, x + 4, baseY - 11, 3, 11, g2);
    _px(canvas, x + 8, baseY - 7, 3, 7, g1);
    if (withFlower) {
      _px(canvas, x + 3, baseY - 14, 5, 4, const Color(0xFFFACC15));
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    for (final gx in [
      120.0,
      290.0,
      410.0,
      520.0,
      650.0,
      790.0,
      950.0,
      1120.0,
    ]) {
      _drawGrassTuft(canvas, gx, groundY, withFlower: gx == 410.0 || gx == 790.0);
    }
  }
}

class SpearPort extends RectangleComponent {
  final double dirX;
  SpearPort({required Vector2 position, required this.dirX})
      : super(
          position: position,
          size: Vector2(22, 32),
          paint: Paint()..color = const Color(0xFF09090B),
        );
}

class SpearBolt extends PositionComponent {
  final double dirX;
  SpearBolt({required Vector2 position, required this.dirX})
      : super(position: position, size: Vector2(36, 12));

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.save();
    if (dirX < 0) {
      canvas.translate(size.x, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, size.y * 0.35, size.x * 0.65, size.y * 0.3),
      Paint()..color = const Color(0xFF92400E),
    );
    final tip = Path()
      ..moveTo(size.x * 0.65, 0)
      ..lineTo(size.x, size.y * 0.5)
      ..lineTo(size.x * 0.65, size.y)
      ..close();
    canvas.drawPath(tip, Paint()..color = const Color(0xFFDC2626));
    canvas.restore();
  }
}

class MysteryBox extends PositionComponent {
  bool opened = false;
  MysteryBox({required Vector2 position})
      : super(position: position, size: Vector2(36, 36));

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.x, size.y),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFF59E0B),
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: '?',
        style: TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w900,
          fontSize: 20,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((size.x - tp.width) / 2, (size.y - tp.height) / 2));
  }
}

class FinishDoorComponent extends PositionComponent {
  bool isOpen = false;
  bool visible = true; // <-- QO'SHILDI (zone_3.dart xatosi uchun)
  double openProgress = 0.0;

  FinishDoorComponent({required super.position, required super.size});

  @override
  void update(double dt) {
    super.update(dt);
    if (isOpen && openProgress < 1.0) {
      openProgress = (openProgress + dt * 3.5).clamp(0.0, 1.0);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!visible) return; // <-- QO'SHILDI
    super.render(canvas);
    PixelDoorPainter(openProgress: openProgress)
        .paint(canvas, Size(size.x, size.y));
  }
}