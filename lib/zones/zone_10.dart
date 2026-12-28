import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

/// Qizil tugma (bomba tugmasi ham xuddi shunday ko'rinadi)
class _Button extends PositionComponent {
  bool visible = false;
  Color color = const Color(0xFFDC2626);

  _Button(double x, double groundY)
      : super(position: Vector2(x, groundY - 10), size: Vector2(30, 10), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    canvas.drawRect(const Rect.fromLTWH(5, 0, 20, 6), Paint()..color = color);
    canvas.drawRect(const Rect.fromLTWH(2, 6, 26, 4), Paint()..color = const Color(0xFF2B1208));
  }
}

/// Uzun to'siq: ustidan sakrab bo'lmaydi
class _Wall extends PositionComponent {
  bool visible = false;

  _Wall(double x, double groundY)
      : super(position: Vector2(x, groundY - 600), size: Vector2(60, 600), priority: 4);

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), Paint()..color = const Color(0xFF050505));
  }
}

/// ZONA 10
class Zone10Controller extends ZoneBase {
  Zone10Controller(super.game);

  // Joylashuv (o'yinda sinab, shu sonlarni o'zgartiring)
  static const double _pit1X = 360, _pit1W = 220; // sakrab bo'lmaydigan chuqur
  static const double _pit2X = 1100, _pit2W = 80; // sakrab o'tiladigan chuqur
  static const double _wallX = 780;
  static const double _doorX = 980; // boshlang'ich eshik
  late double _doorAwayX; // qochgan joyi (ekranga qarab)
  static const double _doorMidX = 612; // oxirgi joy (o'rtada)
  static const double _doorButtonX = 850; // eshikni tushiradigan tugma

  // ===== QORA DEVORLAR =====
  static const double _sideW = 48;
  late RectangleComponent _top, _left, _right;
  static const double _doorSpeed = 900;
  static const double _edgeGrace = 0.18;

  static const Color _sky = Color(0xFFF9B707);

  late _Button _bomb1, _wallBomb, _bomb2, _doorBomb, _farBomb, _doorButton;
  late List<_Button> _pitButtons, _wallButtons, _allButtons;
  late _Wall _wall;
  late FloorBlock _floor1, _floor2; // chuqur ustidagi yer
  late FloorBlock _bridge; // ingichka ko'prik, tagi ko'rinib turadi

  bool _pit1Open = false, _pit1Fixed = false;
  bool _pit2Open = false;
  bool _wallSeen = false, _wallOpened = false;
  int _pitPressed = 0, _wallPressed = 0;
  int _doorPhase = 0;
  double? _fallX;
  double _edgeTime = 0;
  final List<Vector2> _path = [];

  double get _doorY => game.groundY - 76;
  double get _ceilY => math.min(190.0, game.groundY - 250);
  double get _rightWallX =>
      math.max(game.size.x - _sideW, _doorAwayX + 56 + 12);

