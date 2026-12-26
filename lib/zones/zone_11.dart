import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

/// Yer yoki qulaydigan tosh ko'rinishi
class _Ground extends PositionComponent {
  bool visible = true;
  final Color color;

  _Ground(double x, double y, double w, double h, this.color)
      : super(position: Vector2(x, y), size: Vector2(w, h), priority: 2);

  @override
  void render(Canvas canvas) {
    if (visible) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.x, size.y),
        Paint()..color = color,
      );
    }
  }
}

class _Button extends PositionComponent {
  Color color;
  bool visible = true;

  _Button(double x, double y, this.color)
      : super(position: Vector2(x, y - 12), size: Vector2(40, 12), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    canvas.drawRect(const Rect.fromLTWH(6, 0, 28, 7), Paint()..color = color);
    canvas.drawRect(
      const Rect.fromLTWH(2, 7, 36, 5),
      Paint()..color = const Color(0xFF2B1208),
    );
  }
}

class _Spikes extends PositionComponent {
  bool visible;
  final double baseX;
  final double move;
  final double? trigger;

  _Spikes(this.baseX, double y, {this.move = 0, this.trigger})
      : visible = trigger == null,
        super(
          position: Vector2(baseX, y - 18),
          size: Vector2(36, 18),
          priority: 4,
        );

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final path = Path();
    for (var i = 0; i < 3; i++) {
      path
        ..moveTo(i * 12.0, 18)
        ..lineTo(i * 12.0 + 6, 0)
        ..lineTo(i * 12.0 + 12, 18);
    }
    canvas.drawPath(path, Paint()..color = const Color(0xFF111111));
  }
}

/// Burchakdan sakraganda chiqib, keyin yo'qoladigan to'siq
class _Wall extends PositionComponent {
  static const double wallWidth = 24;

  double timer = -1;
  bool get up => timer > 0;

  /// Chap cheti yer burchagiga tekis
  _Wall.leftEdge(double edge, double y) : this._(edge, y);

  /// O'ng cheti yer burchagiga tekis
  _Wall.rightEdge(double edge, double y) : this._(edge - wallWidth, y);

  _Wall._(double x, double y)
      : super(
          position: Vector2(x, y - 190), // pastki cheti yerga tekis
          size: Vector2(wallWidth, 190),
          priority: 4,
        );

  @override
  void render(Canvas canvas) {
    if (up) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.x, size.y),
        Paint()..color = const Color(0xFF050505),
      );
    }
  }
}

/// ZONA 11: 3 qavat
class Zone11Controller extends ZoneBase {
  Zone11Controller(super.game);

  static const double _slideTime = 0.9;
  static const double _slideH = 750;
  static const double _black = 700;

  // Devor faqat shu oraliqdan sakralganda chiqadi.
  // Masofa sakrash joyidan devorgacha o'lchanadi (jar kengligi 80).
  static const double _minTakeoff = 65;
  static const double _maxTakeoff = 140;

  int _level = 1;
  double _clock = 0;
  double _edgeTime = 0;
  double? _fallX;
  bool _doorFled = false;

  double _slide = -1;
  double _lastOff = 0;
  final Vector2 _from = Vector2.zero();

  final List<PositionComponent> _parts = [];
  List<PositionComponent> _oldParts = [];
  final List<FloorBlock> _blocks = [];
  final List<_Spikes> _spikes = [];
  final Map<_Ground, double> _stones = {};
  final Map<_Ground, FloorBlock> _stoneBlocks = {};
  final List<List<double>> _segments = [];
  bool _onGround = true;
  bool _swapped = false;
  final List<_Wall> _walls = [];
  _Ground? _collapse;
  FloorBlock? _collapseBlock;
  _Button? _button;
  _Button? _bomb;

  // Sakrash qayerdan boshlanganini eslab qolish
  bool _canTakeoff = false;
  double _floorX = 0;

  static const Color _green = Color(0xFF16A34A);
  static const Color _red = Color(0xFFDC2626);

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
    _spikes.clear();
    _stones.clear();
    _button = null;
    _bomb = null;
    _walls.clear();
    _collapse = null;
    _swapped = false;

