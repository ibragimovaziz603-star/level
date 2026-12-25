import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

/// ZONA 9
/// 1) User eshikka yetadi -> teleport bilan qaytadi
/// 2) Harakat qilsa yer sinadi (chapdagi xavfsiz joy qoladi)
/// 3) 2s dan keyin yer butunlay qaytadi va boshqa sinmaydi
/// 4) User 4-5 metr o‘ngga yurgach oldida Block1 chiqadi
/// 5) Block1 dan 0.5s keyin yer yana sinadi
class Zone9Controller extends ZoneBase {
  Zone9Controller(super.game);

  static const double _doorX = 1120.0;
  static const double _doorY = 445.0 - 76.0;

  static const double _triggerDist = 46.0;
  static const double _animDur = 0.85;

  // 1-bosqich: chapdagi xavfsiz yer
  static const double _safeFloorW = 70.0;
  static const double _collapseDelay1 = 0.30;
  static const double _restoreDelay1 = 2.00;

  // 2-bosqich: Block1
  static const double _block1W = 110.0;
  static const double _block1H = 28.0;
  static const double _block1Offset = 80.0;
  static const double _walkTriggerX = 420.0;
  static const double _collapseDelay2 = 0.50;

  bool _triggered = false;
  double _animT = 0.0;
  Vector2? _fromPos;
  final Vector2 _toPos = Vector2(70, 341);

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

  late FloorBlock _floorSafe;
  late FloorBlock _floorCollapse;
  late FloorBlock _floorRight;

  FloorBlock? _block1;

  @override
  void load() {
    final gy = game.groundY;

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

    game.maxPlayerX = 1160.0;

    _resetAll();
  }

  void _resetAll() {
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

    if (_block1 != null) {
      game.blocks.remove(_block1);
      _block1?.removeFromParent();
      _block1 = null;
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

  @override
  bool get canFinish => false;

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;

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

    // 3) 1-bosqich: harakat qilsa yer sinadi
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

    // 1-bosqich: 2s dan keyin butunlay qaytadi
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

    // 4) 2-bosqich: user 4-5 metr yurgach qattiq Block1 chiqadi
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

    // 5) Block1 dan 0.5s keyin yer yana sinadi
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
  }
}