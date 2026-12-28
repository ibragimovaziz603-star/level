import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

const Color _black = Color(0xFF050505);
const Color _bg = Color(0xFFF9B707);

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

/// 13-zonadagi piksel tosh. Markazi (r, r), ichidagi nuqtalar aylanadi.
void _drawRock(Canvas canvas, double r, double spin) {
  const n = 19;
  const half = n / 2;
  final size = r * 2 / n;
  final paint = Paint()..isAntiAlias = false;
  void cell(int x, int y, Color color) {
    paint.color = color;
    canvas.drawRect(Rect.fromLTWH(x * size, y * size, size + 0.4, size + 0.4), paint);
  }

  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final dx = x + 0.5 - half, dy = y + 0.5 - half;
      final d = sqrt(dx * dx + dy * dy);
      if (d > half) continue;
      var color = const Color(0xFF26262C);
      if (d > half - 1.4) {
        color = const Color(0xFF000000);
      } else if (dx + dy > 4.5) {
        color = const Color(0xFF17171B);
      } else if (dx + dy < -6 && d > half - 3.4) {
        color = const Color(0xFF6E6E7A);
      }
      cell(x, y, color);
    }
  }
  for (var i = 0; i < 4; i++) {
    final a = spin + i * pi / 2;
    cell((half + cos(a) * 5 - 0.5).round(), (half + sin(a) * 5 - 0.5).round(),
        const Color(0xFF8A8A96));
  }
  for (var y = 8; y <= 10; y++) {
    for (var x = 8; x <= 10; x++) {
      cell(x, y, const Color(0xFFE5E7EB));
    }
  }
}

/// Dumaloq tikan, dumalaydigan tosh, tushuvchi tosh yoki 3 talik tikan
class _Hazard extends PositionComponent {
  final String kind; // 'thorn', 'ball', 'rock', 'spikes'
  final double trigger;
  final double homeX;
  bool active = false;
  bool done = false;
  double angle0 = 0;

  _Hazard(this.kind, double x, double y, double w, double h, {this.trigger = 0})
      : homeX = x,
        super(position: Vector2(x, y), size: Vector2(w, h), priority: 5);

  bool get shown => !done && (active || kind == 'thorn');

  bool hits(Rect body) {
    if (!shown) return false;
    if (kind == 'spikes') return body.overlaps(toRect().deflate(4));
    final r = size.x / 2;
    final cx = position.x + r, cy = position.y + r;
    final dx = cx - cx.clamp(body.left, body.right);
    final dy = cy - cy.clamp(body.top, body.bottom);
    return dx * dx + dy * dy < (r - 4) * (r - 4);
  }

  @override
  void render(Canvas canvas) {
    if (!shown) return;
    if (kind == 'spikes') {
      final one = size.x / 3;
      final path = Path();
      for (var i = 0; i < 3; i++) {
        path
          ..moveTo(i * one, 0)
          ..lineTo((i + 1) * one, 0)
          ..lineTo(i * one + one / 2, size.y)
          ..close();
      }
      canvas.drawPath(path, Paint()..color = _black);
      return;
    }
    final r = size.x / 2;
    if (kind != 'thorn') {
      _drawRock(canvas, r, angle0);
      return;
    }
    // dumaloq tikan
    final c = Offset(r, r);
    Offset at(double a, double d) => c + Offset(cos(a), sin(a)) * d;
    final paint = Paint()..color = _black;
    for (var i = 0; i < 10; i++) {
      final a = angle0 + i * pi / 5;
      final left = at(a - 0.3, r * 0.6), tip = at(a, r), right = at(a + 0.3, r * 0.6);
      canvas.drawPath(
        Path()
          ..moveTo(left.dx, left.dy)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(right.dx, right.dy)
          ..close(),
        paint,
      );
    }
    canvas.drawCircle(c, r * 0.65, paint);
  }
}

/// Chuqurdan sakraganda chetidan chiqadigan qalin devor (tegsa o'ladi)
class _Wall extends PositionComponent {
  static const double wallW = 44;
  static const double wallH = 190;
  static const double upTime = 1.2; // necha soniya turadi
  static const double growTime = 0.1; // chiqish tezligi

