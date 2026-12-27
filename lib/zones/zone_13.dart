import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

// ZONA 13
// 1-qavat: eshik qochadi, katta va kichik sharlar birga keladi, chuqur ochiladi.
// 2-qavat: o'ngdan katta shar, kichik sharlar to'xtovsiz o'ngdan va chapdan.
// 3-qavat: tikan (biroz kechikib), keyin avtomat. O'qdan sakrab, eshikka yetib boring.

// ---------- SOZLAMALAR ----------
const double _g = 200; // 1-qavat poli (shu zonaning o'z koordinatasi)
const double _f2 = _g + 268; // 2-qavat poli
const double _f3 = _g + 445; // 3-qavat poli
const double _ceil1 = _g - 175; // shift balandroq: sakraganda bosh tegmaydi

const double _pitX = 512, _pitW = 72;
const double _shaftX = 962, _shaftW = 70;
const double _holeX = 69, _holeW = 72;
const double _spikeW = 39;

const double _ballR = 38;
const double _speed1 = 150; // chuqur ochilguncha
const double _speed1Open = 100; // chuqur ochilgandan keyin
const double _speed1Safe = 220; // o'yinchi yashiringach
const double _speed2 = 160; // 2-qavat katta shari
const double _bulletSpeed = 520;
const double _fireEvery = 1.5;
const double _deathTime = 1.2; // pixellarga sochilish davomiyligi

const double _smallR = 15; // kichik shar radiusi
const double _smallSpeed = 500; // kichik shar tezligi
const double _smallEvery = 1.4; // har necha sekundda yangi kichik shar
const double _spikeDelay = 0.4; // tikan shuncha kechikib chiqadi

class Zone13Controller extends ZoneBase {
  Zone13Controller(super.game);

  final PositionComponent _stage = PositionComponent();
  final List<(FloorBlock, double)> _heights = []; // blok va asl balandligi
  late FloorBlock _pit, _shaft, _coverL, _coverR, _lid, _wall;
  late FloorBlock _curtain; // 3-qavatni yashirib turadi
  double _revealT = 0;
  double _dying = -1;
  late _Ball _ball, _ball2; // 1- va 2-qavat katta sharlari
  late _Spikes _spikes;
  late _Turret _turret;
  final List<_Bullet> _bullets = [];
  final List<_SmallBall> _small = [];
  double _smallT = _smallEvery, _small2T = 0, _spikeT = 0;
  bool _fromRight = true; // 2-qavatda keyingi kichik shar qayerdan

  bool _spawnNeeded = true;
  bool _trap = false;
  double _trapT = 0;
  bool _ball1On = false, _ball1Done = false;
  bool _pitOpen = false;
  double _depth = 0;
  double _camT = 0;
  double _openT = -1; // 2-qavat yo'li ochilishi
  double _wait2 = 0;
  bool _ball2On = false, _ball2Done = false;
  bool _holeOpen = false;
  bool _spikesOn = false;
  bool _turretOn = false;
  double _fireT = 0;
  bool _reachedL3 = false;

  @override
  bool get canFinish => _reachedL3 && _dying < 0;

