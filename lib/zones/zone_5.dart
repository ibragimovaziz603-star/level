import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

/// Piksel uslubidagi tikan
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

/// Zona 5 tugmasi
class Zone5Button extends PositionComponent {
  final double centerX;
  bool pressed = false;

  Zone5Button({required this.centerX, required double groundY})
      : super(
          position: Vector2(centerX - 12, groundY - 9),
          size: Vector2(24, 9),
          priority: 10,
        );

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawRect(
      const Rect.fromLTWH(0, 6, 24, 3),
      Paint()..color = const Color(0xFF18181B),
    );
    canvas.drawRect(
      Rect.fromLTWH(3, pressed ? 4 : 0, 18, pressed ? 2 : 6),
      Paint()..color = const Color(0xFFDC2626),
    );
  }
}

/// ZONA 5
class Zone5Controller extends ZoneBase {
  Zone5Controller(super.game);

  static const double _walkBeforeSpikes = 140;
  static const double _spikeAhead = 180;
  static const double _secondWaveDistance = 140;
  static const int _extraEachSide = 5;

  final List<PixelSpike> _spikes = [];
  Zone5Button? _bombButton;
  Zone5Button? _clearButton;

  static const double _boxHeight = 45;
  static const double _hiddenTime = 2.5;
  static const double _riseTime = 0.25;
  static const double _upTime = 1.5;
  static const double _pitX = 1310;
  static const double _pitWidth = 64;

  static const _boxAreas = [(524.0, 132.0), (974.0, 196.0)];

  final List<FloorBlock> _boxes = [];
  final List<PixelSpike> _timedSpikes = [];
  FloorBlock? _lid;
  RectangleComponent? _fallingPiece;
  bool _cleared = false;
  double? _prevBottom;
  double _prevCenterX = 0;
  double _timer = 0;
  double _rise = 0;

  int stage = 0;
  double _spikeCenterX = 0;
  double? _spawnX;

