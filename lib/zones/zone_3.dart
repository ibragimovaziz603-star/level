import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';
import 'zone_4.dart' show FloorButton;

class Zone3Controller extends ZoneBase {
  Zone3Controller(super.game);

  static const Color _bgColor = Color(0xFFF2AC00);

  // DEVORLAR (tepa va ikki yon)
  static const double _sideW = 48.0;
  static const double _ceilY = 190.0;

  static const double _doorX = 1120.0;
  static const double _doorRestY = 445.0 - 76.0;
  static const double _doorTopY = _ceilY + 10.0; // tepa devor ostida qoladi

  static const double _btnX = 300.0;
  static const double _btnW = 26.0;
  static const double _btnH = 18.0;

  static const double _pitStartX = 560.0;
  static const double _pitW = 90.0;

  static const double _wallX = _pitStartX + _pitW;
  static const double _wallW = 50.0;
  static const double _wallH = 140.0;

  static const double _kinopkaX = 110.0;
  static const double _kinopkaW = 26.0;
  static const double _kinopkaH = 10.0;

  // FINAL DEVOR (faqat 300px atrofida, eshikdan uzoqda)
  static const double _finalWallW = 60.0;
  static const double _finalWallH = 180.0;
  static const double _finalWallLife = 1.5;
  static const double _finalWallTriggerDist = 90.0;
  static const double _finalWallOffset = 20.0;

  // ESHIK SURILISHI (ekrandan chiqib ketmasligi uchun 120 -> 90)
  static const double _doorSlideDistance = 90.0;
  static const double _doorSlideSpeed = 260.0;

  // TRAP KINOPKA
  static const double _trapKinopkaW = 28.0;
  static const double _trapKinopkaH = 10.0;
  static const double _trapExplodeDelay = 0.12;
  static const double _trapDoorTriggerDist = 40.0;

  late FloorBlock _pitFloor;
  late FloorBlock _wall;
  late FloorBlock _finalWall;
  late ButtonComponent _btn;
  late RectangleComponent _top, _left, _right;
  FloorButton? _kinopka; // tug‘ilgan joydagi (keyin chiqadi, BOMBA)
  FloorButton? _midKinopka; // o‘rtadagi (avval BOMBA, keyin eshikni tushiradi)
  bool _swapped = false;
  double _doorY = _doorRestY;

  bool _btnActive = false;
  bool _exploded = false;
  double _explodeTimer = 0.0;

  bool _pitDropped = false;
  bool _wallSpawned = false;
  double _wallTimer = 0.0;
  bool _fallingFromWall = false;

  bool _doorRaised = false;
  bool _doorLowered = false;

  bool _finalWallSpawned = false;
  double _finalWallTimer = 0.0;

  bool _doorReached = false;
  bool _doorSliding = false;
  double _doorSlideProgress = 0.0;
  double _doorBaseX = _doorX;
  double _doorFinalX = _doorX;

  bool _trapKinopkaShown = false;
  FloorButton? _trapKinopka;
  double _trapKinopkaX = 0.0;
  bool _trapTriggered = false;
  double _trapExplodeTimer = 0.0;

  int deaths = 0;
  String _cause = '';

  /// Eshik surilgandan keyin ham o‘ng devorga tegmaydigan boshlang‘ich joy.
  double get _doorStartX =>
      min(_doorX, game.size.x - _sideW - 56.0 - _doorSlideDistance - 20.0);

  /// Eshik surilib bo‘lgach, o‘yinchi eshikning yangi joyiga yaqin bo‘lsa true.
  @override
  bool get canFinish {
    if (_trapTriggered) return false;
    if (_doorSliding) return false;
    if (!_doorLowered) return false;
    if (_doorY < _doorRestY - 5.0) return false;

    final door = game.finishDoor;
    if (door == null) return false;

    final pl = game.player;
    final cx = pl.position.x + pl.size.x * 0.5;
    final doorCenterX = door.position.x + door.size.x * 0.5;

    return (cx - doorCenterX).abs() <= 55.0;
  }