  // ================= QURISH =================
  @override
  void load() {
    game.add(_stage);

    RectangleComponent rect(double y, double h, Color c, int priority) =>
        RectangleComponent(
          position: Vector2(-2000, y),
          size: Vector2(5000, h),
          paint: Paint()..color = c,
          priority: priority,
        );
    _stage.add(rect(_g - 2000, 5000, const Color(0xFFE5A50A), -10));
    _stage.add(rect(_g - 2000, _ceil1 - (_g - 2000), const Color(0xFF050505), 0));

    FloorBlock block(double x0, double x1, double y0, double y1) {
      final b = _Solid(
        baseX: x0,
        baseY: y0,
        baseWidth: x1 - x0,
        height: y1 - y0,
      );
      game.blocks.add(b);
      _heights.add((b, y1 - y0));
      _stage.add(b);
      return b;
    }

    // 1- va 2-qavat orasidagi yer
    block(-900, _pitX, _g, _g + 120);
    block(_pitX + _pitW, _shaftX, _g, _g + 120);
    block(_shaftX + _shaftW, 2000, _g, _g + 120);
    _pit = block(_pitX, _pitX + _pitW, _g, _g + 290);
    _shaft = block(_shaftX, _shaftX + _shaftW, _g, _g + 470);
    // 2-qavat devorlari
    block(-900, 49, _g + 120, _f2);
    _coverL = block(49, _pitX, _g + 120, _f2);
    _coverR = block(_pitX + _pitW, 907, _g + 120, _f2);
    block(907, _shaftX, _g + 120, _f2);
    block(_shaftX + _shaftW, 2000, _g + 120, _f2);
    // 2- va 3-qavat orasi
    block(-900, _holeX, _f2, _g + 290);
    _lid = block(_holeX, _holeX + _holeW, _f2, _g + 290);
    block(_holeX + _holeW, _pitX, _f2, _g + 290);
    block(_pitX + _pitW, _shaftX, _f2, _g + 290);
    block(_shaftX + _shaftW, 2000, _f2, _g + 290);
    // 3-qavat
    block(-900, _holeX, _g + 290, _f3);
    block(_shaftX + _shaftW, 2000, _g + 290, _f3);
    block(-900, 2000, _f3, _f3 + 1200);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(900, _g - 76),
      size: Vector2(56, 76),
    )..priority = 1;
    _stage.add(game.finishDoor);

    // eng pastki qavat o'yinchi yetib kelguncha qora bo'lib turadi
    _curtain = _Solid(
      baseX: _holeX,
      baseY: _g + 290,
      baseWidth: _shaftX - _holeX,
      height: _f3 - _g - 290,
    );
    _stage.add(_curtain);

    _wall = _Solid(
      baseX: 935,
      baseY: _g,
      baseWidth: 25,
      height: 0,
    )..priority = 2;
    _wall.visible = false;
    game.z3Wall = _wall;
    _stage.add(_wall);

    _spikes = _Spikes()..priority = 2;
    _stage.add(_spikes);
    _turret = _Turret()..priority = 4;
    _stage.add(_turret);
    _ball = _Ball()..priority = 5;
    _stage.add(_ball);
    _ball2 = _Ball()..priority = 5;
    _stage.add(_ball2);

