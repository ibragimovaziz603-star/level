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

/// Lift: ustki supacha va uning ostidagi ustun
class _Lift extends PositionComponent {
  static const double plateW = 90, plateH = 12, poleW = 18;
  bool visible = false;
  double cx = 0, top = 0, foot = 0, fade = 1;

  _Lift() : super(priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final paint = Paint()..color = const Color(0xFF050505).withValues(alpha: fade);
    canvas.drawRect(Rect.fromLTWH(cx - plateW / 2, top, plateW, plateH), paint);
    final h = foot - top - plateH;
    if (h > 0) {
      canvas.drawRect(Rect.fromLTWH(cx - poleW / 2, top + plateH, poleW, h), paint);
    }
  }
}

/// ZONA 11: 3 qavat
class Zone11Controller extends ZoneBase {
  Zone11Controller(super.game);

  // ===== QORA DEVORLAR =====
  static const double _sideW = 48;
  late RectangleComponent _topL, _topR, _left, _right;

  // ===== LIFT =====
  static const double _holeW = 104; // tepada / polda ochiladigan yo'l
  static const double _appearTime = 0.35; // lift chiqishi
  static const double _riseTime = 1.1; // tepaga ko'tarilish
  static const double _fadeTime = 0.25; // qavat almashishi
  static const double _arriveTime = 0.9; // yangi qavatga chiqib kelish
  static const double _closeTime = 0.8; // lift yo'qolib, yo'l yopilishi
  late _Lift _lift;
  late RectangleComponent _floorHole, _fade;
  int _liftPhase = 0; // 0 = lift ishlamayapti
  double _liftT = 0;
  double _liftX = 0; // lift markazi
  double _ceilHole = 0, _floorGap = 0; // ochilgan yo'l kengligi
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

  final Vector2 _from = Vector2.zero();

  final List<PositionComponent> _parts = [];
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
  double _prevCx = 0; // devorga qaysi tomondan kelganini bilish uchun

  static const Color _green = Color(0xFF16A34A);
  static const Color _red = Color(0xFFDC2626);

  double get _gy => game.groundY;
  double get _ceilY => min(190.0, _gy - 250);
  double get _rightWallX => max(game.size.x - _sideW, 1260.0);
  double get _doorX3 => min(1180.0, _rightWallX - 68);
  double _startX(int level) => level == 2
      ? min(1350.0, _rightWallX - 70)
      : max(game.startPos.x, _sideW + 8);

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

