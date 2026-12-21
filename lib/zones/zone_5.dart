import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import 'zone_4.dart' show FloorButton;

/// Piksel uslubidagi tikan (kichik va eniga ko'p)
class PixelSpike extends PositionComponent {
  PixelSpike({required super.position, required super.size});

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final u = size.x / 6.0;
    void px(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x * u, y * u, w * u, h * u), Paint()..color = c);

    const light = Color(0xFFF1F5F9);
    const mid = Color(0xFFCBD5E1);
    const dark = Color(0xFF64748B);
    const outline = Color(0xFF18181B);

    px(2.5, 0, 1, 1, outline);
    px(2, 1, 2, 1, light);
    px(1.5, 2, 3, 1, light);
    px(1, 3, 4, 1, light);
    px(1.5, 4, 3, 1, mid);
    px(0.5, 5, 5, 1, light);
    px(1, 6, 4, 1, mid);
    px(0.5, 7, 5, 1, light);
    px(0.5, 8, 1, 3, dark);
    px(4.5, 8, 1, 3, dark);
    px(1, 8, 4, 3, mid);
  }
}

/// ZONA 5
class Zone5Controller {
  final DevilPixelGame game;
  Zone5Controller(this.game);

  final List<PixelSpike> _spikes3 = [];
  final List<PixelSpike> _spikes4 = [];
  FloorButton? _bombButton;
  FloorButton? _clearButton;

  int stage = 0;
  double _spikeCenterX = 0;
  double _secondButtonDelay = 0;
  bool _clearButtonPending = false;

  void load() {
    final gy = game.groundY;

    game.add(RectangleComponent(
      position: Vector2(0, -500),
      size: Vector2(2400, 2000),
      paint: Paint()..color = const Color(0xFFF9B707),
      priority: -1000,
    ));

    final floor = FloorBlock(
      baseX: 0,
      baseY: gy,
      baseWidth: 2400,
      height: 700,
      showSteps: false,
    );
    game.blocks.add(floor);
    game.add(floor);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(1378, gy - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
    game.maxPlayerX = 1430;

    reset();
  }

  void reset() {
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.reversed = false;

    for (final s in List<PixelSpike>.from(_spikes3)) {
      s.removeFromParent();
    }
    _spikes3.clear();

    for (final s in List<PixelSpike>.from(_spikes4)) {
      s.removeFromParent();
    }
    _spikes4.clear();

    _bombButton?.removeFromParent();
    _bombButton = null;
    _clearButton?.removeFromParent();
    _clearButton = null;

    stage = 0;
    _spikeCenterX = 0;
    _secondButtonDelay = 0;
    _clearButtonPending = false;
  }

  void update(double dt) {
    if (game.finished || game.enteringDoor) return;

    final p = game.player;
    final gy = game.groundY;
    final centerX = p.position.x + p.size.x * 0.5;
    final bottom = p.position.y + p.size.y;
    final left = p.position.x + p.size.x * 0.25;
    final right = p.position.x + p.size.x * 0.75;

    // 1) User ozgina yurgach: oldida ko'p tikan (eniga) chiqadi
    if (stage == 0 && centerX >= 180) {
      stage = 1;
      _spikeCenterX = centerX + 180;
      // Eniga 6 ta tikan (kichik)
      const xs = [-30.0, -18.0, -6.0, 6.0, 18.0, 30.0];
      for (final dx in xs) {
        final s = PixelSpike(
          position: Vector2(_spikeCenterX + dx, gy - 20),
          size: Vector2(12, 20),
        );
        _spikes3.add(s);
        game.add(s);
      }
      game.onBanner?.call('Oldinda ko\'p tikan chiqdi! Sakrab o\'t!');
    }

    // 2) Oldiga borishga ozgina qolganda: 2 yonidan ko'p tikan qo'shiladi
    if (stage == 1 && centerX >= _spikeCenterX - 100) {
      stage = 2;
      const xs = [-54.0, -42.0, 42.0, 54.0, -66.0, 66.0];
      for (final dx in xs) {
        final s = PixelSpike(
          position: Vector2(_spikeCenterX + dx, gy - 20),
          size: Vector2(12, 20),
        );
        _spikes4.add(s);
        game.add(s);
      }
      game.onBanner?.call('Yana ko\'p tikan yonidan chiqdi!');
    }

    // 3) Tikanlar chiqib bo'lgach: orqada 1-tugma (Bomba) chiqadi
    if (stage == 2) {
      stage = 3;
      final bx = centerX - 90;
      _bombButton = FloorButton(index: 10, centerX: bx, groundY: gy);
      game.add(_bombButton!);
      _secondButtonDelay = 0.8;
      _clearButtonPending = true;
      game.onBanner?.call('Orqada 1-tugma (Bomba) chiqdi!');
    }

    // 4) 0.8s dan keyin orqada 2-tugma (Tozalash) chiqadi
    if (_clearButtonPending) {
      _secondButtonDelay -= dt;
      if (_secondButtonDelay <= 0) {
        _clearButtonPending = false;
        final bx = (centerX - 90) + 42;
        _clearButton = FloorButton(index: 11, centerX: bx, groundY: gy);
        game.add(_clearButton!);
        game.onBanner?.call('2-tugma (Tikanlarni tozalash) chiqdi!');
      }
    }

    // Tugmalarni bosish tekshiruvi
    if (_bombButton != null) {
      final on = p.grounded &&
          bottom > gy - 4 &&
          (centerX - _bombButton!.centerX).abs() < 16;
      _bombButton!.pressed = on;
      if (on) {
        _bombButton!.removeFromParent();
        _bombButton = null;
        game.onBanner?.call('Bomba portladi!');
        game.respawnPlayer();
        return;
      }
    }

    if (_clearButton != null) {
      final on = p.grounded &&
          bottom > gy - 4 &&
          (centerX - _clearButton!.centerX).abs() < 16;
      _clearButton!.pressed = on;
      if (on) {
        _clearButton!.removeFromParent();
        _clearButton = null;

        for (final s in List<PixelSpike>.from(_spikes3)) {
          s.removeFromParent();
        }
        _spikes3.clear();

        for (final s in List<PixelSpike>.from(_spikes4)) {
          s.removeFromParent();
        }
        _spikes4.clear();

        game.onBanner?.call('Tikanlar olib tashlandi!');
      }
    }

    // Tikanga tegish tekshiruvi
    for (final s in [..._spikes3, ..._spikes4]) {
      final overX = right > s.position.x + 2 &&
          left < s.position.x + s.size.x - 2;
      if (overX && bottom > gy - 10) {
        game.onBanner?.call('Tikanga tushdingiz!');
        game.respawnPlayer();
        return;
      }
    }
  }
}