    game.maxPlayerX = 1000;
  }

  // ================= QAYTA BOSHLASH =================
  @override
  void reset() {
    for (final (b, h) in _heights) {
      b.restoreGeometry();
      b.size.y = h;
    }
    _trap = _ball1On = _ball1Done = _pitOpen = false;
    _holeOpen = false;
    _ball2On = _ball2Done = false;
    _smallT = _smallEvery;
    _small2T = _spikeT = 0;
    _fromRight = true;
    _clearSmall();
    _spikesOn = _turretOn = _reachedL3 = false;
    _trapT = _wait2 = _depth = _camT = _fireT = 0;
    _openT = -1;
    _revealT = 0;
    _dying = -1;
    _curtain.restoreGeometry();
    for (final c in _stage.children.whereType<_Shatter>().toList()) {
      c.removeFromParent();
    }

    _wall.visible = false;
    _wall.position.y = _g;
    _wall.size.y = 0;
    _ball.hide();
    _ball2.hide();
    _spikes.hide();
    _turret.hide();
    _clearBullets();

    game.finishDoor.position = Vector2(900, _g - 76);
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    _spawn();
  }

  void _spawn() {
    final pl = game.player;
    pl.position.setValues(30, _g - pl.size.y);
    pl.vy = 0;
    _spawnNeeded = false;
  }

  void _clearBullets() {
    for (final b in _bullets) {
      b.removeFromParent();
    }
    _bullets.clear();
  }

  // ================= EKRAN =================
  void _camera(double dt) {
    final view = game.size;
    if (view.x <= 0 || view.y <= 0) return;
    final zoom = min(view.x / 1060, view.y / 580);
    final top1 = _g - 215; // boshida: yer biroz pastroqda
    final top2 = max(_g - 20, _f3 - (view.y - 125) / zoom); // pastki qavatlar
    if (_depth > 140) _camT = min(1.0, _camT + dt * 0.9);
    final k = _camT * _camT * (3 - 2 * _camT);
    final top = top1 + (top2 - top1) * k;
    _stage.scale = Vector2.all(zoom);
    _stage.position = Vector2((view.x - 1050 * zoom) / 2, -top * zoom);
  }

  // ================= O'YIN =================
  @override
  void update(double dt) {
    final pl = game.player;
    // o'yinchi ham sahna ichiga olinadi, shunda ekran bilan birga siljiydi
    if (pl.isMounted && pl.parent != _stage) {
      pl.priority = 3;
      pl.parent = _stage;
    }
    _camera(dt);
    if (game.finished || game.enteringDoor) {
      _clearBullets();
      _clearSmall();
      return;
    }
    if (_spawnNeeded) {
      _spawn();
      return;
    }
    if (_dying >= 0) {
      _dying += dt;
      if (_dying >= _deathTime) game.respawnPlayer();
      return;
    }

    // 1-qavat shifti
    if (pl.position.y < _ceil1) {
      pl.position.y = _ceil1;
      if (pl.vy < 0) pl.vy = 0;
    }

    if (!_trap && pl.position.x + pl.size.x >= 870) {
      _trap = true;
      _wall.visible = true;
      game.onBanner?.call('Eshik qochdi!');
    }
    if (_trap) _updateTrap(dt);

    if (!_updateSmall(dt)) return;

    // devor chiqishi bilan katta shar va kichik sharlar birga keladi
    if (_trap && !_ball1Done && !_updateBall1(dt)) return;
    if (_trap && _openT < 0 && pl.position.y + pl.size.y <= _g + 20) {
      _smallT += dt;
      if (_smallT >= _smallEvery) {
        _smallT = 0;
        final leftEdge = -_stage.position.x / _stage.scale.x;
        _addSmall(leftEdge - _smallR, _g, 1);
      }
    }
    if (_pitOpen) _updatePit(dt);
    if (_openT >= 0 && !_updateLevel2(dt)) return;
    if (_holeOpen && !_updateLevel3(dt)) return;
  }

  void _updateTrap(double dt) {
    if (_trapT >= 2.7) return;
    _trapT = min(2.7, _trapT + dt);
    final a = (_trapT / 0.3).clamp(0.0, 1.0).toDouble();
    const wallH = _g - _ceil1; // devor shiftgacha yetadi
    _wall.size.y = wallH * a;
    _wall.position.y = _g - wallH * a;

    final b = ((_trapT - 0.3) / 2.4).clamp(0.0, 1.0).toDouble();
    final down = (_f3 - _g) * b * b * (3 - 2 * b);
    _shaft.position.y = _g + down;
    _shaft.size.y = 470 - down;
    game.finishDoor.position = Vector2(900 + 69 * a, _g - 76 + down);
  }

  /// false qaytsa, o'yinchi o'lgan.
  bool _updateBall1(double dt) {
    if (!_ball1On) {
      _ball1On = true;
      final leftEdge = -_stage.position.x / _stage.scale.x;
      _ball.show(leftEdge - _ballR, _g - 55);
      game.onBanner?.call('Orqaga qarang! Shar kelyapti!');
    }
    final speed = !_pitOpen ? _speed1 : (_inPit() ? _speed1Safe : _speed1Open);
    _ball.roll(speed * dt);

    if (!_pitOpen && _ball.position.x >= 260) {
      _pitOpen = true;
      _dust(_pitX + _pitW / 2, _g);
      game.onBanner?.call('Yer ochilyapti! Ichiga tushing!');
    }
    if (_ballHits(_ball)) return false;
    if (_ball.position.x + _ballR >= 935) {
      _ball1Done = true;
      _dust(_ball.position.x, _ball.position.y);
      _ball.hide();
    }
    return true;
  }

  bool _inPit() {
    final pl = game.player;
    final cx = pl.position.x + pl.size.x / 2;
    return cx > _pitX && cx < _pitX + _pitW && pl.position.y + pl.size.y > _g + 20;
  }

  /// O'yinchi teshik chetida "osilib" qolmasligi uchun ichiga tushiradi.
  void _dropInto(double x0, double w, double floorY) {
    final pl = game.player;
    final cx = pl.position.x + pl.size.x / 2;
    final bottom = pl.position.y + pl.size.y;
    if (cx > x0 && cx < x0 + w && bottom >= floorY - 0.5 && bottom <= floorY + 3) {
      pl.position.x = pl.position.x.clamp(x0 + 0.5, x0 + w - pl.size.x - 0.5);
      pl.position.y = floorY + 4 - pl.size.y;
      pl.grounded = false;
    }
  }

  void _movePit(double depth) {
    _depth = depth;
    _pit.position.y = _g + depth;
    _pit.size.y = 290 - depth;
  }

  void _updatePit(double dt) {
    final pl = game.player;
    if (_depth < 90) {
      // yer animatsiya bilan ochiladi
      _movePit(min(90.0, _depth + 260 * dt));
      _dropInto(_pitX, _pitW, _g);
      return;
    }
    if (_openT < 0) _dropInto(_pitX, _pitW, _g);

    final full = _f2 - _g;
    if (_depth < full && pl.grounded && _inPit()) {
      final bottom = pl.position.y + pl.size.y;
      if ((bottom - _pit.position.y).abs() < 2) {
        _movePit(min(full, _depth + 90 * dt));
        pl.position.y = _pit.position.y - pl.size.y;
        if (_depth >= full) {
          _openT = 0;
          _dust(_pitX, _f2);
          _dust(_pitX + _pitW, _f2);
          game.onBanner?.call('Yo\'l ochilyapti!');
        }
      }
    }
  }

  bool _updateLevel2(double dt) {
    final pl = game.player;

    if (_openT < 1) {
      _openT = min(1.0, _openT + dt / 0.8);
      final p = _openT * _openT * (3 - 2 * _openT);
      _coverL.size.x = (_pitX - 49) * (1 - p);
      _coverR.position.x = _pitX + _pitW + (907 - _pitX - _pitW) * p;
      _coverR.size.x = (907 - _pitX - _pitW) * (1 - p);
      return true;
    }

    // o'yinchi tushishi bilan o'ngdan katta shar
    if (!_ball2Done) {
      _wait2 += dt;
      if (_wait2 >= 0.4) {
        if (!_ball2On) {
          _ball2On = true;
          _ball2.show(907 - _ballR, _f2 - 55);
          _dust(907, _f2 - 55);
          game.onBanner?.call('O\'ngdan shar! Chapga qoching!');
        }
        _ball2.roll(-_speed2 * dt);
        if (_ballHits(_ball2)) return false;
        if (_ball2.position.x - _ballR <= 49) {
          _ball2Done = true;
          _dust(_ball2.position.x, _ball2.position.y);
          _ball2.hide();
        }
      }
    }

    // kichik sharlar to'xtovsiz: navbat bilan o'ngdan va chapdan
    if (pl.position.y + pl.size.y <= _f2 + 8) {
      _small2T += dt;
      if (_small2T >= _smallEvery) {
        _small2T = 0;
        // o'yinchi chap devor yonida bo'lsa, ustiga chiqib qolmasin
        final fromRight = _fromRight || pl.position.x < 300;
        _fromRight = !fromRight;
        final x = fromRight ? 907 - _smallR : 49 + _smallR;
        _addSmall(x, _f2, fromRight ? -1 : 1);
        _dust(x, _f2 - _smallR);
      }
    }

    final cx = pl.position.x + pl.size.x / 2;
    final onFloor2 = (pl.position.y + pl.size.y - _f2).abs() < 2;
    if (!_holeOpen && _ball2On && onFloor2 && cx < 230) {
      _holeOpen = true;
      _lid.triggerFallAnim();
      _dust(_holeX + _holeW, _f3);
      _dust(_holeX + _holeW / 2, _f2);
      game.onBanner?.call('Yer ochildi!');
    }
    return true;
  }

  bool _updateLevel3(double dt) {
    final pl = game.player;
    final bottom = pl.position.y + pl.size.y;
    final left = pl.position.x + 6;

    // pastki qavat chapdan o'ngga animatsiya bilan ochiladi
    if (_revealT < 1) {
      _revealT = min(1.0, _revealT + dt / 0.8);
      final p = 1 - pow(1 - _revealT, 2).toDouble();
      _curtain.position.x = _holeX + (_shaftX - _holeX) * p;
      _curtain.size.x = (_shaftX - _holeX) * (1 - p);
    }

    if (!_reachedL3 && !_spikesOn) _dropInto(_holeX, _holeW, _f2);

    // tushayotganda pastdan tikan chiqadi
    if (!_spikesOn && !_turretOn && bottom > _f2 + 8) {
      if (_spikeT == 0) game.onBanner?.call('Tikan! O\'ngga qoching!');
      _spikeT += dt;
      if (_spikeT >= _spikeDelay) {
        _spikesOn = true;
        _spikes.rise();
      }
    }
    if (_spikesOn && left < _holeX + _spikeW && bottom > _f3 - 16) {
      _die('Tikanga tushdingiz!');
      return false;
    }

    if (bottom > _f3 - 3) _reachedL3 = true;

    // tikandan o'tishi bilan uning o'rniga avtomat chiqadi
    if (!_turretOn && _spikesOn && _reachedL3 && left > _holeX + _spikeW + 40) {
      _turretOn = true;
      _spikesOn = false;
      _spikes.sink();
      _turret.rise();
      _fireT = _fireEvery; // yig'ilib bo'lishi bilan darrov otadi
      _dust(_holeX + 30, _f3);
      game.onBanner?.call('Avtomat! O\'qdan sakrang!');
    }

    if (_turretOn && _turret.ready) {
      _fireT += dt;
      if (_fireT >= _fireEvery) {
        _fireT = 0;
        _turret.kick();
        final bullet = _Bullet(_turret.muzzle)..priority = 4;
        _bullets.add(bullet);
        _stage.add(bullet);
      }
    }

    for (final b in List<_Bullet>.from(_bullets)) {
      b.position.x += _bulletSpeed * dt;
      final hit = b.position.x + b.size.x > pl.position.x + 6 &&
          b.position.x < pl.position.x + pl.size.x - 6 &&
          b.position.y + b.size.y > pl.position.y + 6 &&
          b.position.y < bottom - 2;
      if (hit) {
        _die('O\'q tegdi!');
        return false;
      }
      if (b.position.x > _shaftX + _shaftW) {
        b.removeFromParent();
        _bullets.remove(b);
      }
    }
    return true;
  }

  void _addSmall(double x, double floorY, int dir) {
    final b = _SmallBall(x, floorY - _smallR, dir)..priority = 5;
    _small.add(b);
    _stage.add(b);
  }

  void _clearSmall() {
    for (final b in _small) {
      b.removeFromParent();
    }
    _small.clear();
  }

  /// Kichik sharlarni yurgizadi. false qaytsa, o'yinchi o'lgan.
  bool _updateSmall(double dt) {
    final pl = game.player;
    for (final b in List<_SmallBall>.from(_small)) {
      b.roll(b.dir * _smallSpeed * dt);

      final c = b.position;
      final nx = c.x.clamp(pl.position.x + 6, pl.position.x + pl.size.x - 6);
      final ny = c.y.clamp(pl.position.y + 6, pl.position.y + pl.size.y - 2);
      final dx = c.x - nx, dy = c.y - ny;
      if (dx * dx + dy * dy < _smallR * _smallR * 0.7) {
        _die('Kichik shar urdi!');
        return false;
      }

      // devorga yetganda yo'qoladi
      final onFloor1 = c.y < _g;
      final gone = onFloor1
          ? c.x >= 935 - _smallR
          : (b.dir < 0 ? c.x <= 49 + _smallR : c.x >= 907 - _smallR);
      if (gone) {
        b.removeFromParent();
        _small.remove(b);
        _dust(c.x, c.y);
      }
    }
    return true;
  }

  bool _ballHits(_Ball ball) {
    if (!ball.ready) return false;
    final pl = game.player;
    final c = ball.position;
    final nx = c.x.clamp(pl.position.x + 5, pl.position.x + pl.size.x - 5);
    final ny = c.y.clamp(pl.position.y + 6, pl.position.y + pl.size.y);
    final dx = c.x - nx, dy = c.y - ny;
    if (dx * dx + dy * dy >= _ballR * _ballR * 0.74) return false;
    _die('Shar sizni urdi!');
    return true;
  }

  /// O'yinchi pixellarga sochiladi, keyin zona boshidan boshlanadi.
  void _die(String message) {
    if (_dying >= 0) return;
    _dying = 0;
    game.onBanner?.call(message);
    final pl = game.player;
    _stage.add(_Shatter(pl)..priority = 7); // avval rasmini oladi
    pl.opacity = 0;
    game.frozen = true;
  }

  void _dust(double x, double y) => _stage.add(_Dust(x, y)..priority = 6);
}

