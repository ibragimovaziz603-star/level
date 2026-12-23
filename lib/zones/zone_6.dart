import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

/// Tikan — boshida ko'rinmaydi
class PixelSpike extends PositionComponent {
  bool visible = false;
  PixelSpike({required super.position, required super.size});

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final w = size.x, h = size.y;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(w / 2, 0)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }
}

/// Tushadigan tosh — boshida ko'rinmaydi
class FallingRock extends PositionComponent {
  final double startY;
  bool falling = false, landed = false, visible = false;
  double speed = 0;

  FallingRock({required double x, required this.startY})
    : super(position: Vector2(x - 18, startY), size: Vector2(36, 36), priority: 5);

  void restore() {
    position.y = startY;
    falling = landed = visible = false;
    speed = 0;
  }

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final path = Path()
      ..moveTo(6, 0)
      ..lineTo(28, 0)
      ..lineTo(36, 12)
      ..lineTo(32, 30)
      ..lineTo(18, 36)
      ..lineTo(4, 30)
      ..lineTo(0, 12)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF64748B));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF18181B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }
}

/// Mayatnik — uzun, chapga-o'ngga aylanadi
class SpikeBall extends Component {
  final Vector2 pivot;
  final double length;
  final double radius = 20;
  double angle = 0;
  bool visible = false;

  SpikeBall({required this.pivot, required this.length}) : super(priority: 8);

  Offset get center => Offset(
    pivot.x + math.sin(angle) * length,
    pivot.y + math.cos(angle) * length,
  );

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final c = center, p = Offset(pivot.x, pivot.y);
    const outline = Color(0xFF18181B);

    for (var d = 8.0; d < length - radius; d += 12) {
      final at = Offset.lerp(p, c, d / length)!;
      canvas.drawCircle(
        at,
        5,
        Paint()
          ..color = const Color(0xFF3F4466)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    canvas.drawCircle(p, 8, Paint()..color = outline);

    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - angle;
      Offset at(double r, double off) =>
          c + Offset(math.cos(a + off), math.sin(a + off)) * r;
      final tip = at(radius + 10, 0);
      final l = at(radius - 2, 0.28);
      final r = at(radius - 2, -0.28);
      final path = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(l.dx, l.dy)
        ..lineTo(r.dx, r.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFF1F5F9));
    }
    canvas.drawCircle(c, radius, Paint()..color = outline);
    canvas.drawCircle(c, radius - 3, Paint()..color = const Color(0xFF454A6E));
    canvas.drawCircle(
      c + const Offset(-6, -6),
      5,
      Paint()..color = const Color(0xFF6D739C),
    );
  }
}

/// Plita — ustiga chiqib tursa bo'ladi, keyin yo'qoladi
class CollapsingPlatform extends PositionComponent {
  bool visible = false, gone = false;

  CollapsingPlatform({required Vector2 position, required Vector2 size})
    : super(position: position, size: size, priority: 4);

  void restore(Vector2 startPos) {
    position = startPos.clone();
    visible = false;
    gone = false;
  }

  @override
  void render(Canvas canvas) {
    if (!visible || gone) return;
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(rect, Paint()..color = const Color(0xFF050505));
    canvas.drawRect(
      rect,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }
}

/// ZONA 6
class Zone6Controller extends ZoneBase {
  Zone6Controller(super.game);

  static const double _spikeX = 320;
  static const double _spikeZone = 64;
  static const List<double> _rockXs = [560, 700];
  static const double _rockTrigger = 105;
  static const double _rockGravity = 900;
  static const double _pit2X = 900;
  static const double _pit2Width = 110;
  static const double _platX = 917;
  static const double _platWidth = 76;
  static const double _platUp = 44;
  static const double _platHeight = 18;
  static const double _swing = 1.45;
  static const double _swingSpeed = 2.0;
  static const double _spikeW = 12;
  static const double _spikeH = 20;

  // Ranglar
  static const Color _skyColor = Color(0xFFF9B707); // fon / ochiq chuqur
  static const Color _groundColor = Color(0xFF050505); // yopiq chuqur