  final double edge; // o'yinchi sakraydigan chet
  final bool leftward; // o'yinchi chapga sakraydimi
  final double gy;
  double timer = -1; // -1 = hali chiqmagan

  bool get up => timer > 0;
  double get _h => wallH * ((upTime - timer) / growTime).clamp(0.0, 1.0).toDouble();

  _Wall(double x, this.gy, {required this.edge, this.leftward = false})
      : super(position: Vector2(x, gy - wallH), size: Vector2(wallW, wallH), priority: 4);

  Rect get area => Rect.fromLTWH(position.x, gy - _h, wallW, _h);

  @override
  void render(Canvas canvas) {
    if (up) canvas.drawRect(Rect.fromLTWH(0, wallH - _h, wallW, _h), Paint()..color = _black);
  }
}

class _Button extends PositionComponent {
  bool visible = true;

  _Button(double x, double y)
      : super(position: Vector2(x, y - 12), size: Vector2(40, 12), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    canvas.drawRect(const Rect.fromLTWH(6, 0, 28, 7), Paint()..color = const Color(0xFF16A34A));
    canvas.drawRect(const Rect.fromLTWH(2, 7, 36, 5), Paint()..color = const Color(0xFF2B1208));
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
    final paint = Paint()..color = _black.withValues(alpha: fade);
    canvas.drawRect(Rect.fromLTWH(cx - plateW / 2, top, plateW, plateH), paint);
    final h = foot - top - plateH;
    if (h > 0) {
      canvas.drawRect(Rect.fromLTWH(cx - poleW / 2, top + plateH, poleW, h), paint);
    }
  }
}

/// ZONA 12: 2 qavat
class Zone12Controller extends ZoneBase {
  Zone12Controller(super.game);

  // ===== QORA CHEKKALAR =====
  static const double _sideW = 48;
  late RectangleComponent _topL, _topR, _left, _right;

  // ===== LIFT =====
  static const double _holeW = 104;
  static const double _appearTime = 0.35;
  static const double _riseTime = 1.1;
  static const double _fadeTime = 0.25;
  static const double _arriveTime = 0.9;
  static const double _closeTime = 0.8;
  late _Lift _lift;
  late RectangleComponent _floorHole, _fade;
  int _liftPhase = 0; // 0 = lift ishlamayapti
  double _liftT = 0;
  double _liftX = 0;
  double _ceilHole = 0, _floorGap = 0;
  final Vector2 _from = Vector2.zero();

  // ===== TEZLIK VA DEVOR SOZLAMALARI =====
  static const double _rockSpeed = 800; // oldin 520
  static const double _spikeSpeed = 700;
  static const double _crumbleTime = 0.28; // oldin 0.35
  static const double _wallBefore = 110; // chetdan shuncha oldin sakrasa ham chiqadi
  static const double _wallAfter = 15;

  // ===== 1-QAVATDAGI DUMALAYDIGAN TOSHLAR =====
  static const double _rollR = 18; // radius
  static const double _rollSpeed = 200;
  static const double _rollEvery = 2.0; // necha soniyada bitta
  double _rollT = _rollEvery;
  static const int _rollMax = 4; // jami nechta tosh chiqadi
  int _rollCount = 0;

  int _level = 1;
  double _clock = 0;
  double _edgeTime = 0;
  double? _fallX;
  bool _onGround = true;
  bool _canTakeoff = false;
  double _takeoffX = 0;

  final List<PositionComponent> _parts = [];
  final List<FloorBlock> _blocks = [];
  final List<List<double>> _segments = [];
  final List<_Hazard> _hazards = [];
  final List<_Wall> _walls = [];
  final Map<_Box, double> _crumble = {};
  final Map<_Box, FloorBlock> _crumbleBlocks = {};
  _Button? _button;

  double get _gy => game.groundY;
  double get _ceilY => min(190.0, _gy - 250);
  double get _rightWallX => max(game.size.x - _sideW, 1260.0);
  double _startX(int level) => level == 2
      ? min(1350.0, _rightWallX - 70)
      : max(game.startPos.x, _sideW + 8);