// =====================================================================
//  CHIZILADIGAN QISMLAR
// =====================================================================

final Paint _paint = Paint()..isAntiAlias = false;

void _px(Canvas c, double x, double y, double w, double h, Color color) {
  _paint.color = color;
  c.drawRect(Rect.fromLTWH(x, y, w, h), _paint);
}

/// Choksiz qora blok: chetlari biroz ustma-ust chiziladi,
/// shunda bloklar orasida sariq chiziq qolmaydi.
class _Solid extends FloorBlock {
  _Solid({
    required super.baseX,
    required super.baseY,
    required super.baseWidth,
    required super.height,
  }) : super(showSteps: false);

  @override
  void render(Canvas canvas) {
    if (!visible || size.x <= 0.5 || size.y <= 0.5 || alpha <= 0) return;
    _px(canvas, -1, -1, size.x + 2, size.y + 2,
        const Color(0xFF050505).withAlpha((alpha.clamp(0.0, 1.0) * 255).round()));
  }
}

/// O'yinchi rasmi mayda bo'laklarga bo'linib sochiladi.
class _Shatter extends PositionComponent {
  static const double _res = 4, _cell = 3.6;

  ui.Image? _image;
  final List<(Rect, Vector2, Vector2)> _bits = [];
  late final double _floor;
  double _life = _deathTime;

