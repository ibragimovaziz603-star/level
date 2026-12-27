import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

class _Box extends PositionComponent {
  bool visible = true;
  final Color color;

  _Box(double x, double y, double w, double h, this.color)
      : super(position: Vector2(x, y), size: Vector2(w, h), priority: 2);

  @override
  void render(Canvas canvas) {
    if (visible) canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), Paint()..color = color);
  }
}

/// Tosh, arra yoki tushuvchi tikan
class _Hazard extends PositionComponent {
  final String kind; // 'stone', 'saw', 'spike', 'rock'
  final double r;
  final double trigger;
  final double homeX;
  bool active = false;
  bool done = false;
  double angle0 = 0;

  _Hazard(this.kind, double x, double y, this.r, {this.trigger = 0})
      : homeX = x,
        super(position: Vector2(x, y), size: Vector2.all(r * 2), priority: 5);

  bool get shown => !done && (active || kind == 'saw');

  Offset get mid => Offset(position.x + r, position.y + r);

  bool hits(Rect body) {
    if (!shown) return false;
    final c = mid;
    final dx = c.dx - c.dx.clamp(body.left, body.right);
    final dy = c.dy - c.dy.clamp(body.top, body.bottom);
    return dx * dx + dy * dy < (r - 4) * (r - 4);
  }

  @override
  void render(Canvas canvas) {
    if (!shown) return;
    final c = Offset(r, r);
    if (kind == 'spike') {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(r * 2, 0)
        ..lineTo(r, r * 2)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFF111111));
      return;
    }
    final saw = kind == 'saw';
    canvas.drawCircle(c, r, Paint()..color = saw ? const Color(0xFFD1D5DB) : const Color(0xFF8B5A2B));
    final line = Paint()
      ..strokeWidth = 4
      ..color = const Color(0xFF2B1208);
    for (var i = 0; i < (saw ? 8 : 3); i++) {
      final a = angle0 + i * pi / (saw ? 4 : 1.5);
      canvas.drawLine(c, c + Offset(cos(a), sin(a)) * r, line);
    }
  }
}

class _Button extends PositionComponent {
  _Button(double x, double y)
      : super(position: Vector2(x, y - 12), size: Vector2(40, 12), priority: 4);

  @override
  void render(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(6, 0, 28, 7), Paint()..color = const Color(0xFF16A34A));
    canvas.drawRect(const Rect.fromLTWH(2, 7, 36, 5), Paint()..color = const Color(0xFF2B1208));
  }
}

/// ZONA 12: 2 qavat
class Zone12Controller extends ZoneBase {
  Zone12Controller(super.game);

  static const double _slideTime = 0.9;
  static const double _slideH = 750;

  int _level = 1;
  double _clock = 0;
  double _edgeTime = 0;
  double? _fallX;
  bool _onGround = true;
  double _slide = -1;
  double _lastOff = 0;
  final Vector2 _from = Vector2.zero();

  final List<PositionComponent> _parts = [];
  List<PositionComponent> _oldParts = [];
  final List<FloorBlock> _blocks = [];
  final List<List<double>> _segments = [];
  final List<_Hazard> _hazards = [];
  final List<_Box> _spikes = [];
  final Map<_Box, double> _crumble = {};
  final Map<_Box, FloorBlock> _crumbleBlocks = {};
  _Button? _button;
  _Box? _laser;
  _Box? _chaser;

  double get _gy => game.groundY;
  double _startX(int level) => level == 2 ? 1350 : game.startPos.x;

