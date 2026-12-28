import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

/// Qizil tugma (bomba tugmasi ham shu)
class _Button extends PositionComponent {
  bool visible = false;
  _Button(double x, double groundY)
    : super(position: Vector2(x, groundY - 10), size: Vector2(30, 10), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    canvas.drawRect(const Rect.fromLTWH(5, 0, 20, 6), Paint()..color = const Color(0xFFDC2626));
    canvas.drawRect(const Rect.fromLTWH(2, 6, 26, 4), Paint()..color = const Color(0xFF2B1208));
  }
}

/// Chuqurdan chiqadigan tayoq
class _Wall extends PositionComponent {
  static const double thickness = 30; // devor qalinligi (oldin 16 edi)
  bool visible = false;
  _Wall(double x, double groundY)
    : super(position: Vector2(x, groundY - 130), size: Vector2(thickness, 130), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), Paint()..color = const Color(0xFF050505));
  }
}

/// Eshik oldidagi tikanlar
class _Spikes extends PositionComponent {
  bool visible = false;
  _Spikes(double x, double groundY, double width)
    : super(position: Vector2(x, groundY - 20), size: Vector2(width, 20), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final paint = Paint()..color = const Color(0xFF050505);
    for (var x = 0.0; x + 12 <= size.x; x += 12) {
      final path = Path()
        ..moveTo(x, size.y)
        ..lineTo(x + 6, 0)
        ..lineTo(x + 12, size.y)
        ..close();
      canvas.drawPath(path, paint);
    }
  }
}

/// ZONA 8
class Zone8Controller extends ZoneBase {
  Zone8Controller(super.game);

  static const double _bombX = 250;
  static const double _pit1X = 400, _pit1W = 90;
  static const double _pit2X = 650, _pit2W = 220;
  static const double _platX = 730, _platW = 60, _platUp = 44;
  static const double _doorX = 1000; // boshlang'ich joy
  late double _doorX2; // surilgan joy (ekran kengligiga qarab)
  static const double _doorHomeX = 100; // user tug'ilgan joy
  // ===== QORA DEVORLAR =====
  static const double _sideW = 48;
  late RectangleComponent _top, _left, _right;
  static const double _doorSpeed = 900;
  static const double _near = 120;
  static const double _spikeX = 1110, _spikeW = 48;
  static const double _wallTime = 1.5;

  static const Color _sky = Color(0xFFF9B707);
  static const Color _ground = Color(0xFF050505);

  late _Button _bomb, _startButton, _oldButton;
  late _Wall _wall;
  late _Spikes _spikes;
  late RectangleComponent _cover1, _cover2, _plat;

  int _phase = 0;
  double _wallLeft = 0;
  bool _usedRight = false, _usedLeft = false;
  double _prevX = 0;
  double? _fallX; // user tushayotgan chuqur markazi
  double _edgeTime = 0; // chuqur ustida turgan vaqt
  static const double _edgeGrace = 0.18; // sakrab ulgurish uchun
  double? _prevBottom;
  final List<Vector2> _path = []; // eshik yuradigan nuqtalar

  double get _doorY => game.groundY - 76;
  double get _ceilY => math.min(190.0, game.groundY - 250);
  double get _rightWallX => math.max(game.size.x - _sideW, _doorX2 + 56 + 12);

  // eshik havoda turganda kirib bo'lmaydi
  @override
  bool get canFinish => game.finishDoor.position.y >= _doorY - 1;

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

  /// O'yinchi yon devorlar orasida qoladi.
  void _keepInside() {
    final p = game.player;
    final maxX = _rightWallX - p.size.x;
    game.maxPlayerX = maxX;
    p.position.x = p.position.x.clamp(_sideW, maxX);
  }

  @override
  void load() {
    final gy = game.groundY;
    _doorX2 = (game.size.x - _sideW - 12 - 56).clamp(1170.0, 1210.0);

    game.add(RectangleComponent(
      position: Vector2(0, -500),
      size: Vector2(2400, 2000),
      paint: Paint()..color = _sky,
      priority: -1000,
    ));

    _addBlock(0, _pit1X);
    _addBlock(_pit1X + _pit1W, _pit2X - _pit1X - _pit1W);
    _addBlock(_pit2X + _pit2W, 2400 - _pit2X - _pit2W);

    _cover1 = _cover(_pit1X, _pit1W);
    _cover2 = _cover(_pit2X, _pit2W);

    _bomb = _Button(_bombX, gy);
    _startButton = _Button(55, gy); // chap devor ostida qolmasin
    _oldButton = _Button(_doorX2 + 8, gy);
    _wall = _Wall(_pit1X + _pit1W, gy);
    _plat = RectangleComponent(
      position: Vector2(_platX, gy - _platUp),
      size: Vector2(_platW, 16),
      priority: 4,
    );
    _spikes = _Spikes(_spikeX, gy, _spikeW);
    game.add(_spikes);
    game.addAll([_bomb, _startButton, _oldButton, _wall, _plat]);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(_doorX, _doorY),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
    RectangleComponent black() => RectangleComponent(
      paint: Paint()..color = _ground,
      priority: 20,
    );
    _top = black();
    _left = black();
    _right = black();
    game.addAll([_top, _left, _right]);
    _layoutWalls();

    reset();
  }