  _Shatter(PositionComponent hero) {
    final w = hero.size.x, h = hero.size.y;
    _floor = hero.position.y + h;
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(_res);
      hero.render(canvas);
      _image = recorder
          .endRecording()
          .toImageSync((w * _res).ceil(), (h * _res).ceil());
    } catch (_) {
      _image = null; // rasm olinmasa, rangli kvadratchalar uchadi
    }
    final rnd = Random();
    for (var y = 0.0; y < h; y += _cell) {
      for (var x = 0.0; x < w; x += _cell) {
        _bits.add((
          Rect.fromLTWH(x * _res, y * _res, _cell * _res, _cell * _res),
          Vector2(hero.position.x + x, hero.position.y + y),
          Vector2(
            (x - w / 2) * 7 + (rnd.nextDouble() - 0.5) * 90,
            (y - h / 2) * 3 - 90 - rnd.nextDouble() * 140,
          ),
        ));
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _life -= dt;
    for (final (_, p, v) in _bits) {
      v.y += 620 * dt;
      p.add(v * dt);
      // parchalar yerga urilib sakraydi
      if (v.y > 0 && p.y > _floor - _cell) {
        p.y = _floor - _cell;
        v.y *= -0.35;
        v.x *= 0.7;
      }
    }
    if (_life <= 0) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final a = (_life / 0.4).clamp(0.0, 1.0).toDouble();
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none
      ..color = Color.fromRGBO(255, 255, 255, a);
    final image = _image;
    for (final (src, p, _) in _bits) {
      final dst = Rect.fromLTWH(p.x, p.y, _cell + 0.3, _cell + 0.3);
      if (image != null) {
        canvas.drawImageRect(image, src, dst, paint);
      } else {
        _px(canvas, p.x, p.y, _cell, _cell, Color.fromRGBO(153, 27, 27, a));
      }
    }
  }

  @override
  void onRemove() {
    _image?.dispose();
    _image = null;
    super.onRemove();
  }
}

/// Dumaloq piksel shar. Rasm burilmaydi (shuning uchun chetlari buzilmaydi),
/// faqat ichidagi nuqtalar aylanadi.
class _Ball extends PositionComponent {
  static const int _n = 19;
  static const double _cell = _ballR * 2 / _n;