    if (level == 1) {
      _segments.addAll([[0, 300], [380, 640], [720, 2000]]);
      _spikes.addAll([
        _Spikes(500, _gy),
        _Spikes(820, _gy, trigger: 700),
        _Spikes(940, _gy, move: 25),
      ]);
      _walls.addAll([
        _Wall.leftEdge(380, _gy),
        _Wall.leftEdge(720, _gy),
      ]);
      _button = _Button(1060, _gy, _green);
    } else if (level == 2) {
      // 2-qavat platformalari
      _segments.addAll([[0, 250], [330, 530], [610, 880], [960, 2000]]);

      // Tikanlar
      _spikes.addAll([
        _Spikes(740, _gy, move: 25),
        _Spikes(400, _gy, trigger: 500),
      ]);

      // Devorlar: o'ng cheti platforma burchagiga aniq tekis
      _walls.addAll([
        _Wall.rightEdge(880, _gy), // 3-blok
        _Wall.rightEdge(530, _gy), // 2-blok
        _Wall.rightEdge(250, _gy), // 1-blok
      ]);

      // Kinobkalar (tegilmadi)
      _button = _Button(20, _gy, _green);
      _bomb = _Button(1080, _gy, _red)..visible = false;
    } else {
      _segments.addAll([[0, 300], [760, 960], [1045, 2000]]);
      _collapse = _Ground(960, _gy, 85, _black, const Color(0xFF050505));
      _spikes.add(_Spikes(830, _gy, trigger: 720));
      for (final x in [370.0, 500.0, 630.0]) {
        _stones[_Ground(x, _gy, 60, 16, const Color(0xFF6B7280))] = -1;
      }
    }

    for (final s in _segments) {
      _add(_Ground(s[0], _gy, s[1] - s[0], _black, const Color(0xFF050505)), off);
    }
    for (final s in _stones.keys) {
      _add(s, off);
    }
    for (final s in _spikes) {
      _add(s, off);
    }
    for (final w in _walls) {
      _add(w, off);
    }
    if (_collapse != null) _add(_collapse!, off);
    if (_button != null) _add(_button!, off);
    if (_bomb != null) _add(_bomb!, off);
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

  void _solidify() {
    for (final s in _segments) {
      _block(s[0], s[1] - s[0], _black);
    }
    _stoneBlocks.clear();
    for (final s in _stones.keys) {
      _stoneBlocks[s] = _block(s.position.x, s.size.x, 16);
    }
    final c = _collapse;
    if (c != null) _collapseBlock = _block(c.position.x, c.size.x, _black);
  }

  void _removeBlock(FloorBlock b) {
    _blocks.remove(b);
    game.blocks.remove(b);
    b.removeFromParent();
  }

  void _clearBlocks() {
    List.of(_blocks).forEach(_removeBlock);
  }

  @override
  void reset() {
    for (final c in [..._parts, ..._oldParts]) {
      c.removeFromParent();
    }
    _parts.clear();
    _oldParts = [];
    _clearBlocks();

    _level = 1;
    _clock = 0;
    _edgeTime = 0;
    _fallX = null;
    _onGround = true;
    _slide = -1;
    _doorFled = false;
    _swapped = false;
    _canTakeoff = false;

    _build(_level, 0);
    _solidify();

    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.finishDoor.position.setValues(_level == 3 ? 1180 : -2000, _gy - 76);
    game.player.position.setValues(_startX(_level), game.startPos.y);
  }

  @override
  bool get canFinish => _level == 3 && _slide < 0 && _doorFled;

  void _die(String message) {
    game.onBanner?.call(message);
    game.respawnPlayer();
  }

  void _goUp() {
    _level++;
    _oldParts = [..._parts];
    _parts.clear();
    _clearBlocks();
    _build(_level, -_slideH);
    if (_level == 3) game.finishDoor.position.setValues(1180, _gy - 76 - _slideH);
    _from.setFrom(game.player.position);
    _slide = 0;
    _lastOff = 0;
    _canTakeoff = false;
    game.onBanner?.call('$_level-qavatga!');
  }