  @override
  void load() {
    game.add(RectangleComponent(
      position: Vector2(0.0, -500.0),
      size: Vector2(2400.0, 2000.0),
      paint: Paint()..color = _bgColor,
      priority: -1000,
    ));

    FloorBlock mk(double x, double w, {double height = 700.0}) {
      final b = FloorBlock(
        baseX: x,
        baseY: game.groundY,
        baseWidth: w,
        height: height,
        showSteps: false,
      );
      game.blocks.add(b);
      game.add(b);
      return b;
    }

    mk(0.0, _pitStartX);
    _pitFloor = mk(_pitStartX, _pitW);
    mk(_pitStartX + _pitW, 2400.0 - (_pitStartX + _pitW));

    _wall = mk(_wallX, _wallW, height: _wallH);
    _wall.position.y = game.groundY - _wallH;
    _wall.visible = false;
    game.z3Wall = _wall;

    _finalWall = mk(
      _btnX + _finalWallOffset,
      _finalWallW,
      height: _finalWallH,
    );
    _finalWall.position.y = game.groundY - _finalWallH;
    _finalWall.visible = false;

    _btn = ButtonComponent(
      position: Vector2(_btnX - _btnW / 2.0, game.groundY - _btnH),
      size: Vector2(_btnW, _btnH),
      showBody: false, // faqat portlash effekti uchun
    );
    _btn.visible = false;
    game.add(_btn);

    final door = FinishDoorComponent(
      position: Vector2(_doorStartX, _doorRestY),
      size: Vector2(56.0, 76.0),
    );
    game.finishDoor = door;
    game.add(door);
    _doorY = _doorRestY;
    _doorBaseX = _doorStartX;
    _doorFinalX = _doorStartX;

    RectangleComponent black() => RectangleComponent(
          paint: Paint()..color = const Color(0xFF050505),
          priority: 10,
        );
    _top = black();
    _left = black();
    _right = black();
    game.add(_top);
    game.add(_left);
    game.add(_right);
  }

  /// Devorlar ekran o‘lchamiga moslashadi.
  void _layoutWalls() {
    final double w = game.size.x;
    _top.size.setValues(w, _ceilY);
    _left.position.setValues(0.0, _ceilY - 1.0);
    _left.size.setValues(_sideW, game.groundY - _ceilY + 2.0);
    _right.position.setValues(w - _sideW, _ceilY - 1.0);
    _right.size.setValues(_sideW, game.groundY - _ceilY + 2.0);
  }

  /// O‘yinchi devorlar orasida qoladi.
  void _keepInside() {
    final pl = game.player;
    final double maxX = game.size.x - _sideW - pl.size.x;
    game.maxPlayerX = maxX;
    pl.position.x = pl.position.x.clamp(_sideW, maxX);
  }

  @override
  void reset() {
    deaths++;
    for (final b in game.blocks) {
      b.restoreGeometry();
    }

    _btnActive = false;
    _exploded = false;
    _explodeTimer = 0.0;
    _btn.visible = false;
    _btn.resetExplosion();

    _pitDropped = false;
    _wallSpawned = false;
    _wallTimer = 0.0;
    _fallingFromWall = false;

    _wall.visible = false;
    _wall.position.y = game.groundY - _wallH;

    _doorRaised = false;
    _doorLowered = false;
    _doorY = _doorRestY;

    _finalWallSpawned = false;
    _finalWallTimer = 0.0;
    _finalWall.visible = false;
    _finalWall.position.y = game.groundY - _finalWallH;

    _kinopka?.removeFromParent();
    _kinopka = null;
    _midKinopka?.removeFromParent();
    _midKinopka = null;
    _swapped = false;

    _doorReached = false;
    _doorSliding = false;
    _doorSlideProgress = 0.0;
    _doorBaseX = _doorStartX;
    _doorFinalX = _doorStartX;

    _trapKinopkaShown = false;
    _trapKinopka?.removeFromParent();
    _trapKinopka = null;
    _trapKinopkaX = 0.0;
    _trapTriggered = false;
    _trapExplodeTimer = 0.0;

    final door = game.finishDoor;
    if (door != null) {
      door.visible = true;
      door.position = Vector2(_doorStartX, _doorY);
      door.isOpen = false;
      door.openProgress = 0.0;
    }

    game.onBanner?.call(_deathMessage());
  }

  String _deathMessage() {
    const jokes = [
      'Asabingiz joyidami?',
      'Yana bir bor urinib ko\'ring!',
      'Bu hali boshlanishi...',
      'Zona 3 sizni kutgan edi!',
    ];
    final c = _cause.isEmpty ? 'Portlash!' : _cause;
    _cause = '';
    return '$c  (O\'lim: $deaths)  ${jokes[deaths % jokes.length]}';
  }