  bool _on = false;
  double _spin = 0, _bob = 0, _baseY = 0, _grow = 0;

  _Ball() : super(size: Vector2.all(_ballR * 2), anchor: Anchor.center);

  bool get ready => _on && _grow >= 1;

  void show(double x, double y) {
    position.setValues(x, y);
    _baseY = y;
    _on = true;
    _grow = 0;
  }

  void hide() => _on = false;

  void roll(double dist) {
    position.x += dist;
    _spin += dist / _ballR;
    _bob += dist.abs() * 0.05;
    position.y = _baseY + sin(_bob) * 3;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_on && _grow < 1) _grow = min(1.0, _grow + dt * 5);
  }

  @override
  void render(Canvas canvas) {
    if (!_on) return;
    canvas.save();
    canvas.translate(_ballR, _ballR);
    canvas.scale(_grow);
    _drawBall(canvas, _spin);
    canvas.restore();
  }
}

/// Shar chizmasi: markazi (0, 0), radiusi _ballR.
void _drawBall(Canvas canvas, double spin) {
  const n = _Ball._n;
  const cellSize = _Ball._cell;
  const r = n / 2;
  void cell(int x, int y, Color c) =>
      _px(canvas, x * cellSize - _ballR, y * cellSize - _ballR, cellSize + 0.4, cellSize + 0.4, c);

  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final dx = x + 0.5 - r, dy = y + 0.5 - r;
      final d = sqrt(dx * dx + dy * dy);
      if (d > r) continue;
      var color = const Color(0xFF26262C);
      if (d > r - 1.4) {
        color = const Color(0xFF000000);
      } else if (dx + dy > 4.5) {
        color = const Color(0xFF17171B);
      } else if (dx + dy < -6 && d > r - 3.4) {
        color = const Color(0xFF6E6E7A);
      }
      cell(x, y, color);
    }
  }
  // aylanayotgani ko'rinadigan nuqtalar
  for (var i = 0; i < 4; i++) {
    final a = spin + i * pi / 2;
    cell((r + cos(a) * 5 - 0.5).round(), (r + sin(a) * 5 - 0.5).round(),
        const Color(0xFF8A8A96));
  }
  for (var y = 8; y <= 10; y++) {
    for (var x = 8; x <= 10; x++) {
      cell(x, y, const Color(0xFFE5E7EB));
    }
  }
}