  void _updateSlide(double dt) {
    final p = game.player;
    _slide += dt / _slideTime;
    final t = _slide.clamp(0.0, 1.0).toDouble();
    final off = _slideH * t * t * (3 - 2 * t);
    final step = off - _lastOff;
    _lastOff = off;

    for (final c in [..._parts, ..._oldParts]) {
      c.position.y += step;
    }
    if (_level == 3) game.finishDoor.position.y += step;

    p.position.x = _from.x + (_startX(_level) - _from.x) * t;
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
      p.grounded = true;
      _onGround = true;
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

    // Sakrash boshlangan payt (faqat yerdan ko'tarilgan birinchi kadr)
    final jumped = _canTakeoff && p.vy < 0;
    if (jumped) {
      _canTakeoff = false;
    } else if (_fallX == null &&
        p.vy >= 0 &&
        bottom >= _gy - 4 &&
        bottom <= _gy + 20) {
      _canTakeoff = true;
      _floorX = cx;
    }

    // Tikanlar
    for (final s in _spikes) {
      if (s.move > 0) s.position.x = s.baseX + sin(_clock * 2.2) * s.move;
      final trigger = s.trigger;
      if (trigger != null && (_level == 2 ? cx < trigger : cx > trigger)) {
        s.visible = true;
      }
      if (s.visible && body.overlaps(s.toRect().deflate(4))) {
        _die('Tikanga tushdingiz!');
        return;
      }
    }

    // Devorlar
    final leftward = _level == 2;
    for (final w in _walls) {
      // Sakrash joyidan devorning yaqin tomonigacha masofa
      final distance = leftward
          ? _floorX - (w.position.x + w.size.x)
          : w.position.x - _floorX;
      if (w.timer < 0 &&
          jumped &&
          distance >= _minTakeoff &&
          distance <= _maxTakeoff) {
        w.timer = 1.4;
      }
      if (!w.up) continue;
      w.timer = max(0.0, w.timer - dt);
      if (body.overlaps(w.toRect())) {
        _die('Tayoqqa urildingiz!');
        return;
      }
    }

    // Qulaydigan toshlar
    for (final s in _stones.keys.toList()) {
      var left = _stones[s]!;
      final standing = s.visible &&
          (bottom - _gy).abs() <= 4 &&
          cx >= s.position.x &&
          cx <= s.position.x + s.size.x;
      if (left < 0 && standing) left = 0.45;
      if (left > 0) {
        left -= dt;
        if (left <= 0) {
          left = 0;
          s.visible = false;
          _removeBlock(_stoneBlocks[s]!);
        }
      }
      _stones[s] = left;
    }

    // Chuqur (jar)
    bool ground(double from, double to) => game.blocks.any(
          (b) => to >= b.position.x && from <= b.position.x + b.size.x,
        );
    final atFloor = p.vy >= 0 && bottom >= _gy - 4 && bottom <= _gy + 20;
    final onEdge = ground(cx - 10, cx + 10);
    if (_fallX == null && atFloor && !ground(cx, cx)) {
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

    // 2-qavat mantiqiy qismi
    if (_level == 2) {
      if (cx < 1180 && !_swapped) _bomb?.visible = true;

      if (!_swapped && cx < 130) {
        _swapped = true;
        final green = _button!;
        final red = _bomb!;
        green.color = _red;
        red.color = _green;
        _bomb = green;
        _button = red;
      }
    }

    final bomb = _bomb;
    if (bomb != null && bomb.visible && _fallX == null && body.overlaps(bomb.toRect())) {
      _die('Bomba portladi!');
      return;
    }
    if (_button != null && _button!.visible && body.overlaps(_button!.toRect())) {
      _goUp();
      return;
    }

    if (_level == 3 && !_doorFled) {
      final c = _collapse!;
      if (c.visible && cx > 900) {
        c.visible = false;
        _removeBlock(_collapseBlock!);
      }
      if (p.position.x + p.size.x >= 1172) {
        _doorFled = true;
        game.finishDoor.position.x = 30;
        final bomb = _Button(body.right + 10, _gy, _red);
        _bomb = bomb;
        _add(bomb, 0);
        for (final s in _stones.keys.toList()) {
          if (!s.visible) _stoneBlocks[s] = _block(s.position.x, s.size.x, 16);
          s.visible = true;
          _stones[s] = -1;
        }
        game.onBanner?.call('Eshik qochdi!');
      }
    }
  }
}