  void _die(String cause) {
    _cause = cause;
    game.respawnPlayer();
  }

  FloorButton _newButton(int index, double centerX) {
    final b = FloorButton(
      index: index,
      centerX: centerX,
      groundY: game.groundY,
    );
    b.revealed = true;
    b.reveal = 1.0;
    game.add(b);
    return b;
  }

  bool _steppedOn(double centerX) {
    final pl = game.player;
    if (!pl.grounded) return false;
    final Rect kinRect = Rect.fromLTWH(
      centerX - _kinopkaW / 2.0,
      game.groundY - _kinopkaH,
      _kinopkaW,
      _kinopkaH,
    );
    final Rect pRect = Rect.fromLTWH(
      pl.position.x + 4.0,
      pl.position.y + 4.0,
      pl.size.x - 8.0,
      pl.size.y - 8.0,
    );
    return pRect.overlaps(kinRect);
  }

  void _explodeAt(double centerX) {
    _exploded = true;
    _explodeTimer = 0.10;
    _btn.position.x = centerX - _btnW / 2.0;
    _btn.visible = true;
    _btn.spawnExplosion();
  }

  void _showTrapKinopka() {
    if (_trapKinopkaShown) return;
    _trapKinopkaShown = true;
    _trapKinopkaX = _doorBaseX + 28.0;
    _trapKinopka = FloorButton(
      index: 100,
      centerX: _trapKinopkaX,
      groundY: game.groundY,
    );
    _trapKinopka!.revealed = true;
    _trapKinopka!.reveal = 1.0;
    game.add(_trapKinopka!);
  }