/// Kichik va tez shar: ustidan sakrab o'tiladi.
class _SmallBall extends PositionComponent {
  final int dir; // -1 chapga, 1 o'ngga
  double _spin = 0;

  _SmallBall(double x, double y, this.dir)
      : super(
          position: Vector2(x, y),
          size: Vector2.all(_smallR * 2),
          anchor: Anchor.center,
        );

  void roll(double dist) {
    position.x += dist;
    _spin += dist / _smallR;
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    canvas.translate(_smallR, _smallR);
    canvas.scale(_smallR / _ballR); // katta sharning aynan kichraytirilgani
    _drawBall(canvas, _spin);
    canvas.restore();
  }
}

class _Spikes extends PositionComponent {
  double _h = 0, _target = 0;

  _Spikes() : super(position: Vector2(_holeX, _f3), size: Vector2(_spikeW, 20));

  void rise() => _target = 1;
  void sink() => _target = 0;
  void hide() => _h = _target = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _h += (_target - _h).clamp(-dt * 4, dt * 7);
  }

  @override
  void render(Canvas canvas) {
    if (_h <= 0.01) return;
    for (var i = 0; i < 3; i++) {
      final x = i * 13.0;
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + 6.5, -20 * _h)
        ..lineTo(x + 13, 0)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFF050505));
    }
  }
}

