import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/devil_game.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

class Zone1Controller extends ZoneBase {
  Zone1Controller(super.game);

  // ===== Yopiq xona: shift va yon devorlar =====
  static const double _roomLeft = 20.0; // chap devorning ichki qirrasi
  static const double _roomRight = 1250.0; // o'ng devorning ichki qirrasi
  static const double _roomHeight = 235.0; // yerdan shiftgacha balandlik
  static const Color _wallColor = Color(0xFF050505);

  bool _secondTrapActive = false;
  bool _secondTrapCompleted = false;
  double _secondTrapTimer = 0;

  @override
  void load() {
    const defs = [
      (0.0, 240.0),
      (240.0, 85.0),
      (325.0, 140.0),
      (465.0, 180.0),
      (645.0, 1755.0),
    ];
    for (final (bx, bw) in defs) {
      final blk = FloorBlock(
        baseX: bx,
        baseY: game.groundY,
        baseWidth: bw,
        height: 700,
        showSteps: false,
      );
      game.blocks.add(blk);
      game.add(blk);
    }

    game.finishDoor = FinishDoorComponent(
      position: Vector2(840, game.groundY - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);

    // Devorlar yer bloklaridan KEYIN qo'shiladi — shuning uchun
    // blocks[1] va blocks[3] indekslari o'zgarmaydi.
    _buildRoom();
  }

  /// Tepa va yon tomonlarni qora devor bilan yopadi (xona ko'rinishi).
  void _buildRoom() {
    final gy = game.groundY;
    final ceilingY = gy - _roomHeight;

    // Shift — faqat ko'rinish (o'yinchi unga yetmaydi)
    game.add(
      RectangleComponent(
        position: Vector2(-3000.0, -3000.0),
        size: Vector2(8000.0, 3000.0 + ceilingY),
        paint: Paint()..color = _wallColor,
        priority: 1,
      ),
    );

    // Chap va o'ng devorlar — qattiq (o'yinchi ichiga kira olmaydi)
    FloorBlock wall(double x, double w) {
      final top = ceilingY - 100.0; // shift bilan birlashib ketadi
      final b = FloorBlock(
        baseX: x,
        baseY: top,
        baseWidth: w,
        height: gy + 700.0 - top,
        showSteps: false,
      );
      game.blocks.add(b);
      game.add(b);
      return b;
    }

    wall(-400.0, _roomLeft + 400.0);
    wall(_roomRight, 800.0);
  }

  @override
  void reset() {
    _secondTrapActive = false;
    _secondTrapCompleted = false;
    _secondTrapTimer = 0;
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    if (game.blocks.length > 3) {
      game.blocks[3].restoreGeometry();
    }
  }

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;

    final centerX = game.player.position.x + game.player.size.x * 0.5;

    if (centerX >= 235 && game.blocks.length > 1) {
      game.blocks[1].visible = false;
    }

    if (!_secondTrapActive && !_secondTrapCompleted && centerX >= 445 && game.blocks.length > 3) {
      _secondTrapActive = true;
      _secondTrapTimer = 1.5;
      game.blocks[3].visible = false;
      game.onBanner?.call('Yo\'lak ochildi! 1.5 soniyadan keyin qaytadi...');
    }

    if (_secondTrapActive) {
      _secondTrapTimer -= dt;
      if (_secondTrapTimer <= 0) {
        _secondTrapActive = false;
        _secondTrapCompleted = true;
        if (game.blocks.length > 3) {
          game.blocks[3].restoreGeometry();
        }
        game.onBanner?.call('Yo\'lak o\'z holiga qaytdi! Ustidan yurib o\'ting!');
      }
    }
  }
}