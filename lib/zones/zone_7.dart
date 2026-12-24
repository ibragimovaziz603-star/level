import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

/// Qora uchburchak tikan — kichik, yerdan chiqadi
class TriangleSpike extends PositionComponent {
  bool visible = false;

  TriangleSpike({required super.position, required super.size});

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final w = size.x;
    final h = size.y;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(w / 2, 0)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF050505));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }
}

/// ZONA 7 — "Chuqur, devor, yashik, katta devor, zinapoya va tikanlar"
class Zone7Controller extends ZoneBase {
  Zone7Controller(super.game);

  // ===== 1-2 TUZOOQLAR =====
  static const double _pitX = 420;
  static const double _pitW = 90;
  static const double _wallW = 50;
  static const double _wallH = 160;

  static const double _boxH = 40;
  static const double _boxW = 70;
  static const double _boxOffset = 160;

  static const double _wallDelay = 0.35;
  static const double _wallLife = 2.0;
  static const double _boxRiseTime = 0.15;
  static const double _boxRise = 60;
  static const double _boxSlideSpeed = 600.0;

  // ===== 3-TUZOQ: KATTA DEVOR =====
  static const double _bigWallX = 640;
  static const double _bigWallW = 70;
  static const double _bigWallH = 220;
  static const double _bigWallRiseTime = 0.12;
  static const double _bigWallRise = 260;
  static const double _bigWallSlideSpeed = 600.0;
  static const double _bigWallSinkTime = 0.4;
  static const double _bigWallSinkDepth = 280;

  // ===== 4-TUZOQ: ZINAPOYA =====
  static const int _stairCount = 5;
  static const double _stairW = 50;
  static const double _stairH = 55;
  static const double _stairX = 700;
  static const double _stairDelay = 0.08;

  // ===== 5-TUZOQ: TIKANLAR =====
  static const double _spikeStartX = 530;
  static const double _spikeW = 10;
  static const double _spikeH = 18;
  static const double _spikeDelay = 0.04;
  static const double _spikeExtraDelay = 0.8;

  static const int _stairSpikeCount = 4;
  static const double _stairSpikeDelay = 0.25;

  // ===== 6-TUZOQ: YER YO'QOLISHI =====
  // Zinapoyaning o'ng chetidan (950) eshikning chap burchagigacha (1380)
  static const double _dropStartX = 950;     // zinapoyaning o'ng cheti
  static const double _dropEndX = 1380;      // eshikning chap burchagi
  static const double _dropW = 430;          // 1380 - 950

  static const double _rightFloorDropDelay = 0.5;
  static const double _rightFloorDropTime = 2.0;

  static const double _doorX = 1380;

  // ===== BLOKLAR =====
  late FloorBlock _floorLeft;
  late FloorBlock _pitFloor;
  late FloorBlock _floorRight;
  late FloorBlock _dropFloor;    // yo'qoladigan qism
  late FloorBlock _wall;
  late FloorBlock _box;
  late FloorBlock _bigWall;
  final List<FloorBlock> _stairs = [];
  final List<TriangleSpike> _spikes = [];
  final List<TriangleSpike> _extraSpikes = [];
  final List<TriangleSpike> _stairSpikes = [];

  // ===== HOLATLAR =====
  bool _pitDropped = false;

  bool _wallSpawned = false;
  bool _wallShownBanner = false;
  bool _wallGoneBanner = false;
  double _wallTimer = 0;
  bool _wasJumping = false;

  bool _wasGrounded = true;

  bool _boxSpawned = false;
  bool _boxRising = false;
  double _boxRiseTimer = 0;
  double _boxBaseY = 0;
  double _boxStartX = 0;
  double _boxTargetX = 0;
  bool _boxSliding = false;

  bool _bigWallSpawned = false;
  bool _bigWallRising = false;
  double _bigWallRiseTimer = 0;
  double _bigWallBaseY = 0;
  double _bigWallStartX = 0;
  double _bigWallTargetX = 0;
  bool _bigWallSliding = false;
  bool _bigWallSinking = false;
  double _bigWallSinkTimer = 0;

  bool _stairsSpawned = false;
  double _stairsTimer = 0;

  // Tikanlar
  bool _userOverPit = false;
  double _spikeWaitTimer = 0;
  bool _spikesSpawned = false;
  double _spikesTimer = 0;
  bool _extraSpikesSpawned = false;
  double _extraSpikesTimer = 0;

  bool _stairSpikesSpawned = false;
  double _stairSpikesTimer = 0;