/// Avtomat: rasmdagi shakl (taglik, ustun, stvol va uchi).
class _Turret extends PositionComponent {
  static const double _s = 0.58; // rasm pikselidan o'yin o'lchamiga
  double _t = -1, _recoil = 0, _flash = 0;

  _Turret() : super(position: Vector2(72, _f3));

  bool get ready => _t >= 1;
  Vector2 get muzzle => Vector2(position.x + 93 * _s, position.y - 38 - 3.5);

  void rise() => _t = 0;
  void hide() => _t = -1;
  void kick() {
    _recoil = 1;
    _flash = 0.12;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_t >= 0 && _t < 1) _t = min(1.0, _t + dt / 0.9);
    _recoil = max(0.0, _recoil - dt * 6);
    _flash = max(0.0, _flash - dt);
  }

  @override
  void render(Canvas canvas) {
    if (_t < 0) return;
    // (x, y) rasm piksellari, y yerdan yuqoriga qarab
    void part(double x, double y, double w, double h, double dy, double dx) {
      _px(canvas, (x + dx) * _s, -(y + h) * _s + dy, w * _s, h * _s,
          const Color(0xFF050505));
    }

    double step(double from, double len) => ((_t - from) / len).clamp(0.0, 1.0).toDouble();
    double back(double v) => 1 + 2.7 * pow(v - 1, 3) + 1.7 * pow(v - 1, 2);

    final base = back(step(0, 0.3)); // 1) taglik otilib chiqadi
    final stem = back(step(0.2, 0.3)); // 2) ustun o'sadi
    final gun = back(step(0.45, 0.3)); // 3) stvol bosh qismi
    final tip = step(0.75, 0.25); // 4) stvol uchi cho'ziladi

    part(0, 0, 76 * base, 15, 0, 38 * (1 - base));
    if (_t > 0.2) part(29, 15, 18, 40 * stem, 0, 0);
    if (_t > 0.45) {
      final k = -_recoil * 8;
      part(18, 55, 58 * gun, 19, 0, k);
      part(29, 74, 18, 8, (1 - gun) * 6, k);
      if (tip > 0) part(76, 57, 17 * tip, 13, 0, k);
    }
    if (_flash > 0) {
      _px(canvas, 93 * _s, -38 - 7, 12, 14, const Color(0xFFFFF3B0));
      _px(canvas, 93 * _s + 12, -38 - 3, 7, 6, const Color(0xFFFF7A1A));
    }
  }
}

class _Bullet extends PositionComponent {
  _Bullet(Vector2 at) : super(position: at, size: Vector2(18, 7));

  @override
  void render(Canvas canvas) {
    _px(canvas, -14, 2, 14, 3, const Color(0x66050505)); // iz
    _px(canvas, 0, 0, 13, 7, const Color(0xFF050505));
    _px(canvas, 13, 1.5, 5, 4, const Color(0xFF050505));
  }
}

/// Yer ochilganda va narsalar chiqqanda uchadigan tosh parchalari.
class _Dust extends PositionComponent {
  final List<(Vector2, Vector2)> _bits = [];
  double _life = 0.7;

  _Dust(double x, double y) : super(position: Vector2(x, y)) {
    final rnd = Random();
    for (var i = 0; i < 16; i++) {
      _bits.add((
        Vector2((rnd.nextDouble() - 0.5) * 50, 0),
        Vector2((rnd.nextDouble() - 0.5) * 140, -40 - rnd.nextDouble() * 140),
      ));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _life -= dt;
    for (final (p, v) in _bits) {
      v.y += 520 * dt;
      p.add(v * dt);
    }
    if (_life <= 0) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final a = (_life / 0.7).clamp(0.0, 1.0);
    for (final (p, _) in _bits) {
      _px(canvas, p.x, p.y, 5, 5, Color.fromRGBO(5, 5, 5, a.toDouble()));
    }
  }
}