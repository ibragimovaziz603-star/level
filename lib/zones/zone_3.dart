import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../main.dart';

/// ZONA 3 — ASABBUZAR YO'LAK
///
/// Yo'lda 6 ta tuzoq bor (hammasi o'tib bo'ladigan, lekin bilmasdan yursangiz o'lasiz):
///  1. Soxta zamin   — bir bo'lak yer ustiga chiqsangiz tushib ketadi (ustidan sakrab o'ting)
///  2. Tosh yomg'iri — osmondan jahldor toshlar tushadi (to'xtab kuting)
///  3. Teskari chiziq — bir chiziqdan o'tsangiz 2.5s tugmalar teskari bo'ladi (kutib turing)
///  4. Qochuvchi yer — chuqurdan sakrasangiz, narigi tomon yer qochadi (chetidan sakrang)
///  5. Troll qutilar — tezlik / teskari / qotish / katapulta / portlash
///  6. Qochuvchi eshik — yaqinlashsangiz tepaga uchib ketadi, keyin qaytib tushadi
class Zone3Controller {
  final DevilPixelGame game;
  Zone3Controller(this.game);

  // ---- joylashuv (x koordinatalari) ----
  static const double _fakeX = 340;
  static const double _fakeW = 80;
  static const double _pitX = 760;
  static const double _pitW = 70;
  static const double _slideBy = 40;
  static const double _doorX = 1080;
  static const List<double> _stoneXs = [540, 640];
  static const List<double> _boxXs = [880, 940];

  late FloorBlock _fake;
  late FloorBlock _slideBlock;
  final List<FallingStone> _stones = [];
  final List<MysteryBox> _boxes = [];
  final Random _rng = Random();

  // ---- holatlar ----
  bool _fakeTripped = false;
  bool _fakeFell = false;
  double _fakeTimer = 0;

  bool _stoneWarned = false;

  bool _revDone = false;
  bool _revActive = false;
  double _revTimer = 0;

  bool _slid = false;
  bool _sliding = false;

  // 0 = kutyapti, 1 = uchib ketdi, 2 = tushyapti, 3 = tayyor
  int _doorPhase = 0;
  double _doorT = 0;

  int deaths = 0;
  String _cause = '';

  bool get canFinish => _doorPhase == 3;

  void load() {
    final theme = game.floorTheme;

    FloorBlock mk(double x, double w) {
      final b = FloorBlock(
        baseX: x,
        baseY: game.groundY,
        baseWidth: w,
        height: 700,
        showSteps: false,
        theme: theme,
      );
      game.blocks.add(b);
      game.add(b);
      return b;
    }

    mk(0, _fakeX);
    _fake = mk(_fakeX, _fakeW);
    mk(_fakeX + _fakeW, _pitX - (_fakeX + _fakeW));
    _slideBlock = mk(_pitX + _pitW, 2400 - (_pitX + _pitW));

    for (final sx in _stoneXs) {
      final s = FallingStone(homeX: sx, landTop: game.groundY - 44);
      _stones.add(s);
      game.add(s);
    }

    _spawnBoxes();

    game.finishDoor = FinishDoorComponent(
      position: Vector2(_doorX, game.groundY - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);
  }

  void _spawnBoxes() {
    for (final b in _boxes) {
      if (b.isMounted) b.removeFromParent();
    }
    _boxes.clear();
    for (final x in _boxXs) {
      final b = MysteryBox(position: Vector2(x, game.groundY - 36));
      _boxes.add(b);
      game.add(b);
    }
  }

  void reset() {
    deaths++;
    for (final b in game.blocks) {
      b.restoreGeometry();
    }
    _fakeTripped = false;
    _fakeFell = false;
    _fakeTimer = 0;
    _stoneWarned = false;
    _revDone = false;
    _revActive = false;
    _revTimer = 0;
    _slid = false;
    _sliding = false;
    for (final s in _stones) {
      s.resetStone();
    }
    _spawnBoxes();
    _doorPhase = 0;
    _doorT = 0;
    game.finishDoor.position = Vector2(_doorX, game.groundY - 76);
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
      'Sabr — baxt kaliti (yoki emas).',
    ];
    final c = _cause.isEmpty ? 'Yiqildingiz!' : _cause;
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
    final right = pl.position.x + pl.size.x;
    final pRect = Rect.fromLTWH(pl.position.x + 6, pl.position.y + 4, pl.size.x - 12, pl.size.y - 4);

    // ---------- 1. Soxta zamin ----------
    if (!_fakeTripped && pl.grounded && cx >= _fakeX + 2 && cx <= _fakeX + _fakeW) {
      _fakeTripped = true;
      _fakeTimer = 0.12;
    }
    if (_fakeTripped && !_fakeFell) {
      _fakeTimer -= dt;
      if (_fakeTimer <= 0) {
        _fakeFell = true;
        _fake.triggerFallAnim();
        game.onBanner?.call('Soxta zamin! Yer yo\'qoldi!');
      }
    }

    // ---------- 2. Tosh yomg'iri ----------
    for (final s in _stones) {
      if (s.state == 0 && right >= s.homeX - 100 && pl.position.x <= s.homeX + 40) {
        s.drop();
        if (!_stoneWarned) {
          _stoneWarned = true;
          game.onBanner?.call('Tepaga qarang!');
        }
      }
      if (s.deadly && pRect.overlaps(s.hitRect)) {
        _die('Tosh bosdi!');
        return;
      }
    }

    // ---------- 3. Teskari chiziq ----------
    if (!_revDone && cx >= 700) {
      _revDone = true;
      _revActive = true;
      _revTimer = 2.5;
      game.reversed = true;
      game.onBanner?.call('Teskari chiziq! 2.5s tugmalar teskari...');
    }
    if (_revActive) {
      _revTimer -= dt;
      if (_revTimer <= 0) {
        _revActive = false;
        game.reversed = false;
        game.onBanner?.call('Boshqaruv tuzaldi... hozircha.');
      }
    }

    // ---------- 4. Qochuvchi yer ----------
    if (!_slid && !pl.grounded && cx >= _pitX + 5 && cx <= _pitX + _pitW + 20) {
      _slid = true;
      _sliding = true;
      game.onBanner?.call('Yer qochmoqda!');
    }
    if (_sliding) {
      _slideBlock.position.x += 260 * dt;
      final lim = _slideBlock.baseX + _slideBy;
      if (_slideBlock.position.x >= lim) {
        _slideBlock.position.x = lim;
        _sliding = false;
      }
    }

    // ---------- 5. Troll qutilar ----------
    for (final b in List<MysteryBox>.from(_boxes)) {
      if (b.opened) continue;
      if (pRect.overlaps(Rect.fromLTWH(b.position.x, b.position.y, b.size.x, b.size.y))) {
        b.opened = true;
        b.removeFromParent();
        if (_boxEffect()) return;
      }
    }

    // ---------- 6. Qochuvchi eshik ----------
    final door = game.finishDoor;
    if (_doorPhase == 0 && right >= _doorX - 150) {
      _doorPhase = 1;
      _doorT = 1.4;
      game.onBanner?.call('Eshik qochib ketdi!');
    }
    if (_doorPhase == 1) {
      final top = game.groundY - 76 - 150;
      final k = min(1.0, dt * 9);
      door.position.y += (top - door.position.y) * k;
      _doorT -= dt;
      if (_doorT <= 0) _doorPhase = 2;
    } else if (_doorPhase == 2) {
      door.position.y += 300 * dt;
      if (door.position.y >= game.groundY - 76) {
        door.position.y = game.groundY - 76;
        _doorPhase = 3;
        game.onBanner?.call('Eshik qaytib tushdi. Endi kiring!');
      }
    }
  }