  @override
  void load() {
    game.add(RectangleComponent(
      position: Vector2(-500, -1200),
      size: Vector2(3000, 3000),
      paint: Paint()..color = _bg,
      priority: -1000,
    ));
    game.finishDoor = FinishDoorComponent(
      position: Vector2(-2000, _gy - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);

    RectangleComponent box(Color c, int priority) =>
        RectangleComponent(paint: Paint()..color = c, priority: priority);
    _topL = box(_black, 20);
    _topR = box(_black, 20);
    _left = box(_black, 20);
    _right = box(_black, 20);
    _floorHole = box(_bg, 3);
    _fade = box(const Color(0x00050505), 50);
    _lift = _Lift();
    game.addAll([_floorHole, _lift, _topL, _topR, _left, _right, _fade]);
    reset();
  }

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

  void _setFade(double a) =>
      _fade.paint = Paint()..color = _black.withValues(alpha: a.clamp(0.0, 1.0).toDouble());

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

  void _clearParts() {
    for (final c in _parts) {
      c.removeFromParent();
    }
    _parts.clear();
    List.of(_blocks).forEach(_removeBlock);
  }

  void _build(int level) {
    _segments.clear();
    _hazards.clear();
    _walls.clear();
    _crumble.clear();
    _button = null;
    _rollT = _rollEvery;
    _rollCount = 0;

    if (level == 1) {
      _segments.addAll([[0, 300], [380, 680], [1100, 2000]]);
      for (final x in [720.0, 815.0, 910.0, 1005.0]) {
        _crumble[_Box(x, _gy, 55, 16, _black)] = -1;
      }
      _hazards.add(_Hazard('spikes', 520, _gy - 330, 84, 30, trigger: 440));
      // Devor narigi chetdan chiqadi
      _walls.add(_Wall(380, _gy, edge: 300));
      _button = _Button(1180, _gy);
    } else {
      // o'ngdan chapga
      _segments.addAll([[0, 300], [380, 640], [700, 960], [1040, 2000]]);
      _hazards.addAll([
        _Hazard('thorn', 812, _gy - 36, 36, 36),
        _Hazard('spikes', 440, _gy - 330, 84, 30, trigger: 580),
        _Hazard('rock', 130, _gy - 360, 76, 76, trigger: 260),
      ]);
      _walls.addAll([
        _Wall(960 - _Wall.wallW, _gy, edge: 1040, leftward: true),
        _Wall(640 - _Wall.wallW, _gy, edge: 700, leftward: true),
        _Wall(300 - _Wall.wallW, _gy, edge: 380, leftward: true),
      ]);
    }

    for (final s in _segments) {
      _add(_Box(s[0], _gy, s[1] - s[0], 700, _black));
    }
    for (final c in <PositionComponent>[..._crumble.keys, ..._hazards, ..._walls]) {
      _add(c);
    }
    if (_button != null) _add(_button!);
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
    _clearParts();

    _level = 1;
    _clock = 0;
    _edgeTime = 0;
    _fallX = null;
    _onGround = true;
    _canTakeoff = false;
    _liftPhase = 0;
    _liftT = 0;
    _ceilHole = _floorGap = 0;
    _lift.visible = false;
    _setFade(0);

    _build(1);
    _solidify();
    _layout();

    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.finishDoor.position.setValues(-2000, _gy - 76);
    game.player.position.setValues(_startX(1), game.startPos.y);
  }

  @override
  bool get canFinish => _level == 2 && _liftPhase == 0;

  void _die(String message) {
    game.onBanner?.call(message);
    game.respawnPlayer();
  }

  /// Dumalaydigan toshni o'yindan olib tashlaydi.
  void _removeBall(_Hazard ball) {
    ball.removeFromParent();
    _parts.remove(ball);
    _hazards.remove(ball);
  }

  void _startLift(_Button button) {
    // lift paytida toshlar havoda qotib qolmasin
    _hazards.where((h) => h.kind == 'ball').toList().forEach(_removeBall);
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

  /// 2-qavatni quradi (ekran qora paytida).
  void _nextFloor() {
    _level = 2;
    _clearParts();
    _build(2);
    _clock = 0;
    game.finishDoor.position.setValues(_sideW + 8, _gy - 76);
    _ceilHole = 0;
    _floorGap = _holeW;
    _liftX = _startX(2) + game.player.size.x / 2;
    _lift
      ..cx = _liftX
      ..top = _gy + 260
      ..foot = _gy + 700;
    game.onBanner?.call('2-qavat!');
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
      case 1: // lift chiqadi, tepada yo'l ochiladi
        final t = _ease(k(_appearTime));
        _ceilHole = _holeW * t;
        _ride(_from.x + (centerPos - _from.x) * t, _gy - 30 * t);
        if (_liftT >= _appearTime) next();
      case 2: // tepaga ko'tariladi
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
      case 4: // yangi qavatga pastdan chiqadi
        _setFade(1 - k(_fadeTime));
        final t = _ease(k(_arriveTime));
        _ride(centerPos, _gy + 260 * (1 - t));
        if (_liftT >= _arriveTime) {
          _solidify();
          _onGround = true;
          next();
        }
      case 5: // lift yo'qoladi, yo'l yopiladi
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

    // Sakrash boshlangan payt
    final jumped = _canTakeoff && p.vy < 0;
    if (jumped) {
      _canTakeoff = false;
    } else if (_fallX == null && p.vy >= 0 && bottom >= _gy - 4 && bottom <= _gy + 20) {
      _canTakeoff = true;
      _takeoffX = cx;
    }

    // Devorlar
    for (final w in _walls) {
      // chetgacha masofa: musbat = hali chetga yetmagan
      final d = w.leftward ? _takeoffX - w.edge : w.edge - _takeoffX;
      if (w.timer < 0 && jumped && d >= -_wallAfter && d <= _wallBefore) {
        w.timer = _Wall.upTime;
      }
      if (!w.up) continue;
      w.timer = max(0.0, w.timer - dt);
      if (w.up && body.overlaps(w.area)) {
        _die('Devorga urildingiz!');
        return;
      }
    }

    // 1-qavat: o'ng chekkadan ketma-ket _rollMax ta tosh chiqadi
    if (_level == 1 && _rollCount < _rollMax) {
      _rollT += dt;
      if (_rollT >= _rollEvery) {
        _rollT = 0;
        _rollCount++;
        final ball = _Hazard('ball', _rightWallX, _gy - _rollR * 2, _rollR * 2, _rollR * 2)
          ..active = true;
        _hazards.add(ball);
        _add(ball);
      }
    }

    // Dumaloq tikan, toshlar va 3 talik tikan
    for (final h in _hazards) {
      if (!h.active && !h.done && h.kind != 'thorn' && h.kind != 'ball') {
        h.active = _level == 2 ? cx < h.trigger : cx > h.trigger;
      }
      if (h.kind == 'thorn') {
        h.position.x = h.homeX + sin(_clock * 2) * 30;
        h.angle0 += dt * 6;
      } else if (h.kind == 'ball') {
        h.position.x -= _rollSpeed * dt;
        h.angle0 -= _rollSpeed / _rollR * dt;
        // chap qora devor ortiga o'tib ketganda o'chadi
        if (h.position.x + h.size.x < _sideW) h.done = true;
      } else if (h.active && !h.done) {
        h.position.y += (h.kind == 'rock' ? _rockSpeed : _spikeSpeed) * dt;
        if (h.kind == 'rock') h.angle0 += dt * 14;
        if (h.position.y + h.size.y >= _gy) h.done = true;
      }
      if (h.hits(body)) {
        _die(h.kind == 'spikes' ? 'Tikanga tushdingiz!' : 'Ezildingiz!');
        return;
      }
    }

    _hazards.where((h) => h.kind == 'ball' && h.done).toList().forEach(_removeBall);

    // Qulaydigan qora toshlar
    for (final c in _crumble.keys.toList()) {
      var left = _crumble[c]!;
      final standing = c.visible &&
          (bottom - _gy).abs() <= 4 &&
          body.right >= c.position.x &&
          body.left <= c.position.x + c.size.x;
      if (left < 0 && standing) left = _crumbleTime;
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

    // Chuqur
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

    if (_button != null && _button!.visible && body.overlaps(_button!.toRect())) {
      _startLift(_button!);
    }
  }
}