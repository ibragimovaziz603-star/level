import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

/// Qizil tugma (bomba tugmasi ham shu)
class _Button extends PositionComponent {
  bool visible = false;
  _Button(double x, double groundY)
    : super(position: Vector2(x, groundY - 8), size: Vector2(40, 8), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    canvas.drawRect(size.toRect(), Paint()..color = const Color(0xFFDC2626));
  }
}

/// Chuqurdan chiqadigan tayoq
class _Wall extends PositionComponent {
  bool visible = false;
  _Wall(double x, double groundY)
    : super(position: Vector2(x, groundY - 130), size: Vector2(16, 130), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    canvas.drawRect(size.toRect(), Paint()..color = const Color(0xFF5A2A0C));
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
  static const double _doorX2 = 1130; // surilgan joy
  static const double _doorEndX = 1200; // oxirida tushadigan joy
  static const double _doorHomeX = 100; // user tug'ilgan joy
  static const double _doorUp = 250;
  static const double _doorSpeed = 900;
  static const double _near = 120;
  static const double _wallTime = 0.5;

  static const Color _sky = Color(0xFFF9B707);
  static const Color _ground = Color(0xFF050505);

  late _Button _bomb, _startButton, _oldButton;
  late _Wall _wall;
  late RectangleComponent _cover1, _cover2, _plat;

  int _phase = 0;
  double _wallLeft = 0;
  bool _wallUsed = false;
  double? _prevBottom;
  final List<Vector2> _path = []; // eshik yuradigan nuqtalar

  double get _doorY => game.groundY - 76;

  @override
  void load() {
    final gy = game.groundY;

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
    _startButton = _Button(15, gy);
    _oldButton = _Button(_doorX2 + 8, gy);
    _wall = _Wall(_pit1X + _pit1W + 2, gy);
    _plat = RectangleComponent(
      position: Vector2(_platX, gy - _platUp),
      size: Vector2(_platW, 16),
      priority: 4,
    );
    game.addAll([_bomb, _startButton, _oldButton, _wall, _plat]);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(_doorX, _doorY),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
    game.maxPlayerX = 1270;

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
    _wallUsed = false;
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
    if (game.finished || game.enteringDoor) return;

    final p = game.player;
    final gy = game.groundY;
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
    if (_pressed(_bomb, body)) {
      _die('Bomba portladi!');
      return;
    }

    // 2. Birinchi chuqur va tayoq
    if (cx >= _bombX + 70) _cover1.paint = Paint()..color = _sky;
    final inAir = body.bottom < gy - 8;
    if (!_wallUsed && inAir && cx > _pit1X && cx < _pit1X + _pit1W) {
      _wallUsed = true;
      _wall.visible = true;
      _wallLeft = _wallTime;
    }
    if (_wall.visible) {
      _wallLeft -= dt;
      if (_wallLeft <= 0) {
        _wall.visible = false;
      } else if (body.overlaps(_wall.toRect())) {
        p.position.x = _wall.position.x - p.size.x * 0.75;
      }
    }

    // 3. Katta chuqur
    if (cx >= _pit2X - 70) {
      _cover2.paint = Paint()..color = _sky;
      _plat.paint = Paint()..color = const Color(0xFF5A2A0C);
    }

    if (body.bottom > gy + 120) {
      _die('Chuqurga tushdingiz!');
      return;
    }

    // 4. Eshik o'yinlari
    _moveDoor(dt);
    if (_path.isNotEmpty) return;

    final door = game.finishDoor.position;
    final near = (cx - (door.x + 28)).abs() < _near;
    final highY = _doorY - _doorUp;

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
      case 5: // eski joyda tugma, faqat borganda chiqadi
        if ((cx - (_doorX2 + 28)).abs() < 110) _oldButton.visible = true;
        if (_pressed(_oldButton, body)) {
          _oldButton.visible = false;
          door.setValues(_doorEndX, highY);
          _path.add(Vector2(_doorEndX, _doorY));
          _phase = 6;
        }
    }
  }
}