  @override
  void update(double dt) {
    _layoutWalls();
    if (game.finished || game.enteringDoor) return;
    _keepInside();

    final door = game.finishDoor;
    if (door == null) return;

    final pl = game.player;
    final cx = pl.position.x + pl.size.x * 0.5;

    // Trap portlash taymeri
    if (_trapTriggered) {
      _trapExplodeTimer -= dt;
      if (_trapExplodeTimer <= 0.0) {
        _die('Bomba portladi!');
        return;
      }
    }

    if (_fallingFromWall) {
      if (pl.position.y > 760.0) {
        _fallingFromWall = false;
        _die('Devordan yiqildingiz!');
        return;
      }
      if (pl.grounded && pl.position.y >= game.groundY - pl.size.y - 1.0) {
        _fallingFromWall = false;
        _die('Devordan yiqildingiz!');
        return;
      }
      return;
    }

    if (!_btnActive && cx >= 180.0) {
      _btnActive = true;
      _midKinopka = _newButton(98, _btnX);
    }

    // O‘rtadagi kinopka: almashguncha bomba, keyin eshikni tushiradi
    if (_midKinopka != null && !_exploded && _steppedOn(_btnX)) {
      if (!_swapped) {
        _midKinopka!.removeFromParent();
        _midKinopka = null;
        _explodeAt(_btnX);
      } else if (!_doorLowered) {
        _doorLowered = true;
        _midKinopka!.pressed = true;
      }
    }

    if (_exploded) {
      _explodeTimer -= dt;
      if (_explodeTimer <= 0.0) {
        _die('Portlash!');
        return;
      }
    }

    final double distToPit = _pitStartX - (pl.position.x + pl.size.x);
    if (!_pitDropped && distToPit <= 5.0 && distToPit >= -2.0) {
      _pitDropped = true;
      _pitFloor.fallVy = 15.0;
      _pitFloor.triggerFallAnim();
    }

    if (_pitDropped &&
        !_wallSpawned &&
        pl.vy < -50.0 &&
        cx >= _pitStartX - 40.0) {
      _wallSpawned = true;
      _wall.visible = true;
      _wall.position.y = game.groundY - _wallH;
      _wallTimer = 1.0;
    }

    if (_wallSpawned && _wall.visible) {
      _wallTimer -= dt;
      if (_wallTimer <= 0.0) {
        _wall.visible = false;
      }
    }

    // Devor tekshiruvi faqat devor ko‘rinib turganda va eshikdan uzoqda
    if (_wall.visible && !_wall.falling && cx < _doorStartX - 200.0) {
      final double wallLeft = _wall.position.x;
      final double wallRight = _wall.position.x + _wall.size.x;
      final double playerRight = pl.position.x + pl.size.x;
      final double playerLeft = pl.position.x;
      final double wallTop = _wall.position.y;
      final double playerBottom = pl.position.y + pl.size.y;

      if (playerRight >= wallLeft - 2.0 &&
          playerLeft <= wallRight + 2.0 &&
          playerBottom >= wallTop - 4.0) {
        _fallingFromWall = true;
        return;
      }
    }

    if (_wall.visible &&
        !_wall.falling &&
        pl.vy < 0.0 &&
        cx < _doorStartX - 200.0) {
      final double wallLeft = _wall.position.x;
      final double wallRight = _wall.position.x + _wall.size.x;
      final double playerRight = pl.position.x + pl.size.x;
      final double playerLeft = pl.position.x;

      if (playerRight >= wallLeft && playerLeft <= wallRight) {
        _fallingFromWall = true;
        return;
      }
    }

    const double spawnBtnX = _kinopkaX + _kinopkaW / 2.0;

    if (!_doorRaised && !_doorLowered && cx >= _doorStartX - 150.0) {
      _doorRaised = true;
    }

    if (_doorRaised && !_doorLowered) {
      _doorY = max(_doorTopY, _doorY - 220.0 * dt);
      door.position = Vector2(_doorBaseX, _doorY);

      // Eshik tepaga chiqib bo‘lgach: yangi kinopka va vazifalar almashadi
      if (!_swapped && _doorY <= _doorTopY) {
        _swapped = true;
        _kinopka = _newButton(99, spawnBtnX);
      }
    }

    // Tug‘ilgan joydagi kinopka: BOMBA
    if (_kinopka != null && !_exploded && _steppedOn(spawnBtnX)) {
      _kinopka!.removeFromParent();
      _kinopka = null;
      _explodeAt(spawnBtnX);
    }

    // TUZATILDI: eshik har doim oxirigacha pastga tushadi
    // (avval _doorReached bo‘lsa, havoda qotib qolishi mumkin edi)
    if (_doorLowered && _doorY < _doorRestY) {
      _doorY = min(_doorRestY, _doorY + 260.0 * dt);
      door.position = Vector2(door.position.x, _doorY);
    }

    if (!_finalWallSpawned &&
        _doorLowered &&
        !_exploded &&
        pl.vy < -50.0 &&
        cx >= _btnX - _finalWallTriggerDist &&
        cx <= _btnX + _finalWallTriggerDist &&
        pl.position.y + pl.size.y < game.groundY - 10.0) {
      _finalWallSpawned = true;
      _finalWallTimer = _finalWallLife;
      _finalWall.visible = true;
      _finalWall.position.y = game.groundY - _finalWallH;
    }

    // Final devor tekshiruvi faqat devor ko‘rinib turganda
    if (_finalWallSpawned && _finalWall.visible) {
      _finalWallTimer -= dt;

      final double fwLeft = _finalWall.position.x;
      final double fwRight = fwLeft + _finalWall.size.x;
      final double fwTop = _finalWall.position.y;
      final double fwBottom = fwTop + _finalWall.size.y;

      final double pLeft = pl.position.x;
      final double pRight = pl.position.x + pl.size.x;
      final double pTop = pl.position.y;
      final double pBottom = pl.position.y + pl.size.y;

      final bool overlapX = pRight > fwLeft + 2.0 && pLeft < fwRight - 2.0;
      final bool overlapY = pBottom > fwTop + 2.0 && pTop < fwBottom - 2.0;

      if (overlapX && overlapY) {
        _die('Katta devorga urildingiz!');
        return;
      }

      if (_finalWallTimer <= 0.0) {
        _finalWall.visible = false;
      }
    }

    // Eshik triggeri joriy eshik pozitsiyasiga qarab ishlaydi
    final double currentDoorX = door.position.x;
    if (!_doorReached &&
        _doorLowered &&
        !_finalWall.visible &&
        cx >= currentDoorX - _trapDoorTriggerDist &&
        cx <= currentDoorX + 80.0) {
      _doorReached = true;
      _doorSliding = true;
      _doorSlideProgress = 0.0;
      _doorBaseX = door.position.x;
      _doorFinalX = _doorBaseX + _doorSlideDistance;
    }

    // Eshik o‘ngga surilishi
    if (_doorSliding) {
      _doorSlideProgress = min(
        1.0,
        _doorSlideProgress + dt * _doorSlideSpeed / _doorSlideDistance,
      );
      final double newX = _doorBaseX + _doorSlideDistance * _doorSlideProgress;
      door.position = Vector2(newX, _doorY);

      if (_doorSlideProgress >= 1.0 && !_trapKinopkaShown) {
        _showTrapKinopka();
      }

      if (_doorSlideProgress >= 1.0) {
        _doorSliding = false;
        door.position = Vector2(_doorFinalX, _doorY);
      }
    }

    // Trap kinopka bosilishi
    if (_trapKinopka != null && !_trapTriggered && !_trapKinopka!.pressed) {
      final Rect tkRect = Rect.fromLTWH(
        _trapKinopkaX - _trapKinopkaW / 2.0,
        game.groundY - _trapKinopkaH,
        _trapKinopkaW,
        _trapKinopkaH,
      );
      final Rect pRect = Rect.fromLTWH(
        pl.position.x + 4.0,
        pl.position.y + 4.0,
        pl.size.x - 8.0,
        pl.size.y - 8.0,
      );
      if (pl.grounded && pRect.overlaps(tkRect)) {
        _trapTriggered = true;
        _trapKinopka!.pressed = true;
        _trapExplodeTimer = _trapExplodeDelay;
      }
    }

    if (pl.position.y > 760.0) {
      _die('Chuqurga tushdingiz!');
      return;
    }
  }
}