  void _layoutWalls() {
    final w = math.max(game.size.x, _rightWallX + _sideW);
    // yon devorlar pastgacha: yer yo'qolganda ham tagi ochilib qolmaydi
    final h = game.groundY - _ceilY + 1500;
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
    // eshik chuqurdan o'ngda, lekin o'ng devordan oldinda
    _doorAwayX = (game.size.x - _sideW - 12 - 56)
        .clamp(_pit2X + _pit2W + 4, 1200.0);

    game.add(RectangleComponent(
      position: Vector2(0, -500),
      size: Vector2(2400, 2000),
      paint: Paint()..color = _sky,
      priority: -1000,
    ));

    _addBlock(0, _pit1X);
    _addBlock(_pit1X + _pit1W, _pit2X - _pit1X - _pit1W);
    _addBlock(_pit2X + _pit2W, 2400 - _pit2X - _pit2W);

    _floor1 = _addBlock(_pit1X, _pit1W);
    _floor2 = _addBlock(_pit2X, _pit2W);
    _bridge = _addBlock(_pit1X, _pit1W, height: 14);

    _bomb1 = _Button(220, gy);
    // chap devor ostida qolmasligi uchun o'ngga surilgan
    _pitButtons = [_Button(180, gy), _Button(125, gy), _Button(68, gy)];
    _wallButtons = [_Button(690, gy), _Button(610, gy)];
    _wallBomb = _Button(735, gy);
    _bomb2 = _Button(850, gy);
    _doorBomb = _Button(1030, gy); // birinchi eshikdan o'ngroqda
    _farBomb = _Button(_rightWallX - 36, gy); // o'ng devor yonida
    _doorButton = _Button(_doorButtonX, gy);
    _allButtons = [
      _bomb1,
      ..._pitButtons,
      ..._wallButtons,
      _wallBomb,
      _bomb2,
      _doorBomb,
      _farBomb,
      _doorButton,
    ];
    game.addAll(_allButtons);

    _wall = _Wall(_wallX, gy);
    game.add(_wall);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(_doorX, _doorY),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
    RectangleComponent black() => RectangleComponent(
      paint: Paint()..color = const Color(0xFF050505),
      priority: 20,
    );
    _top = black();
    _left = black();
    _right = black();
    game.addAll([_top, _left, _right]);
    _layoutWalls();

    reset();
  }

  FloorBlock _addBlock(double x, double width, {double height = 700}) {
    final block = FloorBlock(
      baseX: x,
      baseY: game.groundY,
      baseWidth: width,
      height: height,
      showSteps: false,
    );
    game.blocks.add(block);
    game.add(block);
    return block;
  }

  /// Yerni yo'qotadi yoki qaytaradi
  void _setFloor(FloorBlock block, bool solid) {
    if (solid == game.blocks.contains(block)) return;
    if (solid) {
      game.blocks.add(block);
      game.add(block);
    } else {
      game.blocks.remove(block);
      block.removeFromParent();
    }
  }

  @override
  void reset() {
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.finishDoor.position.setValues(_doorX, _doorY);
    game.reversed = false;

    _pit1Open = _pit1Fixed = false;
    _pit2Open = false;
    _wallSeen = _wallOpened = false;
    _pitPressed = _wallPressed = 0;
    _doorPhase = 0;
    _fallX = null;
    _edgeTime = 0;
    _path.clear();

    for (final b in _allButtons) {
      b.visible = false;
      b.color = const Color(0xFFDC2626);
    }
    _wall.visible = false;
    _setFloor(_floor1, true);
    _setFloor(_floor2, true);
    _setFloor(_bridge, false);
  }

  /// Oxirgi bosqich tugamaguncha eshikka kirib bo'lmaydi
  @override
  bool get canFinish => _doorPhase == 3 && _path.isEmpty;

  void _die(String message) {
    game.onBanner?.call(message);
    game.respawnPlayer();
  }

  bool _pressed(_Button b, Rect body) =>
      b.visible &&
      body.bottom >= game.groundY - 4 &&
      body.right > b.position.x &&
      body.left < b.position.x + b.size.x;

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

