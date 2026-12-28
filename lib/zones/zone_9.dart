import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import '../game/hero.dart';
import 'zone_base.dart';

/// ZONA 9
class Zone9Controller extends ZoneBase {
  Zone9Controller(super.game);

  double _doorX = 1120.0; // tor ekranda chapga suriladi (load ichida)
  double get _doorY => game.groundY - 76.0;

  // ===== QORA DEVORLAR =====
  static const double _sideW = 48.0;
  late RectangleComponent _top, _left, _right;
  double get _ceilY => min(190.0, game.groundY - 255.0);
  double get _rightWallX => max(
    game.size.x - _sideW,
    _doorX + _doorSlideDistance + 56.0 + 12.0,
  );

  // Qahramon eshikdan qancha o'ngga o'ta oladi
  static const double _maxXMargin = 40.0;

  static const double _triggerDist = 46.0;
  static const double _animDur = 0.85;

  // 1-bosqich
  static const double _safeFloorW = 70.0 + _sideW; // devor ostidagi joy qo'shildi
  static const double _collapseDelay1 = 0.30;
  static const double _restoreDelay1 = 2.00;

  // 2-bosqich: Block1
  static const double _block1W = 110.0;
  static const double _block1H = 28.0;
  static const double _block1Offset = 80.0;
  static const double _walkTriggerX = 420.0;
  static const double _collapseDelay2 = 0.50;

  // 3-bosqich: Block2
  static const double _block2W = 110.0;
  static const double _block2H = 28.0;
  static const double _block2OffsetX = 35.0;
  static const double _block2OffsetY = 40.0;
  static const double _block2SpawnDelay = 0.30;
  static const double _block1RemoveDelay = 1.00;

  // 4-bosqich: Block3
  static const double _block3W = 110.0;
  static const double _block3H = 28.0;
  static const double _block3OffsetX = 50.0;
  static const double _block3OffsetY = 40.0;
  static const double _block3SpawnDelay = 0.50;
  static const double _block2RemoveDelay = 1.00;

  // 5-bosqich: Block4 (vaqtinchalik)
  static const double _block4W = 110.0;
  static const double _block4H = 28.0;
  static const double _block4OffsetX = 45.0;
  static const double _block4OffsetY = 35.0;
  static const double _block4SpawnDelay = 0.50;
  static const double _block4Life = 0.40;

  // ===== Katta devor =====
  static const double _bigWallW = 70.0;
  static const double _bigWallH = 220.0;
  static const double _bigWallLife = 2.0;
  static const double _bigWallRiseTime = 0.12;
  static const double _bigWallRise = 260.0;
  static const double _bigWallSinkTime = 0.4;
  static const double _bigWallSinkDepth = 280.0;

  // ===== Eshik surilishi =====
  static const double _doorSlideDistance = 120.0;
  static const double _doorSlideSpeed = 620.0;

  // ===== Block5 =====
  static const double _block5W = 110.0;
  static const double _block5H = 28.0;
  static const double _block5SpawnDelay = 0.30;
  static const double _block5OffsetX = 40.0;
  static const double _block5OffsetY = 167.0; // Block5 balandligi o'zgarmaydi
  static const double _block3FadeDelay = 0.5;
  static const double _block5FadeDelay = 0.5; // 0.3 -> 0.5

  // ===== Block6 =====
  static const double _block6W = 110.0;
  static const double _block6H = 28.0;
  static const double _block6OffsetY = 90.0; // Block5 dan tepaga
  static const double _block6SpawnDelay = 0.5;

  // ===== Trigger sharti =====
  static const double _nearDoorDist = 150.0;

  bool _triggered = false;
  double _animT = 0.0;
  Vector2? _fromPos;
  Vector2 get _toPos => Vector2(_safeFloorW, game.groundY - 104.0);

  bool _respawned = false;

  // 1-bosqich
  bool _collapse1Started = false;
  bool _collapsed1 = false;
  bool _restored1 = false;
  double _collapseTimer1 = 0.0;
  double _restoreTimer1 = 0.0;

  // 2-bosqich
  bool _block1Spawned = false;
  bool _collapse2Started = false;
  bool _collapsed2 = false;
  double _collapseTimer2 = 0.0;

  // 3-bosqich
  bool _onBlock1 = false;
  bool _block2SpawnStarted = false;
  bool _block2Spawned = false;
  double _block2Timer = 0.0;
  bool _block1RemoveStarted = false;
  double _block1RemoveTimer = 0.0;

