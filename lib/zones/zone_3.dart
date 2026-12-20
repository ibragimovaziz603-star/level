import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../main.dart';

/// ZONA 3 — QORA ASOSLI QIZIL BOBA (yerga sal botgan) + YER TUSHISHI + DEVOR + ESHIK + KINOPKA
class Zone3Controller {
  final DevilPixelGame game;
  Zone3Controller(this.game);

  static const double _doorX = 1120;
  static const double _doorRestY = 445 - 76;
  static const double _doorTopY = 45;

  // Boba (4 burchakli, qora asos + qizil tugma — yerga sal botgan)
  static const double _btnX = 300;
  static const double _btnY = 445;
  static const double _btnW = 26;
  static const double _btnH = 18;

  // Yer tushishi
  static const double _pitStartX = 560;
  static const double _pitW = 90;

  // Devor
  static const double _wallX = _pitStartX + _pitW;
  static const double _wallW = 50;
  static const double _wallH = 140;

  // Kinopka (yerga sal kirib turadi, kichikroq)
  static const double _kinopkaX = 110;
  static const double _kinopkaW = 38;
  static const double _kinopkaH = 22;

  late FloorBlock _floorLeft;
  late FloorBlock _pitFloor;
  late FloorBlock _floorRight;
  late FloorBlock _wall;
  late ButtonComponent _btn;
  late KinopkaComponent _kinopka;
  double _doorY = _doorRestY;

  bool _btnActive = false;
  bool _exploded = false;
  double _explodeTimer = 0;

  bool _pitDropped = false;
  bool _wallSpawned = false;
  double _wallTimer = 0;
  bool _fallingFromWall = false;

  bool _doorRaised = false;
  bool _doorLowered = false;

  int deaths = 0;
  String _cause = '';

  bool get canFinish => _doorLowered && _doorY >= _doorRestY - 5;

  void load() {
    final theme = game.floorTheme;

    FloorBlock mk(double x, double w, {double height = 700}) {
      final b = FloorBlock(
        baseX: x,
        baseY: game.groundY,
        baseWidth: w,
        height: height,
        showSteps: false,
        theme: theme,
      );
      game.blocks.add(b);
      game.add(b);
      return b;
    }

    _floorLeft = mk(0, _pitStartX);
    _pitFloor = mk(_pitStartX, _pitW);
    _floorRight = mk(_pitStartX + _pitW, 2400 - (_pitStartX + _pitW));

    _wall = mk(_wallX, _wallW, height: _wallH);
    _wall.position.y = game.groundY - _wallH;
    _wall.visible = false;
    game.z3Wall = _wall;

    // Boba yerga sal botgan: pastki qismi yer ostida (groundY - _btnH * 0.75)
    _btn = ButtonComponent(
      position: Vector2(_btnX - _btnW / 2, _btnY - _btnH * 0.75),
      size: Vector2(_btnW, _btnH),
    );
    _btn.visible = false;
    game.add(_btn);

    // Kinopka ham yerga sal botgan
    _kinopka = KinopkaComponent(
      position: Vector2(_kinopkaX, game.groundY - _kinopkaH * 0.6),
      width: _kinopkaW,
    );
    _kinopka.visible = false;
    _kinopka.collected = false;
    game.add(_kinopka);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(_doorX, _doorRestY),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
    _doorY = _doorRestY;
  }