  RectangleComponent _cover(double x, double width) {
    final cover = RectangleComponent(
      position: Vector2(x, game.groundY),
      size: Vector2(width, 700),
      priority: -1,
    );
    game.add(cover);
    return cover;
  }

  void _addBlock(double x, double width) {
    final block = FloorBlock(
      baseX: x,
      baseY: game.groundY,
      baseWidth: width,
      height: 700,
      showSteps: false,
    );
    game.blocks.add(block);
    game.add(block);
  }

  @override
  void reset() {
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.finishDoor.position.setValues(_doorX, _doorY);
    game.reversed = false;

    _phase = 0;
    _path.clear();
    _wallLeft = 0;
    _usedRight = _usedLeft = false;
    _prevX = 0;
    _fallX = null;
    _edgeTime = 0;
    _spikes.visible = false;
    _prevBottom = null;
    _bomb.visible = _startButton.visible = _oldButton.visible = false;
    _wall.visible = false;
    _cover1.paint = Paint()..color = _ground;
    _cover2.paint = Paint()..color = _ground;
    _plat.paint = Paint()..color = Colors.transparent;
  }

  void _die(String message) {
    game.onBanner?.call(message);
    game.respawnPlayer();
  }

  void _showWall(double x) {
    _wall.position.x = x;
    _wall.visible = true;
    _wallLeft = _wallTime;
  }

  void _collideWall() {
    if (!_wall.visible) return;
    final p = game.player;
    final l = _wall.position.x, r = l + _wall.size.x, t = _wall.position.y;
    final bottom = p.position.y + p.size.y;
    final overlaps = p.position.x + p.size.x * 0.75 > l &&
        p.position.x + p.size.x * 0.25 < r &&
        bottom > t;
    if (!overlaps) return;

    if ((_prevBottom ?? bottom) <= t + 4) {
      // tepasiga tushdi
      p.position.y = t - p.size.y;
      p.vy = 0;
      p.grounded = true;
    } else if (_prevX < l + _wall.size.x / 2) {
      p.position.x = l - p.size.x * 0.75; // chapdan urildi
    } else {
      p.position.x = r - p.size.x * 0.25; // o'ngdan urildi
    }
  }

  /// Eshikni nuqtalar bo'ylab yurgizadi
  void _moveDoor(double dt) {
    if (_path.isEmpty) return;
    final pos = game.finishDoor.position;
    final diff = _path.first - pos;
    final step = _doorSpeed * dt;
    if (diff.length <= step) {
      pos.setFrom(_path.removeAt(0));
    } else {
      pos.add(diff.normalized() * step);
    }
  }

  bool _pressed(_Button b, Rect body) =>
      b.visible &&
      body.bottom >= game.groundY - 4 &&
      body.right > b.position.x &&
      body.left < b.position.x + b.size.x;