class ButtonComponent extends PositionComponent {
  bool visible = true;
  final bool showBody;
  double _explodeT = -1.0;
  final List<_Spark> _sparks = [];
  final Random _rng = Random();

  ButtonComponent({
    required Vector2 position,
    required Vector2 size,
    this.showBody = true,
  }) : super(position: position, size: size);

  void spawnExplosion() {
    _explodeT = 0.25;
    _sparks.clear();
    for (int i = 0; i < 30; i++) {
      final double ang = _rng.nextDouble() * pi * 2.0;
      final double spd = 120.0 + _rng.nextDouble() * 300.0;
      _sparks.add(
        _Spark(
          x: size.x / 2.0,
          y: size.y / 2.0,
          vx: cos(ang) * spd,
          vy: sin(ang) * spd - 100.0,
          size: 4.0 + _rng.nextDouble() * 7.0,
          color: i % 3 == 0
              ? const Color(0xFFF97316)
              : (i % 3 == 1
                  ? const Color(0xFFFACC15)
                  : const Color(0xFFDC2626)),
          life: 0.25 + _rng.nextDouble() * 0.15,
        ),
      );
    }
  }

  void resetExplosion() {
    _explodeT = -1.0;
    _sparks.clear();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_explodeT > 0.0) {
      _explodeT -= dt;
    }
    for (final _Spark s in List<_Spark>.from(_sparks)) {
      s.vy += 720.0 * dt;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.life -= dt;
      if (s.life <= 0.0) _sparks.remove(s);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!visible) return;

    if (showBody && _explodeT <= 0.0) {
      final double w = size.x;
      final double h = size.y;

      canvas.drawRect(
        Rect.fromLTWH(0.0, h * 0.55, w, h * 0.45),
        Paint()..color = const Color(0xFF09090B),
      );
      canvas.drawRect(
        Rect.fromLTWH(w * 0.18, h * 0.15, w * 0.64, h * 0.55),
        Paint()..color = const Color(0xFF09090B),
      );
      canvas.drawRect(
        Rect.fromLTWH(w * 0.25, h * 0.22, w * 0.50, h * 0.22),
        Paint()..color = const Color(0xFFDC2626),
      );
      canvas.drawRect(
        Rect.fromLTWH(w * 0.28, h * 0.25, w * 0.44, h * 0.08),
        Paint()..color = const Color(0xFFEF4444),
      );
    }

    for (final _Spark s in _sparks) {
      final double a = s.life.clamp(0.0, 1.0).toDouble();
      canvas.drawRect(
        Rect.fromLTWH(s.x, s.y, s.size, s.size),
        Paint()..color = s.color.withAlpha((a * 255).round()),
      );
    }

    if (_explodeT > 0.0) {
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: 'BOOM!',
          style: TextStyle(
            color: Color.fromRGBO(
              220,
              38,
              38,
              _explodeT.clamp(0.0, 1.0).toDouble(),
            ),
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(size.x / 2.0 - tp.width / 2.0, -tp.height - 6.0));
    }
  }
}

class _Spark {
  double x, y, vx, vy, size, life;
  Color color;
  _Spark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.life,
  });
}