  void reset() {
    deaths++;
    for (final b in game.blocks) {
      b.restoreGeometry();
    }

    _btnActive = false;
    _exploded = false;
    _explodeTimer = 0;
    _btn.visible = false;
    _btn.resetExplosion();

    _pitDropped = false;
    _wallSpawned = false;
    _wallTimer = 0;
    _fallingFromWall = false;

    _wall.visible = false;
    _wall.position.y = game.groundY - _wallH;

    _doorRaised = false;
    _doorLowered = false;
    _doorY = _doorRestY;
    _kinopka.visible = false;
    _kinopka.collected = false;

    game.finishDoor.position = Vector2(_doorX, _doorY);
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;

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

  void update(double dt) {
    if (game.finished || game.enteringDoor) return;

    final pl = game.player;
    final cx = pl.position.x + pl.size.x * 0.5;

    if (_fallingFromWall) {
      if (pl.position.y > 760) {
        _fallingFromWall = false;
        _die('Devordan yiqildingiz!');
        return;
      }
      if (pl.grounded && pl.position.y >= game.groundY - pl.size.y - 1) {
        _fallingFromWall = false;
        _die('Devordan yiqildingiz!');
        return;
      }
      return;
    }

    if (!_btnActive && cx >= 180) {
      _btnActive = true;
      _btn.visible = true;
      game.onBanner?.call('Yerdan tugmacha chiqdi!');
    }

    // Boba bilan to'qnashuv (faqat ko'rinadigan ustki qismi)
    if (_btnActive && !_exploded) {
      final btnRect = Rect.fromLTWH(
        _btnX - _btnW / 2,
        _btnY - _btnH * 0.75,
        _btnW,
        _btnH * 0.75,
      );
      final pRect = Rect.fromLTWH(
        pl.position.x + 4,
        pl.position.y + 4,
        pl.size.x - 8,
        pl.size.y - 8,
      );
      if (pl.grounded && pRect.overlaps(btnRect)) {
        _exploded = true;
        _explodeTimer = 0.10;
        _btn.spawnExplosion();
        game.onBanner?.call('BOOM! Tug\'ilgan joyingizga qaytdingiz!');
      }
    }

    if (_exploded) {
      _explodeTimer -= dt;
      if (_explodeTimer <= 0) {
        _die('Portlash!');
        return;
      }
    }

    final distToPit = _pitStartX - (pl.position.x + pl.size.x);
    if (!_pitDropped && distToPit <= 5 && distToPit >= -2) {
      _pitDropped = true;
      _pitFloor.fallVy = 15;
      _pitFloor.triggerFallAnim();
      game.onBanner?.call('Yer tushdi! Sakrang!');
    }

    if (_pitDropped && !_wallSpawned && pl.vy < -50 && cx >= _pitStartX - 40) {
      _wallSpawned = true;
      _wall.visible = true;
      _wall.position.y = game.groundY - _wallH;
      _wallTimer = 1.0;
      game.onBanner?.call('Qora devor chiqdi! 1 soniya...');
    }

    if (_wallSpawned && _wall.visible) {
      _wallTimer -= dt;
      if (_wallTimer <= 0) {
        _wall.visible = false;
        game.onBanner?.call('Devor yo\'qoldi! Endi sakrab o\'ting!');
      }
    }

    if (_wall.visible && !_wall.falling) {
      final wallLeft = _wall.position.x;
      final wallRight = _wall.position.x + _wall.size.x;
      final playerRight = pl.position.x + pl.size.x;
      final playerLeft = pl.position.x;
      final wallTop = _wall.position.y;
      final playerBottom = pl.position.y + pl.size.y;

      if (playerRight >= wallLeft - 2 &&
          playerLeft <= wallRight + 2 &&
          playerBottom >= wallTop - 4) {
        _fallingFromWall = true;
        return;
      }
    }

    if (_wall.visible && !_wall.falling && pl.vy < 0) {
      final wallLeft = _wall.position.x;
      final wallRight = _wall.position.x + _wall.size.x;
      final playerRight = pl.position.x + pl.size.x;
      final playerLeft = pl.position.x;

      if (playerRight >= wallLeft && playerLeft <= wallRight) {
        _fallingFromWall = true;
        return;
      }
    }

    if (!_doorRaised && !_doorLowered && cx >= _doorX - 150) {
      _doorRaised = true;
      _kinopka.visible = true;
      game.onBanner?.call('Eshik tepaga ko\'tarildi! Tug\'ilgan joyga qaytib kinopkani bosing!');
    }

    if (_doorRaised && !_doorLowered) {
      _doorY = max(_doorTopY, _doorY - 220 * dt);
      game.finishDoor.position = Vector2(_doorX, _doorY);
    }

    if (_doorRaised && !_doorLowered && _kinopka.visible && !_kinopka.collected) {
      final kinRect = Rect.fromLTWH(
        _kinopkaX,
        game.groundY - _kinopkaH * 0.6,
        _kinopkaW,
        _kinopkaH * 0.6,
      );
      final pRect = Rect.fromLTWH(
        pl.position.x + 4,
        pl.position.y + 4,
        pl.size.x - 8,
        pl.size.y - 8,
      );
      if (pl.grounded && pRect.overlaps(kinRect)) {
        _doorLowered = true;
        _kinopka.collected = true;
        _kinopka.visible = false;
        game.onBanner?.call('Kinopka bosildi! Eshik pastga tushdi!');
      }
    }

    if (_doorLowered) {
      _doorY = min(_doorRestY, _doorY + 260 * dt);
      game.finishDoor.position = Vector2(_doorX, _doorY);
    }

    if (pl.position.y > 760) {
      _die('Chuqurga tushdingiz!');
      return;
    }
  }
}

/// Yerga sal botib turgan 4 burchakli tugmacha (boba) — qora asos + qizil tugma.
class ButtonComponent extends PositionComponent {
  bool visible = true;
  double _explodeT = -1;
  final List<_Spark> _sparks = [];
  final Random _rng = Random();