  /// true qaytarsa — o'yinchi o'ldi
  bool _boxEffect() {
    switch (_rng.nextInt(5)) {
      case 0:
        game.speedMult = 1.6;
        game.onBanner?.call('Sovg\'a! Tezlik oshdi... ehtiyot bo\'ling!');
        Future.delayed(const Duration(seconds: 3), () => game.speedMult = 1.0);
        return false;
      case 1:
        game.reverse4s();
        return false;
      case 2:
        game.freeze2s();
        return false;
      case 3:
        game.player.vy = -620;
        game.player.grounded = false;
        game.onBanner?.call('KATAPULTA!');
        return false;
      default:
        _die('Qutidan portlash chiqdi!');
        return true;
    }
  }
}

/// Osmondan tushadigan jahldor tosh.
class FallingStone extends PositionComponent {
  final double homeX;
  final double landTop;

  // 0 = kutyapti, 1 = tushyapti, 2 = sinyapti, 3 = yo'q
  int state = 0;
  double vy = 0;
  double timer = 0;

  static const double _startY = -170;

  FallingStone({required this.homeX, required this.landTop})
      : super(position: Vector2(homeX, _startY), size: Vector2(44, 44), priority: 20);

  bool get deadly => state == 1;

  Rect get hitRect => Rect.fromLTWH(position.x + 3, position.y + 3, size.x - 6, size.y - 6);

  void resetStone() {
    state = 0;
    vy = 0;
    timer = 0;
    position.setValues(homeX, _startY);
  }

  void drop() {
    if (state != 0) return;
    state = 1;
    vy = 240;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (state == 1) {
      vy += 1800 * dt;
      position.y += vy * dt;
      if (position.y >= landTop) {
        position.y = landTop;
        state = 2;
        timer = 0.45;
      }
    } else if (state == 2) {
      timer -= dt;
      if (timer <= 0) state = 3;
    }
  }

  @override
  void render(Canvas canvas) {
    if (state == 0 || state == 3) return;
    final a = state == 2 ? (timer / 0.45).clamp(0.0, 1.0) : 1.0;

    Paint pt(Color c) => Paint()..color = c.withValues(alpha: a);
    void r(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), pt(c));

    const outline = Color(0xFF18181B);
    const body = Color(0xFF9CA3AF);
    const light = Color(0xFFD1D5DB);
    const dark = Color(0xFF6B7280);
    const red = Color(0xFFDC2626);

    r(0, 0, 44, 44, outline);
    r(3, 3, 38, 38, body);
    r(3, 3, 38, 5, light);
    r(3, 3, 5, 38, light);
    r(3, 36, 38, 5, dark);
    r(36, 3, 5, 38, dark);

    // jahldor ko'zlar
    r(9, 17, 10, 8, Colors.white);
    r(25, 17, 10, 8, Colors.white);
    r(14, 20, 5, 5, red);
    r(25, 20, 5, 5, red);
    // qoshlar (o'rtaga qarab pastga)
    r(8, 11, 6, 3, outline);
    r(13, 13, 6, 3, outline);
    r(30, 11, 6, 3, outline);
    r(25, 13, 6, 3, outline);
    // tishli og'iz
    r(10, 29, 24, 7, outline);
    r(12, 29, 4, 3, Colors.white);
    r(19, 29, 4, 3, Colors.white);
    r(26, 29, 4, 3, Colors.white);

    if (state == 2) {
      // sinish chiziqlari
      r(21, 3, 2, 10, outline);
      r(17, 12, 6, 2, outline);
      r(23, 36, 2, 5, outline);
    }
  }
}