  @override
  void update(double dt) {
    _layoutWalls();
    if (game.finished || game.enteringDoor) return;
    _keepInside();

    final p = game.player;
    final gy = game.groundY;
    // chuqur yonidagi devor qattiq: ichidan o'tib bo'lmaydi
    _collideWall();
    final cx = p.position.x + p.size.x * 0.5;

    // Tayoqcha ustida turish (katta chuqur o'rtasida)
    final bottom = p.position.y + p.size.y;
    final top = gy - _platUp;
    final onX = p.position.x + p.size.x * 0.75 > _platX &&
        p.position.x + p.size.x * 0.25 < _platX + _platW;
    if (_plat.paint.color != Colors.transparent &&
        onX &&
        (_prevBottom ?? bottom) <= top + 4 &&
        bottom >= top) {
      p.position.y = top - p.size.y;
      p.grounded = true;
    }
    _prevBottom = p.position.y + p.size.y;

    final body = Rect.fromLTWH(
      p.position.x + p.size.x * 0.25,
      p.position.y,
      p.size.x * 0.5,
      p.size.y,
    );

    // 1. Tugma chiqadi, tagida bomba
    if (cx >= _bombX - 110) _bomb.visible = true;
    if (_phase < 5 && _pressed(_bomb, body)) {
      _die('Bomba portladi!');
      return;
    }

    // 2. Birinchi chuqur va tayoq
    if (cx >= _bombX + 70) {
      _cover1.paint = Paint()..color = _sky;
    }
    final inAir = body.bottom < gy - 8;
    // Borishda o'ng tomonda, qaytishda chap tomonda chiqadi
    final goingRight = cx > _prevX;
    final goingLeft = cx < _prevX;
    _prevX = cx;
    if (!_wall.visible && inAir && cx > _pit1X && cx < _pit1X + _pit1W) {
      if (goingRight && !_usedRight) {
        _usedRight = true;
        _showWall(_pit1X + _pit1W);
      } else if (goingLeft && !_usedLeft && _phase >= 2) {
        _usedLeft = true;
        _showWall(_pit1X - _Wall.thickness);
      }
    }
    if (_wall.visible) {
      _wallLeft -= dt;
      if (_wallLeft <= 0) _wall.visible = false;
    }
    // 3. Katta chuqur
    if (cx >= _pit2X - 70) {
      _cover2.paint = Paint()..color = _sky;
      _plat.paint = Paint()..color = _ground;
    }

    // Chuqur ustida biroz tursa tushadi, ungacha sakrab ulguradi
    final overPit1 = cx > _pit1X && cx < _pit1X + _pit1W && cx >= _bombX + 70;
    final overPit2 = cx > _pit2X && cx < _pit2X + _pit2W;
    if ((body.bottom - gy).abs() <= 4 && (overPit1 || overPit2)) {
      _edgeTime += dt;
      if (_edgeTime >= _edgeGrace) {
        _fallX = overPit1 ? _pit1X + _pit1W / 2 : cx;
      }
    } else {
      _edgeTime = 0;
    }
    if (_fallX != null) {
      p.position.x = _fallX! - p.size.x / 2;
      p.position.y += 450 * dt;
      p.grounded = false;
    }

    if (body.bottom > gy + 120) {
      _die('Chuqurga tushdingiz!');
      return;
    }

    // Surilgan eshikka yaqinlashganda tikan chiqadi
    if (_phase >= 1 && cx >= _spikeX - 70) _spikes.visible = true;
    if (_spikes.visible &&
        body.overlaps(Rect.fromLTWH(_spikeX + 4, gy - 16, _spikeW - 8, 16))) {
      _die('Tikanga tushdingiz!');
      return;
    }

    // 4. Eshik o'yinlari
    _moveDoor(dt);
    if (_path.isNotEmpty) return;

    final door = game.finishDoor.position;
    final near = (cx - (door.x + 28)).abs() < _near;
    final highY = _ceilY; // eshik tepa devorga tegib to'xtaydi

    switch (_phase) {
      case 0: // yaqinlashsa suriladi
        if (near) {
          _path.add(Vector2(_doorX2, _doorY));
          _phase = 1;
        }
      case 1: // yana borsa tepaga ko'tariladi
        if (near) {
          _path.add(Vector2(_doorX2, highY));
          _phase = 2;
        }
      case 2: // tug'ilgan joyda tugma
        _startButton.visible = true;
        if (_pressed(_startButton, body)) {
          _startButton.visible = false;
          _path.add(Vector2(_doorX2, _doorY));
          _phase = 3;
        }
      case 3: // yaqinlashsa tug'ilgan joyga qochadi (tepadan)
        if (near) {
          _path.addAll([
            Vector2(_doorX2, highY),
            Vector2(_doorHomeX, highY),
            Vector2(_doorHomeX, _doorY),
          ]);
          _phase = 4;
        }
      case 4: // yetay deganda yana ko'tariladi
        if (near) {
          _path.add(Vector2(_doorHomeX, highY));
          _phase = 5;
        }
      case 5: // endi chapdagi tugma eshikni tushiradi, o'ngdagisi bomba
        _oldButton.visible = true;
        if (_pressed(_oldButton, body)) {
          _die('Bomba portladi!');
          return;
        }
        if (_pressed(_bomb, body)) {
          _oldButton.visible = false;
          _path.add(Vector2(_doorHomeX, _doorY));
          _phase = 6;
        }
    }
  }
}