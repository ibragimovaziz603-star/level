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

  static final Paint _paint = Paint()..color = const Color(0xFF050505);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final w = size.x, h = size.y;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(w / 2, 0)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, _paint);
  }
}

/// Tushadigan tosh — boshida ko'rinmaydi
class FallingRock extends PositionComponent {
  final double startY;
  bool falling = false, landed = false, visible = false;
  double speed = 0;

  FallingRock({required double x, required this.startY})
    : super(
        position: Vector2(x - 18, startY),
        size: Vector2(36, 36),
        priority: 5,
      );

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

  // ===== Qora devorlar (5-zonadagidek) =====
  static const double _sideW = 48; // yon devorlar kengligi
  static const double _ceilY = 190; // tepa devorning pastki cheti
  late RectangleComponent _top, _left, _right;

  static const double _spikeX = 320;
  static const double _spikeZone = 64;
  static const List<double> _rockXs = [];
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

  // ===== Yashik tuzog'i =====
  static const double _newBoxW = 90.0;
  static const double _newBoxH = 50.0;
  static const double _newBoxStartX = 520.0;
  static const double _newBoxTargetX = 376.0; // 144 piksel suriladi (eski 120 dan 1.2 baravar ko'p)
  static const double _newBoxSlideSpeed = 600.0;
  static const double _newBoxRise = 60.0;
  static const double _newBoxRiseTime = 0.15;
  static const double _newBoxSinkTime = 0.8;
  static const double _newBoxSinkDepth = 80.0;

  // ===== Jarlik — yashik QAYERDAN CHIQQAN bo'lsa, o'sha joyda =====
  static const double _pitX = _newBoxStartX; // yashik chiqqan joy
  static const double _pitW = 100.0; // jarlik kengligi
  // Tikanlardan o'tgach o'yinchi SHUNCHA piksel yurganda jarlik ochiladi
  // va 2-yashik ishga tushadi. Kichik son = tezroq, katta son = kechroq.
  // 90 ≈ 2 metr. Eng ko'pi bilan ~120 qo'ying (jarlik 520 da boshlanadi).
  static const double _pitTriggerWalk = 90.0;
  static const double _pitTriggerX = _spikeX + _spikeZone + _pitTriggerWalk;
  bool _pitOpened = false;
  late FloorBlock _pitBlock;

  // ===== 2-yashik: tikanning o'ng burchagidan chiqadi, jarlik tomon suriladi =====
  // Yashikning o'ng qirrasi tikanlar zonasining o'ng burchagiga to'g'ri keladi.
  static const double _box2StartX = _spikeX + _spikeZone - _newBoxW;
  // Yashikning o'ng qirrasi jarlikning chap qirrasiga yetganda to'xtaydi.
  static const double _box2TargetX = _pitX - _newBoxW;
  static const double _box2SlideSpeed = 420.0; // surilish tezligi
  static const double _box2SinkTime = 1.6; // yerga kirish vaqti (sekin)

  late FloorBlock _box2;
  bool _box2Spawned = false;
  bool _box2Rising = false;
  double _box2RiseTimer = 0.0;
  bool _box2Sliding = false;
  bool _box2Sinking = false;
  double _box2SinkTimer = 0.0;

  // Jarlikdan o'tgach boshqaruv teskari bo'ladi
  bool _afterPitReversed = false;

  // Ranglar
  static const Color _skyColor = Color(0xFFF9B707);
  static const Color _groundColor = Color(0xFF050505);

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

  // ===== Yashik =====
  late FloorBlock _newBox;
  bool _newBoxSpawned = false;
  bool _newBoxRising = false;
  double _newBoxRiseTimer = 0;
  double _newBoxBaseY = 0;
  bool _newBoxSliding = false;
  bool _newBoxSinking = false;
  double _newBoxSinkTimer = 0.0;

  Vector2 get _platStartPos => Vector2(_platX, game.groundY - _platUp);