  final List<FallingRock> _rocks = [];
  final List<PixelSpike> _spikes = [];
  late SpikeBall _ball;
  late CollapsingPlatform _platform;

  late RectangleComponent _pit2Cover;

  double _time = 0;
  double? _prevBottom;
  double _prevCenterX = 0;
  final List<FloorBlock> _rockBlocks = [];
  bool _platGone = false;
  bool _playerOnPlat = false;
  bool _platTouched = false;

  Vector2 get _platStartPos => Vector2(_platX, game.groundY - _platUp);

  @override
  void load() {
    final gy = game.groundY;

    // Sariq fon
    game.add(RectangleComponent(
      position: Vector2(0, -500),
      size: Vector2(2400, 2000),
      paint: Paint()..color = _skyColor,
      priority: -1000,
    ));

    // Yer bloklari (chuqur o'rnida bo'shliq bor)
    _addBlock(0, gy, _pit2X, 700);
    _addBlock(_pit2X + _pit2Width, gy, 2400 - _pit2X - _pit2Width, 700);

    // Chuqur qopqog'i — boshida qora
    _pit2Cover = RectangleComponent(
      position: Vector2(_pit2X, gy),
      size: Vector2(_pit2Width, 700),
      paint: Paint()..color = _groundColor,
      priority: -1,
    );
    game.add(_pit2Cover);

    // Tikanlar — yer ustida, boshida ko'rinmaydi
    for (var x = _spikeX + 2; x + _spikeW <= _spikeX + _spikeZone; x += _spikeW) {
      final spike = PixelSpike(
        position: Vector2(x, gy - _spikeH),
        size: Vector2(_spikeW, _spikeH),
      );
      _spikes.add(spike);
      game.add(spike);
    }

    // Toshlar
    for (final x in _rockXs) {
      final rock = FallingRock(x: x, startY: gy - 260);
      _rocks.add(rock);
      game.add(rock);
    }

    // Mayatnik
    _ball = SpikeBall(
      pivot: Vector2(_pit2X + _pit2Width / 2, gy - 230),
      length: 160,
    );
    game.add(_ball);

    // Plita
    _platform = CollapsingPlatform(
      position: _platStartPos,
      size: Vector2(_platWidth, _platHeight),
    );
    game.add(_platform);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(1220, gy - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
    game.maxPlayerX = 1270;

    reset();
  }

  @override
  void reset() {
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.reversed = false;

    for (final r in _rocks) {
      r.restore();
    }
    for (final s in _spikes) {
      s.visible = false;
    }

    for (final b in _rockBlocks) {
      game.blocks.remove(b);
      b.removeFromParent();
    }
    _rockBlocks.clear();

    _platform.restore(_platStartPos);
    _platGone = false;
    _playerOnPlat = false;
    _platTouched = false;

    // Chuqurni qayta yopish
    _pit2Cover.paint = Paint()..color = _groundColor;

    _time = 0;
    _ball.angle = 0;
    _ball.visible = false;
    _prevBottom = null;
    _prevCenterX = 0;
  }

  void _addBlock(double x, double y, double width, double height) {
    final block = FloorBlock(
      baseX: x,
      baseY: y,
      baseWidth: width,
      height: height,
      showSteps: false,
    );
    game.blocks.add(block);
    game.add(block);
  }

  void _collidePlatform() {
    if (!_platform.visible || _platGone || _platform.gone) {
      _playerOnPlat = false;
      return;
    }
    final p = game.player;
    final platTop = _platform.position.y;
    final platLeft = _platform.position.x;
    final platRight = platLeft + _platform.size.x;
    final bottom = p.position.y + p.size.y;
    final overlaps =
        p.position.x + p.size.x * 0.75 > platLeft &&
        p.position.x + p.size.x * 0.25 < platRight;

    if (overlaps) {
      final wasAbove = (_prevBottom ?? bottom) <= platTop + 4;
      if (wasAbove && bottom >= platTop) {
        p.position.y = platTop - p.size.y;
        p.grounded = true;
        _playerOnPlat = true;
      } else if (!wasAbove &&
          bottom > platTop + 4 &&
          p.position.y < platTop + _platHeight) {
        final fromLeft = _prevCenterX < platLeft + _platWidth / 2;
        p.position.x = fromLeft
            ? platLeft - p.size.x * 0.75
            : platRight - p.size.x * 0.25;
        _playerOnPlat = false;
      } else {
        _playerOnPlat = false;
      }
    } else {
      _playerOnPlat = false;
    }
    _prevBottom = p.position.y + p.size.y;
    _prevCenterX = p.position.x + p.size.x * 0.5;
  }

  void _die(String message) {
    game.onBanner?.call(message);
    game.respawnPlayer();
  }

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;

    _collidePlatform();

    final p = game.player;
    final gy = game.groundY;
    final centerX = p.position.x + p.size.x * 0.5;
    final body = Rect.fromLTWH(
      p.position.x + p.size.x * 0.25,
      p.position.y,
      p.size.x * 0.5,
      p.size.y,
    );

    // 1. Tikanlar — yaqinlashganda chiqadi
    if (centerX >= _spikeX - 120) {
      for (final s in _spikes) {
        s.visible = true;
      }
    }
    for (final s in _spikes) {
      if (s.visible) {
        final sr = Rect.fromLTWH(s.position.x, s.position.y, s.size.x, s.size.y);
        if (body.overlaps(sr)) {
          _die('Tikanga tushdingiz!');
          return;
        }
      }
    }

    // 2. Toshlar
    for (var i = 0; i < _rocks.length; i++) {
      final r = _rocks[i];
      final rockX = r.position.x + r.size.x / 2;
      final prevLanded = i == 0 || _rocks[i - 1].landed;
      if (!r.visible && prevLanded && centerX >= rockX - _rockTrigger) {
        r.visible = true;
        r.falling = true;
      }
      if (r.falling) {
        r.speed += _rockGravity * dt;
        r.position.y += r.speed * dt;
        final hitBox = Rect.fromLTWH(r.position.x + 6, r.position.y, 24, 34);
        if (hitBox.overlaps(body)) {
          _die('Tosh tushdi!');
          return;
        }
        if (r.position.y >= gy - r.size.y) {
          r.position.y = gy - r.size.y;
          r.falling = false;
          r.landed = true;
          final block = FloorBlock(
            baseX: r.position.x + 6,
            baseY: r.position.y + 12,
            baseWidth: r.size.x - 12,
            height: r.size.y - 12,
            showSteps: false,
          );
          _rockBlocks.add(block);
          game.blocks.add(block);
          game.add(block);
        }
      }
      if (r.landed && r.visible) {
        final lh = Rect.fromLTWH(
          r.position.x + 4,
          r.position.y + 8,
          r.size.x - 8,
          r.size.y - 8,
        );
        if (body.overlaps(lh)) {
          _die('Toshga tegdingiz!');
          return;
        }
      }
    }

    // 3. Chuqur va plita — yaqinlashganda ochiladi
    if (centerX >= _platX - 180) {
      _pit2Cover.paint = Paint()..color = _skyColor;
      if (!_platGone) _platform.visible = true;
    }

    // Plita faqat o'yinchi ustiga chiqib, undan o'tib ketgach yo'qoladi
    if (_playerOnPlat) _platTouched = true;
    final leftPlat = centerX < _platX || centerX > _platX + _platWidth;
    if (_platTouched && !_playerOnPlat && leftPlat) {
      _platform.gone = true;
      _platGone = true;
    }

    if (body.bottom > gy + 120) {
      _die('Chuqurga tushdingiz!');
      return;
    }

    // 4. Mayatnik
    final ballPivotX = _pit2X + _pit2Width / 2;
    if (!_ball.visible && centerX >= ballPivotX - 220) {
      _ball.visible = true;
    }
    if (_ball.visible) {
      _time += dt;
      _ball.angle = _swing * math.sin(_time * _swingSpeed);
      final c = _ball.center;
      final dx = c.dx - c.dx.clamp(body.left, body.right);
      final dy = c.dy - c.dy.clamp(body.top, body.bottom);
      final hit = _ball.radius + 4;
      if (dx * dx + dy * dy < hit * hit) {
        _die('Shar urdi!');
      }
    }
  }
}