  // 4-bosqich
  bool _onBlock2 = false;
  bool _block3SpawnStarted = false;
  bool _block3Spawned = false;
  double _block3Timer = 0.0;
  bool _block2RemoveStarted = false;
  double _block2RemoveTimer = 0.0;

  // 5-bosqich
  bool _onBlock3 = false;
  bool _block4SpawnStarted = false;
  bool _block4Spawned = false;
  double _block4Timer = 0.0;
  bool _block4RemoveStarted = false;
  double _block4RemoveTimer = 0.0;

  // Devor, eshik, Block5, Block6 holatlari
  bool _bigWallSpawned = false;
  bool _bigWallRising = false;
  double _bigWallRiseTimer = 0.0;
  double _bigWallBaseY = 0.0;
  bool _bigWallSinking = false;
  double _bigWallSinkTimer = 0.0;
  double _bigWallTimer = 0.0;
  bool _bigWallActive = false;

  bool _doorSliding = false;
  bool _doorMoved = false;
  double _doorSlideProgress = 0.0;
  double _doorBaseX = 0;
  double _doorFinalX = 0;

  bool _block5SpawnScheduled = false;
  double _block5SpawnTimer = 0.0;
  bool _block5Spawned = false;
  FloorBlock? _block5;

  bool _onBlock5 = false;
  bool _block3FadeStarted = false;
  double _block3FadeTimer = 0.0;

  bool _block6SpawnScheduled = false;
  double _block6SpawnTimer = 0.0;
  bool _block6Spawned = false;
  FloorBlock? _block6;

  bool _block5FadeStarted = false;
  double _block5FadeTimer = 0.0;

  late FloorBlock _floorSafe;
  late FloorBlock _floorCollapse;
  late FloorBlock _floorRight;

  FloorBlock? _block1;
  FloorBlock? _block2;
  FloorBlock? _block3;
  FloorBlock? _block4;
  FloorBlock? _bigWall;

  @override
  void load() {
    final gy = game.groundY;
    // surilgandan keyin ham eshik o'ng devor oldida ko'rinib tursin
    _doorX = (game.size.x - _sideW - 12.0 - 56.0 - _doorSlideDistance)
        .clamp(1080.0, 1120.0);

    _floorSafe = FloorBlock(
      baseX: 0.0,
      baseY: gy,
      baseWidth: _safeFloorW,
      height: 700.0,
      showSteps: false,
      theme: FloorTheme.classic,
    );
    game.blocks.add(_floorSafe);
    game.add(_floorSafe);

    _floorCollapse = FloorBlock(
      baseX: _safeFloorW,
      baseY: gy,
      baseWidth: _doorX - _safeFloorW,
      height: 700.0,
      showSteps: false,
      theme: FloorTheme.classic,
    );
    game.blocks.add(_floorCollapse);
    game.add(_floorCollapse);

    _floorRight = FloorBlock(
      baseX: _doorX,
      baseY: gy,
      baseWidth: 2400.0 - _doorX,
      height: 700.0,
      showSteps: false,
      theme: FloorTheme.classic,
    );
    game.blocks.add(_floorRight);
    game.add(_floorRight);

    game.finishDoor = FinishDoorComponent(
      position: Vector2(_doorX, _doorY),
      size: Vector2(56.0, 76.0),
    );
    game.add(game.finishDoor!);

    RectangleComponent black() => RectangleComponent(
      paint: Paint()..color = const Color(0xFF050505),
      priority: 20,
    );
    _top = black();
    _left = black();
    _right = black();
    game.addAll([_top, _left, _right]);
    _layoutWalls();

    _resetAll();
  }

  void _layoutWalls() {
    final w = max(game.size.x, _rightWallX + _sideW);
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
    p.position.x = p.position.x.clamp(_sideW, _rightWallX - p.size.x);
  }