    RectangleComponent box(Color c, int priority) =>
        RectangleComponent(paint: Paint()..color = c, priority: priority);
    const black = Color(0xFF050505);
    _topL = box(black, 20);
    _topR = box(black, 20);
    _left = box(black, 20);
    _right = box(black, 20);
    _floorHole = box(const Color(0xFFF9B707), 3);
    _fade = box(const Color(0x00050505), 50);
    _lift = _Lift();
    game.addAll([_floorHole, _lift, _topL, _topR, _left, _right, _fade]);
    reset();
  }

  /// Devorlar, ochilgan yo'llar va qorayishni joylashtiradi.
  void _layout() {
    final w = max(game.size.x, _rightWallX + _sideW);
    final h = _gy - _ceilY + 1500;
    final gapL = _ceilHole > 0.5 ? _liftX - _ceilHole / 2 : w;
    final gapR = _ceilHole > 0.5 ? _liftX + _ceilHole / 2 : w;
    _topL.position.setValues(0, -500);
    _topL.size.setValues(gapL, _ceilY + 500);
    _topR.position.setValues(gapR, -500);
    _topR.size.setValues(max(0.0, w - gapR), _ceilY + 500);
    _left.position.setValues(0, _ceilY - 1);
    _left.size.setValues(_sideW, h);
    _right.position.setValues(_rightWallX, _ceilY - 1);
    _right.size.setValues(w - _rightWallX, h);
    _floorHole.position.setValues(_liftX - _floorGap / 2, _gy - 1);
    _floorHole.size.setValues(_floorGap, _floorGap > 0.5 ? 700 : 0);
    _fade.position.setValues(0, -500);
    _fade.size.setValues(w, 2000);
  }

  void _setFade(double a) => _fade.paint = Paint()
    ..color = const Color(0xFF050505).withValues(alpha: a.clamp(0.0, 1.0).toDouble());

  /// O'yinchi yon devorlar orasida qoladi.
  void _keepInside() {
    final p = game.player;
    final maxX = _rightWallX - p.size.x;
    game.maxPlayerX = maxX;
    p.position.x = p.position.x.clamp(_sideW, maxX);
  }

  void _add(PositionComponent c) {
    _parts.add(c);
    game.add(c);
  }

  void _build(int level) {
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
      _button = _Button(56, _gy, _green); // chap devor ostida qolmasin
      _bomb = _Button(1080, _gy, _red)..visible = false;
    } else {
      _segments.addAll([[0, 300], [760, 960], [1045, 2000]]);
      _collapse = _Ground(960, _gy, 85, _black, const Color(0xFF050505));
      _spikes.add(_Spikes(830, _gy, trigger: 720));
      for (final x in [370.0, 500.0, 630.0]) {
        _stones[_Ground(x, _gy, 60, 16, const Color(0xFF050505))] = -1;
      }
    }

    for (final s in _segments) {
      _add(_Ground(s[0], _gy, s[1] - s[0], _black, const Color(0xFF050505)));
    }
    for (final s in _stones.keys) {
      _add(s);
    }
    for (final s in _spikes) {
      _add(s);
    }
    for (final w in _walls) {
      _add(w);
    }
    if (_collapse != null) _add(_collapse!);
    if (_button != null) _add(_button!);
    if (_bomb != null) _add(_bomb!);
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
    for (final c in _parts) {
      c.removeFromParent();
    }
    _parts.clear();
    _clearBlocks();

    _level = 1;
    _clock = 0;
    _edgeTime = 0;
    _fallX = null;
    _onGround = true;
    _liftPhase = 0;
    _liftT = 0;
    _ceilHole = _floorGap = 0;
    _lift.visible = false;
    _setFade(0);
    _doorFled = false;
    _swapped = false;
    _canTakeoff = false;

    _build(_level);
    _solidify();
    _layout();

    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.finishDoor.position.setValues(_level == 3 ? _doorX3 : -2000, _gy - 76);
    game.player.position.setValues(_startX(_level), game.startPos.y);
  }

  @override
  bool get canFinish => _level == 3 && _liftPhase == 0 && _doorFled;

  void _die(String message) {
    game.onBanner?.call(message);
    game.respawnPlayer();
  }

  void _startLift(_Button button) {
    button.visible = false;
    _liftX = button.position.x + button.size.x / 2;
    _from.setFrom(game.player.position);
    _liftPhase = 1;
    _liftT = 0;
    _canTakeoff = false;
    _fallX = null;
    _lift
      ..visible = true
      ..fade = 1
      ..cx = _liftX
      ..top = _gy
      ..foot = _gy;
    game.onBanner?.call('Lift!');
  }

  /// Keyingi qavatni quradi (ekran qora paytida).
  void _nextFloor() {
    _level++;
    for (final c in _parts) {
      c.removeFromParent();
    }
    _parts.clear();
    _clearBlocks();
    _build(_level);
    if (_level == 3) game.finishDoor.position.setValues(_doorX3, _gy - 76);
    _ceilHole = 0;
    _floorGap = _holeW;
    _liftX = _startX(_level) + game.player.size.x / 2;
    _lift
      ..cx = _liftX
      ..top = _gy + 260
      ..foot = _gy + 700;
    game.onBanner?.call('$_level-qavat!');
  }

  void _ride(double x, double top) {
    final p = game.player;
    _lift.top = top;
    p.position.x = x;
    p.position.y = top - p.size.y;
    p.vy = 0;
    p.grounded = true;
  }

  double _ease(double t) => t * t * (3 - 2 * t);

  void _updateLift(double dt) {
    final p = game.player;
    _liftT += dt;
    double k(double time) => (_liftT / time).clamp(0.0, 1.0).toDouble();
    void next() {
      _liftPhase++;
      _liftT = 0;
    }

    final centerPos = _liftX - p.size.x / 2;
    switch (_liftPhase) {
      case 1: // lift yerdan chiqadi, tepada yo'l ochiladi
        final t = _ease(k(_appearTime));
        _ceilHole = _holeW * t;
        _ride(_from.x + (centerPos - _from.x) * t, _gy - 30 * t);
        if (_liftT >= _appearTime) next();
      case 2: // tepaga ko'tarilib, ko'rinmay ketadi
        final t = _ease(k(_riseTime));
        final end = -40.0;
        _ride(centerPos, _gy - 30 + (end - (_gy - 30)) * t);
        if (_liftT >= _riseTime) next();
      case 3: // ekran qorayadi
        _ride(centerPos, _lift.top);
        _setFade(k(_fadeTime));
        if (_liftT >= _fadeTime) {
          _nextFloor();
          _ride(_liftX - p.size.x / 2, _lift.top);
          next();
        }
      case 4: // yangi qavatga pastdan chiqib keladi
        _setFade(1 - k(_fadeTime));
        final t = _ease(k(_arriveTime));
        _ride(centerPos, _gy + 260 * (1 - t));
        if (_liftT >= _arriveTime) {
          _solidify();
          _onGround = true;
          next();
        }
      case 5: // lift sekin yo'qoladi, yo'l yopiladi
        final t = _ease(k(_closeTime));
        _lift
          ..top = _gy + 30 * t
          ..fade = 1 - t;
        _floorGap = _holeW * (1 - t);
        if (_liftT >= _closeTime) {
          _liftPhase = 0;
          _floorGap = 0;
          _lift.visible = false;
        }
    }
  }

  /// Tayoq (devor) qattiq: o'ldirmaydi, faqat to'sib turadi.
  void _collide(_Wall w) {
    final p = game.player;
    final r = w.toRect();
    final left = p.position.x + p.size.x * 0.3;
    final right = p.position.x + p.size.x * 0.7;
    final bottom = p.position.y + p.size.y;
    if (right <= r.left || left >= r.right || bottom <= r.top) return;

    if (p.vy >= 0 && bottom <= r.top + 14) {
      // tepasida turadi
      p.position.y = r.top - p.size.y;
      p.vy = 0;
      p.grounded = true;
    } else if (_prevCx < r.center.dx) {
      p.position.x = r.left - p.size.x * 0.7;
    } else {
      p.position.x = r.right - p.size.x * 0.3;
    }
  }

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;
    if (_liftPhase > 0) {
      _updateLift(dt);
      _layout();
      if (_liftPhase > 0 && _liftPhase < 5) return;
    }
    _layout();
    _keepInside();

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
      _collide(w);
    }
    _prevCx = p.position.x + p.size.x * 0.5;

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
      _startLift(_button!);
      return;
    }

    if (_level == 3 && !_doorFled) {
      final c = _collapse!;
      if (c.visible && cx > 900) {
        c.visible = false;
        _removeBlock(_collapseBlock!);
      }
      if (p.position.x + p.size.x >= _doorX3 - 8) {
        _doorFled = true;
        game.finishDoor.position.x = _sideW + 8;
        final bomb = _Button(body.right + 10, _gy, _red);
        _bomb = bomb;
        _add(bomb);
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