  @override
  void update(double dt) {
    _layoutWalls();
    if (game.finished || game.enteringDoor) return;
    _keepInside();

    final p = game.player;
    final gy = game.groundY;
    final cx = p.position.x + p.size.x * 0.5;
    final body = Rect.fromLTWH(
      p.position.x + p.size.x * 0.25,
      p.position.y,
      p.size.x * 0.5,
      p.size.y,
    );

    // 1. Birinchi bomba
    if (cx >= 130) _bomb1.visible = true;

    // Bombalar
    for (final bomb in [_bomb1, _wallBomb, _bomb2, _doorBomb, _farBomb]) {
      if (_pressed(bomb, body)) {
        _die('Bomba portladi!');
        return;
      }
    }

    // 2. Katta chuqur ochiladi, 3 ta tugma chiqadi
    if (!_pit1Open && !_pit1Fixed && cx >= 300) {
      _pit1Open = true;
      _setFloor(_floor1, false);
      _pitButtons.first.visible = true;
    }
    if (_pit1Open) {
      for (final b in _pitButtons) {
        if (_pressed(b, body)) {
          b.visible = false;
          _pitPressed++;
          if (_pitPressed < _pitButtons.length) {
            _pitButtons[_pitPressed].visible = true;
          }
          break;
        }
      }
      if (_pitPressed == _pitButtons.length) {
        _pit1Open = false;
        _pit1Fixed = true;
        _setFloor(_bridge, true);
      }
    }

    // 3. Uzun to'siq
    if (!_wallSeen && _pit1Fixed && cx >= 640) {
      _wallSeen = true;
      _wall.visible = true;
      _wallButtons.first.visible = true;
    }
    if (_wallSeen && !_wallOpened) {
      for (final b in _wallButtons) {
        if (_pressed(b, body)) {
          b.visible = false;
          _wallPressed++;
          if (_wallPressed < _wallButtons.length) {
            _wallButtons[_wallPressed].visible = true;
          }
          break;
        }
      }
      if (_wallPressed == _wallButtons.length) {
        _wallOpened = true;
        _wall.visible = false;
        _wallBomb.visible = true; // 3-tugma bomba
      }
    }
    if (_wall.visible && p.position.x + p.size.x * 0.75 > _wallX) {
      p.position.x = _wallX - p.size.x * 0.75;
    }

    // 4. Yana bomba: oldingisidan o'tgach chiqadi
    // Eshik tepaga ketgach, bu joyda eshikni tushiradigan tugma turadi
    if (_wallOpened && cx > 790 && _doorPhase < 2) _bomb2.visible = true;

    // 5. Ikkinchi chuqur (eshik qochgandan keyin)
    if (!_pit2Open && _doorPhase == 1 && cx >= _pit2X - 40) {
      _pit2Open = true;
      _setFloor(_floor2, false);
    }

    // Chuqurga tushish
    final overPit1 = _pit1Open && cx > _pit1X && cx < _pit1X + _pit1W;
    final overPit2 = _pit2Open && cx > _pit2X && cx < _pit2X + _pit2W;
    if ((body.bottom - gy).abs() <= 4 && (overPit1 || overPit2)) {
      _edgeTime += dt;
      if (_edgeTime >= _edgeGrace) _fallX = cx;
    } else {
      _edgeTime = 0;
    }
    if (_pit1Open && cx >= _pit1X + _pit1W) {
      _fallX ??= _pit1X + _pit1W / 2;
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

    // 6-8. Eshik o'yinlari
    _moveDoor(dt);
    if (_path.isNotEmpty) return;

    final highY = _ceilY; // eshik tepa devorga tegib to'xtaydi

    switch (_doorPhase) {
      case 0: // yetay deganda qochadi
        if (_wallOpened && cx >= _doorX - 80) {
          _path.add(Vector2(_doorAwayX, _doorY));
          _doorPhase = 1;
        }
      case 1: // chuqurdan o'tgach eshik o'rtaga, tepaga ketadi
        if (cx > _pit2X + _pit2W) {
          _path.addAll([
            Vector2(_doorAwayX, highY),
            Vector2(_doorMidX, highY),
          ]);
          _bomb2.visible = false; // o'rniga haqiqiy tugma chiqadi
          _doorBomb.visible = true;
          _farBomb.visible = true;
          _doorButton.visible = true;
          _doorPhase = 2;
        }
      case 2: // to'g'ri tugma eshikni tushiradi
        if (_pressed(_doorButton, body)) {
          _doorButton.visible = false;
          _path.add(Vector2(_doorMidX, _doorY));
          _doorPhase = 3;
        }
    }
  }
}