  void _resetAll() {
    game.maxPlayerX = _doorX + _maxXMargin;

    _triggered = false;
    _animT = 0.0;
    _fromPos = null;

    _respawned = false;

    _collapse1Started = false;
    _collapsed1 = false;
    _restored1 = false;
    _collapseTimer1 = 0.0;
    _restoreTimer1 = 0.0;

    _block1Spawned = false;
    _collapse2Started = false;
    _collapsed2 = false;
    _collapseTimer2 = 0.0;

    _onBlock1 = false;
    _block2SpawnStarted = false;
    _block2Spawned = false;
    _block2Timer = 0.0;
    _block1RemoveStarted = false;
    _block1RemoveTimer = 0.0;

    _onBlock2 = false;
    _block3SpawnStarted = false;
    _block3Spawned = false;
    _block3Timer = 0.0;
    _block2RemoveStarted = false;
    _block2RemoveTimer = 0.0;

    _onBlock3 = false;
    _block4SpawnStarted = false;
    _block4Spawned = false;
    _block4Timer = 0.0;
    _block4RemoveStarted = false;
    _block4RemoveTimer = 0.0;

    _bigWallSpawned = false;
    _bigWallRising = false;
    _bigWallRiseTimer = 0.0;
    _bigWallSinking = false;
    _bigWallSinkTimer = 0.0;
    _bigWallTimer = 0.0;
    _bigWallActive = false;

    _doorSliding = false;
    _doorMoved = false;
    _doorSlideProgress = 0.0;
    _doorBaseX = _doorX;
    _doorFinalX = _doorX;

    _block5SpawnScheduled = false;
    _block5SpawnTimer = 0.0;
    _block5Spawned = false;
    _onBlock5 = false;
    _block3FadeStarted = false;
    _block3FadeTimer = 0.0;

    _block6SpawnScheduled = false;
    _block6SpawnTimer = 0.0;
    _block6Spawned = false;
    _block5FadeStarted = false;
    _block5FadeTimer = 0.0;

    if (_block1 != null) {
      game.blocks.remove(_block1);
      _block1?.removeFromParent();
      _block1 = null;
    }
    if (_block2 != null) {
      game.blocks.remove(_block2);
      _block2?.removeFromParent();
      _block2 = null;
    }
    if (_block3 != null) {
      game.blocks.remove(_block3);
      _block3?.removeFromParent();
      _block3 = null;
    }
    if (_block4 != null) {
      game.blocks.remove(_block4);
      _block4?.removeFromParent();
      _block4 = null;
    }
    if (_bigWall != null) {
      game.blocks.remove(_bigWall);
      _bigWall?.removeFromParent();
      _bigWall = null;
    }
    if (_block5 != null) {
      game.blocks.remove(_block5);
      _block5?.removeFromParent();
      _block5 = null;
    }
    if (_block6 != null) {
      game.blocks.remove(_block6);
      _block6?.removeFromParent();
      _block6 = null;
    }
  }

  @override
  void reset() {
    for (final b in game.blocks) {
      b.restoreGeometry();
    }

    final door = game.finishDoor;
    if (door != null) {
      door.position = Vector2(_doorX, _doorY);
      door.isOpen = false;
      door.openProgress = 0.0;
    }

    _resetAll();
  }

  // Eshik surilib bo'lgandan keyin kirish mumkin
  @override
  bool get canFinish => _doorMoved;

  bool _isOnTopOf(AnimatedHero pl, FloorBlock? b) {
    if (b == null) return false;
    final blockRect = Rect.fromLTWH(
      b.position.x,
      b.position.y,
      b.size.x,
      b.size.y,
    );
    final plRect = Rect.fromLTWH(
      pl.position.x,
      pl.position.y,
      pl.size.x,
      pl.size.y,
    );
    final centerX = plRect.left + pl.size.x * 0.5;
    return pl.grounded &&
        centerX >= blockRect.left &&
        centerX <= blockRect.right &&
        plRect.bottom <= blockRect.top + 6.0 &&
        plRect.bottom >= blockRect.top - 6.0;
  }