  @override
  void load() {
    game.add(RectangleComponent(
      position: Vector2(-500, -1200),
      size: Vector2(3000, 3000),
      paint: Paint()..color = const Color(0xFFF9B707),
      priority: -1000,
    ));
    game.finishDoor = FinishDoorComponent(
      position: Vector2(-2000, _gy - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
    game.maxPlayerX = 1400;
    reset();
  }

  void _add(PositionComponent c, double off) {
    c.position.y += off;
    _parts.add(c);
    game.add(c);
  }

  void _build(int level, double off) {
    _segments.clear();
    _hazards.clear();
    _spikes.clear();
    _crumble.clear();
    _button = null;
    _laser = null;
    _chaser = null;

    _Box spike(double x) => _Box(x, _gy - 18, 30, 18, const Color(0xFF111111));

    if (level == 1) {
      _segments.addAll([[0, 300], [380, 680], [900, 2000]]);
      for (final x in [720.0, 815.0]) {
        _crumble[_Box(x, _gy, 55, 16, const Color(0xFF6B7280))] = -1;
      }
      _spikes.add(spike(1000));
      _hazards.addAll([
        _Hazard('stone', 1300, _gy - 36, 18, trigger: 100),
        _Hazard('stone', 1300, _gy - 36, 18, trigger: 420),
        _Hazard('spike', 520, _gy - 330, 16, trigger: 440),
      ]);
      _button = _Button(1130, _gy);
    } else {
      // o'ngdan chapga
      _segments.addAll([[0, 300], [380, 640], [700, 960], [1040, 2000]]);
      _hazards.addAll([
        _Hazard('saw', 812, _gy - 36, 18),
        _Hazard('rock', 110, _gy - 360, 30, trigger: 250),
      ]);
      _laser = _Box(500, _gy - 450, 8, 450, const Color(0xFFDC2626));
      _chaser = _Box(1520, _gy - 450, 40, 450, const Color(0xFF050505));
    }

    for (final s in _segments) {
      _add(_Box(s[0], _gy, s[1] - s[0], 700, const Color(0xFF050505)), off);
    }
    for (final c in <PositionComponent>[..._crumble.keys, ..._spikes, ..._hazards]) {
      _add(c, off);
    }
    for (final c in [_button, _laser, _chaser]) {
      if (c != null) _add(c, off);
    }
  }

  FloorBlock _block(double x, double width, double height) {
    final b = FloorBlock(
      baseX: x,
      baseY: _gy,
      baseWidth: width,
      height: height,
      showSteps: false,
    );
    game.blocks.add(b);
    game.add(b);
    _blocks.add(b);
    return b;
  }

  void _removeBlock(FloorBlock b) {
    _blocks.remove(b);
    game.blocks.remove(b);
    b.removeFromParent();
  }

  void _solidify() {
    for (final s in _segments) {
      _block(s[0], s[1] - s[0], 700);
    }
    _crumbleBlocks.clear();
    for (final c in _crumble.keys) {
      _crumbleBlocks[c] = _block(c.position.x, c.size.x, 16);
    }
  }

  @override
  void reset() {
    for (final c in [..._parts, ..._oldParts]) {
      c.removeFromParent();
    }
    _parts.clear();
    _oldParts = [];
    List.of(_blocks).forEach(_removeBlock);

    _level = 1;
    _clock = 0;
    _edgeTime = 0;
    _fallX = null;
    _onGround = true;
    _slide = -1;

    _build(1, 0);
    _solidify();

    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.finishDoor.position.setValues(-2000, _gy - 76);
    game.player.position.setValues(_startX(1), game.startPos.y);
  }

  @override
  bool get canFinish => _level == 2 && _slide < 0;

  void _die(String message) {
    game.onBanner?.call(message);
    game.respawnPlayer();
  }

  void _goUp() {
    _level = 2;
    _oldParts = [..._parts];
    _parts.clear();
    List.of(_blocks).forEach(_removeBlock);
    _build(2, -_slideH);
    game.finishDoor.position.setValues(30, _gy - 76 - _slideH);
    _from.setFrom(game.player.position);
    _slide = 0;
    _lastOff = 0;
    _clock = 0;
    game.onBanner?.call('2-qavatga!');
  }

  void _updateSlide(double dt) {
    final p = game.player;
    _slide += dt / _slideTime;
    final t = _slide.clamp(0.0, 1.0).toDouble();
    final off = _slideH * t * t * (3 - 2 * t);
    for (final c in [..._parts, ..._oldParts]) {
      c.position.y += off - _lastOff;
    }
    game.finishDoor.position.y += off - _lastOff;
    _lastOff = off;

    p.position.x = _from.x + (_startX(2) - _from.x) * t;
    p.position.y = _from.y + (game.startPos.y - _from.y) * t - 4 * 160 * t * (1 - t);
    p.vy = 0;
    p.grounded = false;

    if (t >= 1) {
      for (final c in _oldParts) {
        c.removeFromParent();
      }
      _oldParts = [];
      _solidify();
      _slide = -1;
      _onGround = true;
      p.grounded = true;
    }
  }

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;
    if (_slide >= 0) {
      _updateSlide(dt);
      return;
    }

    final p = game.player;
    final cx = p.position.x + p.size.x * 0.5;
    final bottom = p.position.y + p.size.y;
    final body = Rect.fromLTWH(
      p.position.x + p.size.x * 0.3,
      p.position.y,
      p.size.x * 0.4,
      p.size.y,
    );
    _clock += dt;

    for (final h in _hazards) {
      if (!h.active && !h.done && h.kind != 'saw') {
        h.active = _level == 2 ? cx < h.trigger : cx > h.trigger;
      }
      if (h.kind == 'saw') {
        h.position.x = h.homeX + sin(_clock * 2) * 30;
        h.angle0 += dt * 10;
      } else if (h.active && h.kind == 'stone') {
        h.position.x -= 200 * dt;
        h.angle0 -= dt * 9;
        if (h.position.x < -60) h.done = true;
      } else if (h.active && !h.done) {
        h.position.y += 520 * dt;
        if (h.position.y + h.r * 2 >= _gy) h.done = true;
      }
      if (h.hits(body)) {
        _die('Ezildingiz!');
        return;
      }
    }

    for (final s in _spikes) {
      if (body.overlaps(s.toRect().deflate(4))) {
        _die('Tikanga tushdingiz!');
        return;
      }
    }

    final laser = _laser;
    if (laser != null) {
      laser.visible = _clock % 2.4 < 1.2;
      if (laser.visible && body.overlaps(laser.toRect())) {
        _die('Lazer!');
        return;
      }
    }

    final chaser = _chaser;
    if (chaser != null && _clock > 1.5) {
      chaser.position.x -= 90 * dt;
      if (body.right >= chaser.position.x) {
        _die('Devor yetib oldi!');
        return;
      }
    }

    for (final c in _crumble.keys.toList()) {
      var left = _crumble[c]!;
      final standing = c.visible &&
          (bottom - _gy).abs() <= 4 &&
          body.right >= c.position.x &&
          body.left <= c.position.x + c.size.x;
      if (left < 0 && standing) left = 0.35;
      if (left > 0) {
        left -= dt;
        if (left <= 0) {
          left = 0;
          c.visible = false;
          _removeBlock(_crumbleBlocks[c]!);
        }
      }
      _crumble[c] = left;
    }

    bool ground(double from, double to) => game.blocks.any(
          (b) => to >= b.position.x && from <= b.position.x + b.size.x,
        );
    final atFloor = p.vy >= 0 && bottom >= _gy - 4 && bottom <= _gy + 20;
    if (_fallX == null && atFloor && !ground(cx, cx)) {
      final onEdge = ground(cx - 10, cx + 10);
      _edgeTime = onEdge ? 0 : _edgeTime + dt;
      if (onEdge || (_onGround && _edgeTime < 0.14)) {
        p.position.y = _gy - p.size.y;
        p.vy = 0;
        p.grounded = true;
        _onGround = true;
      } else {
        _fallX = p.position.x;
      }
    } else {
      _edgeTime = 0;
      _onGround = atFloor;
    }
    if (_fallX != null) {
      p.position.x = _fallX!;
      p.position.y += 450 * dt;
      p.grounded = false;
    }
    if (p.position.y + p.size.y > _gy + 120) {
      _die('Chuqurga tushdingiz!');
      return;
    }

    if (_button != null && body.overlaps(_button!.toRect())) _goUp();
  }
}