  @override
  void load() {
    final gy = game.groundY;

    game.add(RectangleComponent(
      position: Vector2(0, -500),
      size: Vector2(2400, 2000),
      paint: Paint()..color = const Color(0xFFF9B707),
      priority: -1000,
    ));

    _addBlock(0, gy, _pitX, 700);
    _addBlock(_pitX + _pitWidth, gy, 2400 - _pitX - _pitWidth, 700);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(1430, gy - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
    game.maxPlayerX = 1482;

    reset();
  }

  @override
  void reset() {
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.reversed = false;

    _removeSpikes();

    for (final b in _boxes) {
      game.blocks.remove(b);
      b.removeFromParent();
    }
    _boxes.clear();
    for (final s in _timedSpikes) {
      s.removeFromParent();
    }
    _timedSpikes.clear();
    _fallingPiece?.removeFromParent();
    _fallingPiece = null;
    _lid ??= _addBlock(_pitX, game.groundY, _pitWidth, 700);
    _cleared = false;
    _prevBottom = null;
    _timer = 0;
    _rise = 0;

    _bombButton?.removeFromParent();
    _bombButton = null;
    _clearButton?.removeFromParent();
    _clearButton = null;

    stage = 0;
    _spikeCenterX = 0;
    _spawnX = null;
  }

  FloorBlock _addBlock(double x, double y, double width, double height) {
    final block = FloorBlock(
      baseX: x,
      baseY: y,
      baseWidth: width,
      height: height,
      showSteps: false,
    );
    game.blocks.add(block);
    game.add(block);
    return block;
  }

  void _buildCourse() {
    final gy = game.groundY;
    _cleared = true;
    for (final (x, width) in _boxAreas) {
      _boxes.add(_addBlock(x, gy - _boxHeight, width, _boxHeight));
    }

    for (var i = 0; i < 26; i++) {
      final s = PixelSpike(
        position: Vector2(659.0 + i * 12, gy),
        size: Vector2(12, 20),
      )..scale = Vector2(1, 0);
      _timedSpikes.add(s);
      game.add(s);
    }
  }

  void _updateCourse(double dt) {
    if (!_cleared) return;

    _timer = (_timer + dt) % (_hiddenTime + _upTime + _riseTime * 2);
    final t = _timer - _hiddenTime;
    if (t < 0) {
      _rise = 0;
    } else if (t < _riseTime) {
      _rise = t / _riseTime;
    } else if (t < _riseTime + _upTime) {
      _rise = 1;
    } else {
      _rise = math.max(0.0, 1 - (t - _riseTime - _upTime) / _riseTime);
    }
    for (final s in _timedSpikes) {
      s.scale = Vector2(1, _rise);
      s.position.y = game.groundY - 20 * _rise;
    }

    final centerX = game.player.position.x + game.player.size.x * 0.5;
    if (_lid != null && centerX >= _pitX - 20) {
      game.blocks.remove(_lid);
      _lid!.removeFromParent();
      _lid = null;
      _fallingPiece = RectangleComponent(
        position: Vector2(_pitX, game.groundY),
        size: Vector2(_pitWidth, 700),
        paint: Paint()..color = const Color(0xFF050505),
      );
      game.add(_fallingPiece!);
    }
    _fallingPiece?.position.y += 600 * dt;
  }

  void _collideBoxes() {
    if (!_cleared) return;
    final p = game.player;
    final top = game.groundY - _boxHeight;

    for (final (x, width) in _boxAreas) {
      final overlaps = p.position.x + p.size.x * 0.75 > x &&
          p.position.x + p.size.x * 0.25 < x + width;
      if (!overlaps) continue;

      final bottom = p.position.y + p.size.y;
      final wasAbove = (_prevBottom ?? bottom) <= top + 4;

      if (wasAbove && bottom >= top) {
        p.position.y = top - p.size.y;
        p.grounded = true;
      } else if (!wasAbove && bottom > top + 4) {
        final fromLeft = _prevCenterX < x + width / 2;
        p.position.x = fromLeft
            ? x - p.size.x * 0.75
            : x + width - p.size.x * 0.25;
      }
    }

    _prevBottom = p.position.y + p.size.y;
    _prevCenterX = p.position.x + p.size.x * 0.5;
  }

  void _addSpike(double x) {
    final s = PixelSpike(
      position: Vector2(x, game.groundY - 20),
      size: Vector2(12, 20),
    );
    _spikes.add(s);
    game.add(s);
  }

  void _removeSpikes() {
    for (final s in _spikes) {
      s.removeFromParent();
    }
    _spikes.clear();
  }

  bool _isOnButton(Zone5Button button, double centerX, double bottom) =>
      game.player.grounded &&
      bottom > game.groundY - 4 &&
      (centerX - button.centerX).abs() < 12;

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;

    _collideBoxes();

    final p = game.player;
    final gy = game.groundY;
    final centerX = p.position.x + p.size.x * 0.5;
    final bottom = p.position.y + p.size.y;
    final left = p.position.x + p.size.x * 0.25;
    final right = p.position.x + p.size.x * 0.75;

    final spawnX = _spawnX ??= centerX;

    const clearX = 52.0;
    const bombX = 156.0;

    _updateCourse(dt);

    if (bottom > gy + 120) {
      game.respawnPlayer();
      return;
    }

    if (stage == 0 && centerX >= spawnX + _walkBeforeSpikes) {
      stage = 1;
      _spikeCenterX = centerX + _spikeAhead;

      for (var i = -3; i < 3; i++) {
        _addSpike(_spikeCenterX + i * 12);
      }

      _bombButton = Zone5Button(
        centerX: bombX,
        groundY: gy,
      );
      game.add(_bombButton!);
      game.onBanner?.call('Oldinda tikan! Sakrab o\'t!');
    }

    if (stage == 1 && centerX >= _spikeCenterX - _secondWaveDistance) {
      stage = 2;

      for (var i = 0; i < _extraEachSide; i++) {
        _addSpike(_spikeCenterX - 48 - i * 12);
        _addSpike(_spikeCenterX + 36 + i * 12);
      }

      _clearButton = Zone5Button(
        centerX: clearX,
        groundY: gy,
      );
      game.add(_clearButton!);
      game.onBanner?.call('Tikanlar ko\'paydi! Orqaga qara!');
    }

    if (_bombButton != null) {
      final on = _isOnButton(_bombButton!, centerX, bottom);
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
      final on = _isOnButton(_clearButton!, centerX, bottom);
      _clearButton!.pressed = on;
      if (on) {
        _clearButton!.removeFromParent();
        _clearButton = null;
        _removeSpikes();
        _buildCourse();
        game.onBanner?.call('Tikanlar olib tashlandi!');
      }
    }

    for (final s in [..._spikes, if (_rise > 0.5) ..._timedSpikes]) {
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