  @override
  void update(double dt) {
    _layoutWalls();
    if (game.finished || game.enteringDoor) return;
    _keepInside();

    final pl = game.player;

    // 1) Eshik triggeri
    if (!_triggered && !_respawned) {
      final playerCenterX = pl.position.x + pl.size.x * 0.5;
      final doorCenterX = _doorX + 28.0;
      if ((playerCenterX - doorCenterX).abs() <= _triggerDist &&
          pl.position.y + pl.size.y >= game.groundY - 4.0) {
        _triggered = true;
        _animT = 0.0;
        _fromPos = pl.position.clone();
      }
      return;
    }

    // 2) Qaytish animatsiyasi
    if (_triggered) {
      _animT += dt;
      final t = (_animT / _animDur).clamp(0.0, 1.0);

      final from = _fromPos!;
      final to = _toPos;

      final arcHeight = 150.0 * sin(t * pi);
      final x = from.x + (to.x - from.x) * t;
      final y = from.y + (to.y - from.y) * t - arcHeight;
      pl.position = Vector2(x, y);

      final s = 1.0 - 0.35 * sin(t * pi);
      pl.scaleFactor = s;
      pl.opacity = (1.0 - 0.55 * sin(t * pi)).clamp(0.0, 1.0);
      pl.animTimer += dt * 6.0;

      if (t >= 1.0) {
        pl.position = to.clone();
        pl.vy = 0;
        pl.scaleFactor = 1.0;
        pl.opacity = 1.0;
        _triggered = false;
        _animT = 0.0;
        _fromPos = null;
        _respawned = true;
      }
      return;
    }

    // 3) 1-bosqich
    if (_respawned && !_collapse1Started && !_restored1 && !_collapsed2) {
      final movedByInput = game.left || game.right;
      final movedByJump = pl.vy < -50.0;
      if (movedByInput || movedByJump) {
        _collapse1Started = true;
        _collapseTimer1 = _collapseDelay1;
      }
    }

    if (_collapse1Started && !_collapsed1) {
      _collapseTimer1 -= dt;
      if (_collapseTimer1 <= 0.0) {
        _collapsed1 = true;
        _floorCollapse.fallVy = 10.0;
        _floorCollapse.triggerFallAnim();
        _restoreTimer1 = _restoreDelay1;
      }
    }

    if (_collapsed1 && !_restored1) {
      _restoreTimer1 -= dt;
      if (_restoreTimer1 <= 0.0) {
        _collapsed1 = false;
        _collapse1Started = false;
        _restored1 = true;
        _floorCollapse.restoreGeometry();
        _floorCollapse.fallVy = 0;
        _floorCollapse.falling = false;
        _floorCollapse.alpha = 1.0;
      }
    }

    // 4) Block1
    if (_respawned && _restored1 && !_block1Spawned && !_collapsed2) {
      final px = pl.position.x;
      if (px >= _walkTriggerX) {
        _block1Spawned = true;

        final bx = px + _block1Offset;
        final by = game.groundY - _block1H;

        _block1 = FloorBlock(
          baseX: bx,
          baseY: by,
          baseWidth: _block1W,
          height: _block1H,
          showSteps: false,
          theme: FloorTheme.classic,
        );
        game.blocks.add(_block1!);
        game.add(_block1!);

        _collapse2Started = true;
        _collapseTimer2 = _collapseDelay2;
      }
    }

    if (_collapse2Started && !_collapsed2) {
      _collapseTimer2 -= dt;
      if (_collapseTimer2 <= 0.0) {
        _collapsed2 = true;

        _floorSafe.fallVy = 10.0;
        _floorSafe.triggerFallAnim();

        _floorCollapse.fallVy = 10.0;
        _floorCollapse.triggerFallAnim();
      }
    }

    // 6) Block2
    if (_block1 != null && !_onBlock1) {
      if (_isOnTopOf(pl, _block1)) {
        _onBlock1 = true;
        _block2SpawnStarted = true;
        _block2Timer = _block2SpawnDelay;
      }
    }

    if (_block2SpawnStarted && !_block2Spawned) {
      _block2Timer -= dt;
      if (_block2Timer <= 0.0) {
        _block2Spawned = true;

        final b1 = _block1!;
        final bx = b1.position.x + b1.size.x + _block2OffsetX;
        final by = b1.position.y - _block2OffsetY;

        _block2 = FloorBlock(
          baseX: bx,
          baseY: by,
          baseWidth: _block2W,
          height: _block2H,
          showSteps: false,
          theme: FloorTheme.classic,
        );
        game.blocks.add(_block2!);
        game.add(_block2!);

        _block1RemoveStarted = true;
        _block1RemoveTimer = _block1RemoveDelay;
      }
    }

    if (_block1RemoveStarted && _block1 != null) {
      _block1RemoveTimer -= dt;
      if (_block1RemoveTimer <= 0.0) {
        game.blocks.remove(_block1);
        _block1?.removeFromParent();
        _block1 = null;
        _block1RemoveStarted = false;
      }
    }

    // 7) Block3
    if (_block2 != null && !_onBlock2) {
      if (_isOnTopOf(pl, _block2)) {
        _onBlock2 = true;
        _block3SpawnStarted = true;
        _block3Timer = _block3SpawnDelay;
      }
    }

    if (_block3SpawnStarted && !_block3Spawned) {
      _block3Timer -= dt;
      if (_block3Timer <= 0.0) {
        _block3Spawned = true;

        final b2 = _block2!;
        final bx = b2.position.x + b2.size.x + _block3OffsetX;
        final by = b2.position.y - _block3OffsetY;

        _block3 = FloorBlock(
          baseX: bx,
          baseY: by,
          baseWidth: _block3W,
          height: _block3H,
          showSteps: false,
          theme: FloorTheme.classic,
        );
        game.blocks.add(_block3!);
        game.add(_block3!);

        _block2RemoveStarted = true;
        _block2RemoveTimer = _block2RemoveDelay;
      }
    }

    if (_block2RemoveStarted && _block2 != null) {
      _block2RemoveTimer -= dt;
      if (_block2RemoveTimer <= 0.0) {
        game.blocks.remove(_block2);
        _block2?.removeFromParent();
        _block2 = null;
        _block2RemoveStarted = false;
      }
    }

    // 8) Block4
    if (_block3 != null && !_onBlock3) {
      if (_isOnTopOf(pl, _block3)) {
        _onBlock3 = true;
        _block4SpawnStarted = true;
        _block4Timer = _block4SpawnDelay;
      }
    }

    if (_block4SpawnStarted && !_block4Spawned) {
      _block4Timer -= dt;
      if (_block4Timer <= 0.0) {
        _block4Spawned = true;

        final b3 = _block3!;
        final bx = b3.position.x + b3.size.x + _block4OffsetX;
        final by = b3.position.y - _block4OffsetY;

        _block4 = FloorBlock(
          baseX: bx,
          baseY: by,
          baseWidth: _block4W,
          height: _block4H,
          showSteps: false,
          theme: FloorTheme.classic,
        );
        game.blocks.add(_block4!);
        game.add(_block4!);

        _block4RemoveStarted = true;
        _block4RemoveTimer = _block4Life;
      }
    }

    if (_block4RemoveStarted && _block4 != null) {
      _block4RemoveTimer -= dt;
      if (_block4RemoveTimer <= 0.0) {
        game.blocks.remove(_block4);
        _block4?.removeFromParent();
        _block4 = null;
        _block4RemoveStarted = false;
      }
    }

    // 9) TRIGGER
    if (!_bigWallSpawned &&
        _block3 != null &&
        !_doorSliding &&
        !_bigWallActive) {
      final playerCenterX = pl.position.x + pl.size.x * 0.5;
      final doorCenterX = _doorX + 28.0;
      final distToDoor = (playerCenterX - doorCenterX).abs();
      final inAir = !pl.grounded;
      final movingRight = game.right || pl.vy < -50.0;

      if (inAir && movingRight && distToDoor <= _nearDoorDist) {
        _bigWallSpawned = true;
        _bigWallRising = true;
        _bigWallRiseTimer = 0.0;
        _bigWallBaseY = game.groundY - _bigWallH;
        _bigWallActive = true;

        _bigWall = FloorBlock(
          baseX: _doorBaseX,
          baseY: _bigWallBaseY + _bigWallRise,
          baseWidth: _bigWallW,
          height: _bigWallH,
          showSteps: false,
          theme: FloorTheme.darkBrown,
        );
        _bigWall!.visible = true;
        game.blocks.add(_bigWall!);
        game.add(_bigWall!);

        _doorSliding = true;
        _doorSlideProgress = 0.0;
        _doorBaseX = game.finishDoor!.position.x;
        _doorFinalX = _doorBaseX + _doorSlideDistance;

        // Qahramon yangi eshikkacha bora olishi uchun chegarani kengaytirish
        game.maxPlayerX = _doorFinalX + _maxXMargin;

        game.onBanner?.call('Katta devor chiqdi! 2 soniya...');
      }
    }

    if (_bigWallSpawned && _bigWallRising && _bigWall != null) {
      _bigWallRiseTimer += dt;
      final progress = (_bigWallRiseTimer / _bigWallRiseTime).clamp(0.0, 1.0);
      _bigWall!.position.y = _bigWallBaseY + _bigWallRise * (1 - progress);

      if (progress >= 1.0) {
        _bigWallRising = false;
        _bigWallTimer = _bigWallLife;

        if (!_block5SpawnScheduled && !_block5Spawned) {
          _block5SpawnScheduled = true;
          _block5SpawnTimer = _block5SpawnDelay;
        }
      }
    }

    if (_bigWallSpawned &&
        _bigWallActive &&
        !_bigWallRising &&
        !_bigWallSinking) {
      _bigWallTimer -= dt;
      if (_bigWallTimer <= 0.0) {
        _bigWallSinking = true;
        _bigWallSinkTimer = 0.0;
        _bigWallActive = false;
      }
    }

    if (_bigWallSpawned && _bigWallSinking && _bigWall != null) {
      _bigWallSinkTimer += dt;
      final progress = (_bigWallSinkTimer / _bigWallSinkTime).clamp(0.0, 1.0);
      _bigWall!.position.y = _bigWallBaseY + _bigWallSinkDepth * progress;

      if (progress >= 1.0) {
        _bigWallSinking = false;
        _bigWall!.visible = false;
        game.blocks.remove(_bigWall);
        _bigWall?.removeFromParent();
        _bigWall = null;
        game.onBanner?.call('Katta devor yo\'qoldi!');
      }
    }

    if (_doorSliding && game.finishDoor != null) {
      _doorSlideProgress += (dt * _doorSlideSpeed / _doorSlideDistance)
          .clamp(0.0, 1.0)
          .toDouble();
      _doorSlideProgress = _doorSlideProgress.clamp(0.0, 1.0);
      final double newX = _doorBaseX + _doorSlideDistance * _doorSlideProgress;
      game.finishDoor!.position = Vector2(newX, _doorY);

      if (_doorSlideProgress >= 1.0) {
        _doorSliding = false;
        _doorMoved = true;
        game.finishDoor!.position = Vector2(_doorFinalX, _doorY);
      }
    }

    // Block5 spawn
    if (_block5SpawnScheduled && !_block5Spawned) {
      _block5SpawnTimer -= dt;
      if (_block5SpawnTimer <= 0.0) {
        _block5Spawned = true;
        if (_block3 != null) {
          final bx = _block3!.position.x + _block5OffsetX;
          final by = _block3!.position.y + _block5OffsetY;
          _block5 = FloorBlock(
            baseX: bx,
            baseY: by,
            baseWidth: _block5W,
            height: _block5H,
            showSteps: false,
            theme: FloorTheme.classic,
          );
          game.blocks.add(_block5!);
          game.add(_block5!);
          game.onBanner?.call('Block5 chiqdi! Ustiga sakrang!');
        }
      }
    }

    // Block5 ustiga chiqsa → Block3 yo'qoladi + Block6 spawn
    if (_block5 != null && !_onBlock5) {
      if (_isOnTopOf(pl, _block5)) {
        _onBlock5 = true;
        _block3FadeStarted = true;
        _block3FadeTimer = _block3FadeDelay;

        if (!_block6SpawnScheduled && !_block6Spawned) {
          _block6SpawnScheduled = true;
          _block6SpawnTimer = _block6SpawnDelay;
        }
      }
    }

    if (_block3FadeStarted && _block3 != null) {
      _block3FadeTimer -= dt;
      if (_block3FadeTimer <= 0.0) {
        game.blocks.remove(_block3);
        _block3?.removeFromParent();
        _block3 = null;
        _block3FadeStarted = false;
        game.onBanner?.call('Block3 yo\'qoldi!');
      }
    }

    // ===== Block6 spawn =====
    if (_block6SpawnScheduled && !_block6Spawned) {
      _block6SpawnTimer -= dt;
      if (_block6SpawnTimer <= 0.0) {
        _block6Spawned = true;
        if (_block5 != null) {
          // O'ng uchi _doorX ga teng (platforma chap chegarasi)
          final bx = _doorX - _block6W;
          // Block6 usti platforma usti bilan bir tekisda (groundY = 445),
          // aks holda qahramon burchakka tiqilib qoladi
          final by = game.groundY;
          _block6 = FloorBlock(
            baseX: bx,
            baseY: by,
            baseWidth: _block6W,
            height: _block6H,
            showSteps: false,
            theme: FloorTheme.classic,
          );
          game.blocks.add(_block6!);
          game.add(_block6!);
          game.onBanner?.call('Block6 chiqdi! Ustiga sakrang!');
        }
      }
    }

    // Block6 ustiga chiqsa → Block5 0.5s keyin yo'qoladi
    if (_block6 != null && !_block5FadeStarted) {
      if (_isOnTopOf(pl, _block6)) {
        _block5FadeStarted = true;
        _block5FadeTimer = _block5FadeDelay; // 0.5s
      }
    }

    if (_block5FadeStarted && _block5 != null) {
      _block5FadeTimer -= dt;
      if (_block5FadeTimer <= 0.0) {
        game.blocks.remove(_block5);
        _block5?.removeFromParent();
        _block5 = null;
        _block5FadeStarted = false;
        game.onBanner?.call('Block5 yo\'qoldi!');
      }
    }
  }
}