  @override
  void load() {
    final gy = game.groundY;

    game.add(
      RectangleComponent(
        position: Vector2(0, -500),
        size: Vector2(2400, 2000),
        paint: Paint()..color = _skyColor,
        priority: -1000,
      ),
    );

    // Yer: [0.._pitX] + [jarlik bloki] + [_pitX+_pitW.._pit2X] + [pit2dan keyin]
    // Jarlik bloki boshida oddiy yer bo'lib ko'rinadi (qora), vaqti kelganda yo'qoladi.
    _addBlock(0, gy, _pitX, 700);
    _pitBlock = _addBlock(_pitX, gy, _pitW, 700);
    _addBlock(_pitX + _pitW, gy, _pit2X - (_pitX + _pitW), 700);
    _addBlock(_pit2X + _pit2Width, gy, 2400 - _pit2X - _pit2Width, 700);

    _pit2Cover = RectangleComponent(
      position: Vector2(_pit2X, gy),
      size: Vector2(_pit2Width, 700),
      paint: Paint()..color = _groundColor,
      priority: -1,
    );
    game.add(_pit2Cover);

    // 3 ta qora tikan, yonma-yon
    for (var i = 0; i < 3; i++) {
      final spike = PixelSpike(
        position: Vector2(
          _spikeX + _spikeZone / 2 - _spikeW * 1.5 + i * _spikeW,
          gy - _spikeH,
        ),
        size: Vector2(_spikeW, _spikeH),
      );
      _spikes.add(spike);
      game.add(spike);
    }

    _ball = SpikeBall(
      pivot: Vector2(_pit2X + _pit2Width / 2, gy - 230),
      length: 160,
    );
    game.add(_ball);

    _platform = CollapsingPlatform(
      position: _platStartPos,
      size: Vector2(_platWidth, _platHeight),
    );
    game.add(_platform);

    // ===== Yashik =====
    _newBoxBaseY = gy - _newBoxH;
    _newBox = FloorBlock(
      baseX: _newBoxStartX,
      baseY: _newBoxBaseY + _newBoxRise,
      baseWidth: _newBoxW,
      height: _newBoxH,
      showSteps: false,
    );
    _newBox.visible = false;
    game.blocks.add(_newBox);
    game.add(_newBox);

    // ===== 2-yashik (boshida ko'rinmaydi) =====
    _box2 = FloorBlock(
      baseX: _box2StartX,
      baseY: _newBoxBaseY + _newBoxRise,
      baseWidth: _newBoxW,
      height: _newBoxH,
      showSteps: false,
    );
    _box2.visible = false;
    game.blocks.add(_box2);
    game.add(_box2);

    // tor ekranda eshik o'ng devor ostida qolmasligi uchun chapga suriladi
    final doorX = (game.size.x - _sideW - 30 - 56).clamp(1150.0, 1220.0);
    game.finishDoor = FinishDoorComponent(
      position: Vector2(doorX, gy - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);

    RectangleComponent black() => RectangleComponent(
      paint: Paint()..color = _groundColor,
      priority: 20,
    );
    _top = black();
    _left = black();
    _right = black();
    game.add(_top);
    game.add(_left);
    game.add(_right);
    _layoutWalls();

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

    _pit2Cover.paint = Paint()..color = _groundColor;

    _time = 0;
    _ball.angle = 0;
    _ball.visible = false;
    _prevBottom = null;
    _prevCenterX = 0;

    // ===== Yashik reset =====
    _newBox.visible = false;
    _newBox.position.x = _newBoxStartX;
    _newBox.position.y = _newBoxBaseY + _newBoxRise;
    _newBoxSpawned = false;
    _newBoxRising = false;
    _newBoxRiseTimer = 0;
    _newBoxSliding = false;
    _newBoxSinking = false;
    _newBoxSinkTimer = 0.0;

    // ===== Jarlik reset: yer yana oddiy bo'lib qaytadi =====
    _pitOpened = false;
    _pitBlock.restoreGeometry();

    // ===== 2-yashik reset =====
    _box2.visible = false;
    _box2.position.x = _box2StartX;
    _box2.position.y = _newBoxBaseY + _newBoxRise;
    _box2Spawned = false;
    _box2Rising = false;
    _box2RiseTimer = 0.0;
    _box2Sliding = false;
    _box2Sinking = false;
    _box2SinkTimer = 0.0;

    // ===== Teskari boshqaruv reset =====
    _afterPitReversed = false;
    game.reversed = false;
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

  /// O'ng devorning chap cheti (eshikni yopib qo'ymaydi).
  double get _rightWallX => math.max(
    game.size.x - _sideW,
    game.finishDoor.position.x + game.finishDoor.size.x + 12,
  );

  /// Devorlar ekran o'lchamiga moslashadi.
  void _layoutWalls() {
    final w = math.max(game.size.x, _rightWallX + _sideW);
    final h = game.groundY - _ceilY + 1;
    _top.position.setValues(0, -500);
    _top.size.setValues(w, _ceilY + 500);
    _left.position.setValues(0, _ceilY - 1);
    _left.size.setValues(_sideW, h);
    _right.position.setValues(_rightWallX, _ceilY - 1);
    _right.size.setValues(w - _rightWallX, h);
  }

  /// O'yinchi devorlar orasida qoladi.
  void _keepInside() {
    final p = game.player;
    final maxX = _rightWallX - p.size.x;
    game.maxPlayerX = maxX;
    p.position.x = p.position.x.clamp(_sideW, maxX);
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
    _layoutWalls();
    if (game.finished || game.enteringDoor) return;
    _keepInside();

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
        final sr = Rect.fromLTWH(
          s.position.x,
          s.position.y,
          s.size.x,
          s.size.y,
        );
        if (body.overlaps(sr)) {
          _die('Tikanga tushdingiz!');
          return;
        }
      }
    }

    // 3. Chuqur va plita
    if (centerX >= _platX - 180) {
      _pit2Cover.paint = Paint()..color = _skyColor;
      if (!_platGone) _platform.visible = true;
    }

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

    // ===== Yashik tuzog'i =====
    // Yashik faqat tikanlar ko'ringandan keyin va user tikanlardan o'tgach chiqadi
    final spikesVisible = _spikes.any((s) => s.visible);
    if (!_newBoxSpawned && spikesVisible && centerX > _spikeX + _spikeZone) {
      _newBoxSpawned = true;
      _newBoxRising = true;
      _newBoxRiseTimer = 0;
      _newBox.visible = true;
      _newBox.position.y = _newBoxBaseY + _newBoxRise;
      _newBox.position.x = _newBoxStartX;
      game.onBanner?.call('Yashik chiqdi! Ustiga sakrang!');
    }

    if (_newBoxSpawned && _newBoxRising) {
      _newBoxRiseTimer += dt;
      final progress = (_newBoxRiseTimer / _newBoxRiseTime).clamp(0.0, 1.0);
      _newBox.position.y = _newBoxBaseY + _newBoxRise * (1 - progress);

      if (progress >= 1.0) {
        _newBoxRising = false;
        _newBoxSliding = true;
      }
    }

    if (_newBoxSpawned && _newBoxSliding) {
      final dx = -_newBoxSlideSpeed * dt;
      _newBox.position.x += dx;

      if (_newBox.position.x <= _newBoxTargetX) {
        _newBox.position.x = _newBoxTargetX;
        _newBoxSliding = false;
        _newBoxSinking = true;
        _newBoxSinkTimer = 0.0;
        game.onBanner?.call('Yashik yerga kiryapti!');
      }

      final boxTop = _newBox.position.y;
      final boxLeft = _newBox.position.x;
      final boxRight = boxLeft + _newBox.size.x;
      final pLeft = p.position.x;
      final pRight = pLeft + p.size.x;
      final pBottom = p.position.y + p.size.y;

      final onTop =
          (pBottom - boxTop).abs() < 6 && pRight > boxLeft && pLeft < boxRight;

      if (onTop && p.grounded) {
        p.position.x += dx;
      } else {
        final overlapsY =
            pBottom > boxTop && p.position.y < boxTop + _newBox.size.y;
        final overlapX = pRight > boxLeft && pLeft < boxRight;

        if (overlapsY && overlapX) {
          if (pLeft >= boxLeft) {
            p.position.x = boxRight;
          } else {
            p.position.x = boxLeft - p.size.x;
          }
        }
      }
    }

    // ===== Yashik yerga kirishi =====
    if (_newBoxSpawned && _newBoxSinking) {
      _newBoxSinkTimer += dt;
      final progress = (_newBoxSinkTimer / _newBoxSinkTime).clamp(0.0, 1.0);
      _newBox.position.y = _newBoxBaseY + _newBoxSinkDepth * progress;

      if (progress >= 1.0) {
        _newBoxSinking = false;
        _newBox.visible = false;
        game.onBanner?.call('Yashik yo\'qoldi!');
      }
    }

    // ===== Jarlik — yashik chiqqan JOYDA, o'yinchi yaqinlashganda =====
    // Shartlar:
    //  1) yashik butunlay yo'q bo'lgan (chiqib, siljib, yerga kirib bo'lgan)
    //  2) o'yinchi tikanlardan o'tib, _pitTriggerWalk piksel yurgan
    //  3) o'yinchi hali jarlikdan o'tib ketmagan
    final boxDone =
        _newBoxSpawned && !_newBoxRising && !_newBoxSliding && !_newBoxSinking;
    if (!_pitOpened &&
        boxDone &&
        centerX >= _pitTriggerX &&
        centerX < _pitX + _pitW) {
      _pitOpened = true;
      _pitBlock.visible = false; // yer birdan yo'qoladi — jarlik ko'rinadi
      game.onBanner?.call('Jarlik ochildi! Sakrab o\'ting!');
    }

    // ===== 2-yashik: jarlik ochilgan zahoti tikanning o'ng burchagidan chiqadi =====
    if (_pitOpened && !_box2Spawned) {
      _box2Spawned = true;
      _box2Rising = true;
      _box2RiseTimer = 0.0;
      _box2.visible = true;
      _box2.position.x = _box2StartX;
      _box2.position.y = _newBoxBaseY + _newBoxRise;
    }

    // yerdan ko'tarilish
    if (_box2Spawned && _box2Rising) {
      _box2RiseTimer += dt;
      final progress = (_box2RiseTimer / _newBoxRiseTime).clamp(0.0, 1.0);
      _box2.position.y = _newBoxBaseY + _newBoxRise * (1 - progress);

      if (progress >= 1.0) {
        _box2Rising = false;
        _box2Sliding = true;
      }
    }

    // o'ng tomonga surilish — jarlikka yetganda to'xtaydi
    if (_box2Spawned && _box2Sliding) {
      var newX = _box2.position.x + _box2SlideSpeed * dt;
      var arrived = false;
      if (newX >= _box2TargetX) {
        newX = _box2TargetX;
        arrived = true;
      }
      final moved = newX - _box2.position.x;
      _box2.position.x = newX;

      final boxTop = _box2.position.y;
      final boxLeft = _box2.position.x;
      final boxRight = boxLeft + _box2.size.x;
      final pLeft = p.position.x;
      final pRight = pLeft + p.size.x;
      final pBottom = p.position.y + p.size.y;

      final onTop =
          (pBottom - boxTop).abs() < 6 && pRight > boxLeft && pLeft < boxRight;

      if (onTop && p.grounded) {
        // ustida turgan o'yinchini birga olib boradi
        p.position.x += moved;
      } else {
        final overlapsY =
            pBottom > boxTop && p.position.y < boxTop + _box2.size.y;
        final overlapX = pRight > boxLeft && pLeft < boxRight;

        if (overlapsY && overlapX) {
          if (pLeft >= boxLeft) {
            p.position.x = boxRight; // o'yinchini jarlik tomonga suradi
          } else {
            p.position.x = boxLeft - p.size.x;
          }
        }
      }

      if (arrived) {
        _box2Sliding = false;
        _box2Sinking = true;
        _box2SinkTimer = 0.0;
      }
    }

    // sekin yerga kirib ketish
    if (_box2Spawned && _box2Sinking) {
      _box2SinkTimer += dt;
      final progress = (_box2SinkTimer / _box2SinkTime).clamp(0.0, 1.0);
      _box2.position.y = _newBoxBaseY + _newBoxSinkDepth * progress;

      if (progress >= 1.0) {
        _box2Sinking = false;
        _box2.visible = false;
      }
    }

    // ===== Jarlikdan o'tib, o'ng tomondagi yerga tushgach — boshqaruv teskari =====
    if (_pitOpened &&
        !_afterPitReversed &&
        p.grounded &&
        centerX >= _pitX + _pitW) {
      _afterPitReversed = true;
      game.onBanner?.call('Boshqaruv teskari bo\'ldi!');
    }
    if (_afterPitReversed) {
      game.reversed = true; // o'ngga yursa chapga, chapga yursa o'ngga
    }
  }
}