  ButtonComponent({required Vector2 position, required Vector2 size})
      : super(position: position, size: size);

  void spawnExplosion() {
    _explodeT = 0.25;
    _sparks.clear();
    for (int i = 0; i < 30; i++) {
      final ang = _rng.nextDouble() * pi * 2;
      final spd = 120 + _rng.nextDouble() * 300;
      _sparks.add(
        _Spark(
          x: size.x / 2,
          y: size.y / 2,
          vx: cos(ang) * spd,
          vy: sin(ang) * spd - 100,
          size: 4 + _rng.nextDouble() * 7,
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
    _explodeT = -1;
    _sparks.clear();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_explodeT > 0) {
      _explodeT -= dt;
    }
    for (final s in List<_Spark>.from(_sparks)) {
      s.vy += 720 * dt;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.life -= dt;
      if (s.life <= 0) _sparks.remove(s);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!visible) return;

    if (_explodeT <= 0) {
      final w = size.x;
      final h = size.y;

      // 1) Qora asos (kengroq, pastki qism — yerga botgan)
      canvas.drawRect(
        Rect.fromLTWH(0, h * 0.55, w, h * 0.45),
        Paint()..color = const Color(0xFF09090B),
      );

      // 2) Qora ustun (tugma asosi, torroq)
      canvas.drawRect(
        Rect.fromLTWH(w * 0.18, h * 0.15, w * 0.64, h * 0.55),
        Paint()..color = const Color(0xFF09090B),
      );

      // 3) Qizil tugma (ustki qism)
      canvas.drawRect(
        Rect.fromLTWH(w * 0.25, h * 0.22, w * 0.50, h * 0.22),
        Paint()..color = const Color(0xFFDC2626),
      );

      // 4) Qizil tugma yorqin ustki qismi
      canvas.drawRect(
        Rect.fromLTWH(w * 0.28, h * 0.25, w * 0.44, h * 0.08),
        Paint()..color = const Color(0xFFEF4444),
      );
    }

    for (final s in _sparks) {
      final a = s.life.clamp(0.0, 1.0);
      canvas.drawRect(
        Rect.fromLTWH(s.x, s.y, s.size, s.size),
        Paint()..color = s.color.withAlpha((a * 255).round()),
      );
    }

    if (_explodeT > 0) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'BOOM!',
          style: TextStyle(
            color: Color.fromRGBO(220, 38, 38, _explodeT.clamp(0.0, 1.0)),
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(size.x / 2 - tp.width / 2, -tp.height - 6));
    }
  }
}

/// Kichik, chiroyli qizil kinopka — yerga sal kirib turadi.
class KinopkaComponent extends PositionComponent {
  final double width;
  bool visible = false;
  bool collected = false;

  KinopkaComponent({required Vector2 position, required this.width})
      : super(position: position, size: Vector2(width, 22));

  @override
  void render(Canvas canvas) {
    if (!visible || collected) return;

    final w = size.x;
    final h = size.y;
    final cx = w * 0.5;

    // 1) Kulrang metall asos (pastki oval)
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.72), width: w * 0.96, height: h * 0.36),
      Paint()..color = const Color(0xFF4B5563),
    );

    // 2) Metall asos yorqin ustki qirrasi
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.64), width: w * 0.88, height: h * 0.24),
      Paint()..color = const Color(0xFF9CA3AF),
    );

    // 3) Metall asos ichki soya
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.76), width: w * 0.68, height: h * 0.16),
      Paint()..color = const Color(0xFF374151),
    );

    // 4) Qizil tugma pastki soya
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.56), width: w * 0.72, height: h * 0.24),
      Paint()..color = const Color(0xFF7F1D1D),
    );

    // 5) Qizil tugma tanasi
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.44), width: w * 0.76, height: h * 0.32),
      Paint()..color = const Color(0xFFDC2626),
    );

    // 6) Qizil tugma yorqin ustki qismi
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.32), width: w * 0.64, height: h * 0.20),
      Paint()..color = const Color(0xFFEF4444),
    );

    // 7) Kichkina yorqin refleks
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - w * 0.10, h * 0.28), width: w * 0.28, height: h * 0.08),
      Paint()..color = const Color(0xFFFFA0A0),
    );

    // 8) Kichik yorqin nuqta
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + w * 0.08, h * 0.26), width: w * 0.10, height: h * 0.05),
      Paint()..color = const Color(0xFFFFD1D1),
    );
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