  // Yer yo'qolishi
  bool _userOnTopStair = false;
  double _dropTimer = 0;
  bool _dropDropped = false;

  @override
  bool get canFinish => true;

  void _safeBanner(String msg) {
    Future.microtask(() => game.onBanner?.call(msg));
  }

  @override
  void load() {
    final gy = game.groundY;

    FloorBlock mk(double x, double w, {double height = 760}) {
      final b = FloorBlock(
        baseX: x,
        baseY: gy,
        baseWidth: w,
        height: height,
        showSteps: false,
        theme: FloorTheme.darkBrown,
      );
      game.blocks.add(b);
      game.add(b);
      return b;
    }

    _floorLeft = mk(0, _pitX);
    _pitFloor = mk(_pitX, _pitW);

    // Asosiy o'ng yer — zinapoyaning chap chetigacha
    _floorRight = mk(_pitX + _pitW, _dropStartX - (_pitX + _pitW));

    // Yo'qoladigan qism — zinapoyaning o'ng chetidan eshikkacha
    _dropFloor = mk(_dropStartX, _dropW);

    // Eshikning tagidagi yer (doimiy) — 1380 dan 2400 gacha
    mk(_dropEndX, 2400 - _dropEndX);

    _wall = FloorBlock(
      baseX: _pitX + _pitW,
      baseY: gy - _wallH,
      baseWidth: _wallW,
      height: _wallH,
      showSteps: false,
      theme: FloorTheme.darkBrown,
    );
    _wall.visible = false;
    game.blocks.add(_wall);
    game.add(_wall);

    _boxBaseY = gy - _boxH;
    _boxStartX = _pitX - _boxOffset;
    _boxTargetX = _pitX - _boxW;
    _box = FloorBlock(
      baseX: _boxStartX,
      baseY: _boxBaseY,
      baseWidth: _boxW,
      height: _boxH,
      showSteps: false,
      theme: FloorTheme.darkBrown,
    );
    _box.visible = false;
    game.blocks.add(_box);
    game.add(_box);

    _bigWallBaseY = gy - _bigWallH;
    _bigWallStartX = _bigWallX;
    _bigWallTargetX = _pitX + _pitW;
    _bigWall = FloorBlock(
      baseX: _bigWallStartX,
      baseY: _bigWallBaseY + _bigWallRise,
      baseWidth: _bigWallW,
      height: _bigWallH,
      showSteps: false,
      theme: FloorTheme.darkBrown,
    );
    _bigWall.visible = false;
    game.blocks.add(_bigWall);
    game.add(_bigWall);

    // Zinapoya
    for (int i = 0; i < _stairCount; i++) {
      final stair = FloorBlock(
        baseX: _stairX + i * _stairW,
        baseY: gy - (i + 1) * _stairH,
        baseWidth: _stairW,
        height: (i + 1) * _stairH + 760,
        showSteps: false,
        theme: FloorTheme.darkBrown,
      );
      stair.visible = false;
      _stairs.add(stair);
      game.blocks.add(stair);
      game.add(stair);
    }

    // Tikanlar — yerdan
    final totalSpikes = ((_stairX - _spikeStartX) / _spikeW).floor();
    for (int i = 0; i < totalSpikes; i++) {
      final spike = TriangleSpike(
        position: Vector2(_spikeStartX + i * _spikeW, gy - _spikeH),
        size: Vector2(_spikeW, _spikeH),
      );
      spike.visible = false;
      if (i < 5) {
        _spikes.add(spike);
      } else {
        _extraSpikes.add(spike);
      }
      game.add(spike);
    }

    // Zinapoya tikanlari — 4 ta
    for (int i = 0; i < _stairSpikeCount; i++) {
      final sx = _stairX + i * _stairW + _stairW / 2 - _spikeW / 2;
      final sy = gy - (i + 1) * _stairH - _spikeH;
      final spike = TriangleSpike(
        position: Vector2(sx, sy),
        size: Vector2(_spikeW, _spikeH),
      );
      spike.visible = false;
      _stairSpikes.add(spike);
      game.add(spike);
    }

    game.finishDoor = FinishDoorComponent(
      position: Vector2(_doorX, gy - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);

    game.maxPlayerX = 1430;
    _wasGrounded = true;
  }

  @override
  void reset() {
    for (final b in game.blocks) {
      b.restoreGeometry();
    }

    _pitDropped = false;
    _wallSpawned = false;
    _wallShownBanner = false;
    _wallGoneBanner = false;
    _wallTimer = 0;
    _wasJumping = false;
    _wasGrounded = true;

    _boxSpawned = false;
    _boxRising = false;
    _boxRiseTimer = 0;
    _boxSliding = false;

    _bigWallSpawned = false;
    _bigWallRising = false;
    _bigWallRiseTimer = 0;
    _bigWallSliding = false;
    _bigWallSinking = false;
    _bigWallSinkTimer = 0;

    _stairsSpawned = false;
    _stairsTimer = 0;

    _userOverPit = false;
    _spikeWaitTimer = 0;
    _spikesSpawned = false;
    _spikesTimer = 0;
    _extraSpikesSpawned = false;
    _extraSpikesTimer = 0;

    _stairSpikesSpawned = false;
    _stairSpikesTimer = 0;

    _userOnTopStair = false;
    _dropTimer = 0;
    _dropDropped = false;

    _wall.visible = false;
    _box.visible = false;
    _box.position.x = _boxStartX;
    _bigWall.visible = false;
    _bigWall.position.x = _bigWallStartX;
    _bigWall.position.y = _bigWallBaseY + _bigWallRise;

    _dropFloor.visible = true;
    _dropFloor.restoreGeometry();

    for (final s in _stairs) {
      s.visible = false;
    }
    for (final s in _spikes) {
      s.visible = false;
    }
    for (final s in _extraSpikes) {
      s.visible = false;
    }
    for (final s in _stairSpikes) {
      s.visible = false;
    }

    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.finishDoor.position = Vector2(_doorX, game.groundY - 76);
  }

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;

    final p = game.player;

    final landedNow = p.grounded && !_wasGrounded;
    _wasGrounded = p.grounded;

    // ===== 1. USER YURADI → YER YO'QOLADI =====
    if (!_pitDropped && p.position.x >= _pitX - 30) {
      _pitDropped = true;
      _pitFloor.visible = false;
      _safeBanner('Yer yo\'qoldi! Sakrang!');
    }

    // ===== 2. USER SAKRAYDI → 0.35s → DEVOR CHIQADI =====
    final isJumping = p.vy < -50;
    if (isJumping && !_wasJumping && _pitDropped && !_wallSpawned) {
      _wallSpawned = true;
      _wallTimer = _wallDelay;
    }
    _wasJumping = isJumping;

    if (_wallSpawned) {
      _wallTimer -= dt;

      if (_wallTimer <= _wallDelay && !_wall.visible && !_wallShownBanner) {
        _wall.visible = true;
        _wallShownBanner = true;
        _safeBanner('Devor chiqdi! 2 soniya...');
      }

      if (_wallTimer <= _wallDelay - _wallLife &&
          _wall.visible &&
          !_wallGoneBanner) {
        _wall.visible = false;
        _wallGoneBanner = true;
        _safeBanner('Devor yo\'qoldi!');
      }
    }

    // ===== 3. USER YERGA TUSHDI → YASHIK CHIQADI =====
    if (!_boxSpawned && _pitDropped && _wallSpawned && landedNow) {
      _boxSpawned = true;
      _boxRising = true;
      _boxRiseTimer = 0;
      _box.visible = true;
      _box.position.y = _boxBaseY + _boxRise;
      _box.position.x = _boxStartX;
      _safeBanner('Yashik chiqdi! Ustiga sakrang!');
    }

    if (_boxSpawned && _boxRising) {
      _boxRiseTimer += dt;
      final progress = (_boxRiseTimer / _boxRiseTime).clamp(0.0, 1.0);
      _box.position.y = _boxBaseY + _boxRise * (1 - progress);

      if (progress >= 1.0) {
        _boxRising = false;
        _boxSliding = true;
      }
    }

    // ===== YASHIK SURILISHI =====
    if (_boxSpawned && _boxSliding) {
      final dx = _boxSlideSpeed * dt;
      _box.position.x += dx;

      if (_box.position.x >= _boxTargetX) {
        _box.position.x = _boxTargetX;
        _boxSliding = false;
      }

      final boxTop = _box.position.y;
      final boxLeft = _box.position.x;
      final boxRight = boxLeft + _box.size.x;
      final pLeft = p.position.x;
      final pRight = pLeft + p.size.x;
      final pBottom = p.position.y + p.size.y;

      final onTop = (pBottom - boxTop).abs() < 6 &&
          pRight > boxLeft &&
          pLeft < boxRight;

      if (onTop) {
        p.position.x += dx;
      } else {
        final overlapsY = pBottom > boxTop &&
            p.position.y < boxTop + _box.size.y;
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

    // ===== DEVOR TO'QNASHUVI =====
    if (_wall.visible) {
      final wallRect = Rect.fromLTWH(
        _wall.position.x,
        _wall.position.y,
        _wall.size.x,
        _wall.size.y,
      );
      final pRect = Rect.fromLTWH(
        p.position.x + p.size.x * 0.2,
        p.position.y,
        p.size.x * 0.6,
        p.size.y,
      );
      if (pRect.overlaps(wallRect)) {
        _safeBanner('Devorga urildingiz!');
        game.respawnPlayer();
        return;
      }
    }

    // ===== CHUQURGA TUSHISH =====
    if (p.position.y > 760) {
      _safeBanner('Chuqurga tushdingiz!');
      game.respawnPlayer();
      return;
    }

    // ===== 4. JARLIKDAN SAKRAB O'TGACH → KATTA DEVOR =====
    if (!_bigWallSpawned &&
        _wallGoneBanner &&
        p.position.x >= _bigWallX - 180) {
      _bigWallSpawned = true;
      _bigWallRising = true;
      _bigWallRiseTimer = 0;
      _bigWall.visible = true;
      _bigWall.position.y = _bigWallBaseY + _bigWallRise;
      _bigWall.position.x = _bigWallStartX;
      _safeBanner('Katta devor chiqdi!');
    }

    if (_bigWallSpawned && _bigWallRising) {
      _bigWallRiseTimer += dt;
      final progress = (_bigWallRiseTimer / _bigWallRiseTime).clamp(0.0, 1.0);
      _bigWall.position.y = _bigWallBaseY + _bigWallRise * (1 - progress);

      if (progress >= 1.0) {
        _bigWallRising = false;
        _bigWallSliding = true;
      }
    }

    // ===== KATTA DEVOR SURILISHI =====
    if (_bigWallSpawned && _bigWallSliding) {
      final dx = -_bigWallSlideSpeed * dt;
      _bigWall.position.x += dx;

      if (_bigWall.position.x <= _bigWallTargetX) {
        _bigWall.position.x = _bigWallTargetX;
        _bigWallSliding = false;
        _bigWallSinking = true;
        _bigWallSinkTimer = 0;
        _safeBanner('Katta devor yo\'qoladi!');
      }

      final bwTop = _bigWall.position.y;
      final bwLeft = _bigWall.position.x;
      final bwRight = bwLeft + _bigWall.size.x;
      final pLeft = p.position.x;
      final pRight = pLeft + p.size.x;
      final pBottom = p.position.y + p.size.y;

      final onTop = (pBottom - bwTop).abs() < 6 &&
          pRight > bwLeft &&
          pLeft < bwRight;

      if (onTop) {
        p.position.x += dx;
      } else {
        final overlapsY = pBottom > bwTop &&
            p.position.y < bwTop + _bigWall.size.y;
        final overlapX = pRight > bwLeft && pLeft < bwRight;

        if (overlapsY && overlapX) {
          if (pLeft >= bwLeft) {
            p.position.x = bwRight;
          } else {
            p.position.x = bwLeft - p.size.x;
          }
        }
      }
    }

    // ===== KATTA DEVOR YERGA KIRISH =====
    if (_bigWallSpawned && _bigWallSinking) {
      _bigWallSinkTimer += dt;
      final progress = (_bigWallSinkTimer / _bigWallSinkTime).clamp(0.0, 1.0);
      _bigWall.position.y =
          _bigWallBaseY + _bigWallSinkDepth * progress;

      if (progress >= 1.0) {
        _bigWallSinking = false;
        _bigWall.visible = false;
      }
    }

    // Katta devor to'qnashuvi
    if (_bigWall.visible && !_bigWallRising && !_bigWallSinking) {
      final bwRect = Rect.fromLTWH(
        _bigWall.position.x,
        _bigWall.position.y,
        _bigWall.size.x,
        _bigWall.size.y,
      );
      final pRect = Rect.fromLTWH(
        p.position.x + p.size.x * 0.2,
        p.position.y,
        p.size.x * 0.6,
        p.size.y,
      );
      if (pRect.overlaps(bwRect)) {
        _safeBanner('Katta devorga urildingiz!');
        game.respawnPlayer();
        return;
      }
    }

    // ===== 5. KATTA DEVOR YO'QOLGACH → ZINAPOYA =====
    if (_bigWallSpawned &&
        !_bigWall.visible &&
        !_stairsSpawned &&
        p.position.x > _pitX + _pitW) {
      _stairsSpawned = true;
      _stairsTimer = 0;
      _safeBanner('Zinapoya chiqdi!');
    }

    if (_stairsSpawned) {
      _stairsTimer += dt;
      for (int i = 0; i < _stairs.length; i++) {
        final startTime = i * _stairDelay;
        if (_stairsTimer >= startTime && !_stairs[i].visible) {
          _stairs[i].visible = true;
        }
      }
    }

    // ===== 6. TIKANLAR — user jarlikdan o'tgach 1s =====
    if (!_userOverPit && p.position.x > _pitX + _pitW) {
      _userOverPit = true;
      _spikeWaitTimer = 1.0;
    }

    if (_userOverPit && !_spikesSpawned) {
      _spikeWaitTimer -= dt;
      if (_spikeWaitTimer <= 0) {
        _spikesSpawned = true;
        _spikesTimer = 0;
        _safeBanner('Tikanlar chiqdi!');
      }
    }

    if (_spikesSpawned) {
      _spikesTimer += dt;
      for (int i = 0; i < _spikes.length; i++) {
        final startTime = i * _spikeDelay;
        if (_spikesTimer >= startTime && !_spikes[i].visible) {
          _spikes[i].visible = true;
        }
      }
    }

    // ===== 7. QO'SHIMCHA TIKANLAR — 0.8s dan keyin =====
    if (_spikesSpawned && !_extraSpikesSpawned) {
      _extraSpikesTimer += dt;
      if (_extraSpikesTimer >= _spikeExtraDelay) {
        _extraSpikesSpawned = true;
        _extraSpikesTimer = 0;
        _safeBanner('Yana tikanlar!');
      }
    }

    if (_extraSpikesSpawned) {
      _extraSpikesTimer += dt;
      for (int i = 0; i < _extraSpikes.length; i++) {
        final startTime = i * _spikeDelay;
        if (_extraSpikesTimer >= startTime && !_extraSpikes[i].visible) {
          _extraSpikes[i].visible = true;
        }
      }
    }

    // ===== 8. ZINAPOYA TIKANLARI =====
    if (_extraSpikesSpawned && !_stairSpikesSpawned) {
      bool allExtraVisible = true;
      for (final s in _extraSpikes) {
        if (!s.visible) {
          allExtraVisible = false;
          break;
        }
      }
      if (allExtraVisible) {
        _stairSpikesSpawned = true;
        _stairSpikesTimer = 0;
        _safeBanner('Zinapoyada tikanlar!');
      }
    }

    if (_stairSpikesSpawned) {
      _stairSpikesTimer += dt;
      for (int i = 0; i < _stairSpikes.length; i++) {
        final startTime = i * _stairSpikeDelay;
        if (_stairSpikesTimer >= startTime && !_stairSpikes[i].visible) {
          _stairSpikes[i].visible = true;
        }
      }
    }

    // ===== TIKANLAR TO'QNASHUVI =====
    if (_spikesSpawned) {
      final pRect = Rect.fromLTWH(
        p.position.x + p.size.x * 0.2,
        p.position.y,
        p.size.x * 0.6,
        p.size.y,
      );
      for (final s in [..._spikes, ..._extraSpikes, ..._stairSpikes]) {
        if (!s.visible) continue;
        final sRect = Rect.fromLTWH(
          s.position.x,
          s.position.y,
          s.size.x,
          s.size.y,
        );
        if (pRect.overlaps(sRect)) {
          _safeBanner('Tikanga tushdingiz!');
          game.respawnPlayer();
          return;
        }
      }
    }

    // ===== 9. 5-POG'ONAGA CHIQQACH → YER YO'QOLADI =====
    const topStairX = _stairX + 4 * _stairW;
    const topStairRight = topStairX + _stairW;
    const topStairY = 445 - 5 * _stairH;

    final onTopStair = p.position.x >= topStairX &&
        p.position.x <= topStairRight &&
        p.position.y + p.size.y <= topStairY + 5 &&
        p.position.y + p.size.y >= topStairY - 5;

    if (onTopStair && !_userOnTopStair) {
      _userOnTopStair = true;
      _dropTimer = _rightFloorDropDelay;
    }

    if (_userOnTopStair && !_dropDropped) {
      _dropTimer -= dt;
      if (_dropTimer <= 0) {
        _dropDropped = true;
        _dropFloor.visible = false;
        _safeBanner('Zinapoyadan eshikkacha yer yo\'qoldi! 2 soniya...');
        Future.delayed(
          Duration(milliseconds: (_rightFloorDropTime * 1000).round()),
          () {
            if (game.finished) return;
            _dropFloor.visible = true;
            _safeBanner('Yer qaytdi!');
          },
        );
      }
    }
  }
}