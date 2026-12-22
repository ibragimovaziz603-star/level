import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/pixel_skin.dart';
import '../skins/sprites.dart';
import 'devil_game.dart';
import 'painters.dart';

class AnimatedHero extends PositionComponent with HasGameReference<DevilPixelGame> {
  PixelSkin skin;
  double vy = 0;
  bool grounded = false;
  bool facingRight = true;
  double animTimer = 0;
  double scaleFactor = 1.0;
  double opacity = 1.0;
  double clock = 0;

  AnimatedHero({required this.skin}) : super(size: _sizeFor(skin));

  static Vector2 _sizeFor(PixelSkin s) {
    if (s.kind == 'fezot') return Vector2(FezotSprite.heroW, FezotSprite.heroH);
    final sp = kSprites[s.kind];
    if (sp != null) return Vector2(sp.heroW, sp.heroH);
    return Vector2(48, 48);
  }

  void applySkin(PixelSkin s) {
    final bottom = position.y + size.y;
    skin = s;
    size = _sizeFor(s);
    position.y = bottom - size.y;
  }

  void jump() {
    if (grounded && !game.frozen && !game.finished && !game.enteringDoor) {
      vy = -335;
      grounded = false;
    }
  }

  // ===== QATTIQ JISMLAR: pol bloklari + z2 devori + z3 devori =====
  Iterable<Rect> _solidRects() sync* {
    for (final blk in game.blocks) {
      if (blk.visible && !blk.falling && blk.size.x > 0) {
        yield Rect.fromLTWH(blk.position.x, blk.position.y, blk.size.x, blk.size.y);
      }
    }
    final wall = game.z2Wall;
    if (wall != null && wall.active) {
      yield Rect.fromLTWH(wall.position.x, wall.position.y, wall.size.x, wall.size.y);
    }
    final z3w = game.z3Wall;
    if (z3w != null && z3w.visible && !z3w.falling) {
      yield Rect.fromLTWH(z3w.position.x, z3w.position.y, z3w.size.x, z3w.size.y);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    PixelCharacterPainter(
      skin: skin,
      walkPhase: animTimer * 4.5,
      facingRight: facingRight,
      scaleFactor: scaleFactor,
      opacity: opacity,
      clock: clock,
      airborne: !grounded,
    ).paint(canvas, Size(size.x, size.y));
  }

  @override
  void update(double dt) {
    super.update(dt);
    clock += dt;
    if (game.frozen || game.finished || game.enteringDoor) return;

    double dir = 0;
    if (game.left) dir -= 1;
    if (game.right) dir += 1;
    if (game.reversed) dir = -dir;

    if (dir != 0) {
      facingRight = dir > 0;
      animTimer += dt;
    } else {
      animTimer = 0;
    }

    // ============ 1) GORIZONTAL: devorga urilganda TO'XTAYDI ============
    var nextX = (position.x + dir * 215 * game.speedMult * dt)
        .clamp(10.0, game.maxPlayerX)
        .toDouble();

    if (dir != 0) {
      for (final r in _solidRects()) {
        final test = Rect.fromLTWH(nextX, position.y, size.x, size.y);
        if (test.overlaps(r)) {
          // devor ichiga kirmaslik uchun yopishib to'xtatamiz
          nextX = dir > 0 ? r.left - size.x : r.right;
        }
      }
    }
    position.x = nextX;

    // ============ 2) VERTIKAL: qattiq sirt TEPASIGA o'rnatiladi ============
    vy += 940 * dt;
    final prevBottom = position.y + size.y;
    position.y += vy * dt;
    final nextBottom = position.y + size.y;

    final leftFoot = position.x + size.x * 0.25;
    final rightFoot = position.x + size.x * 0.75;
    final centerFoot = position.x + size.x * 0.5;

    bool landed = false;

    if (vy >= 0) {
      // Daraxt boshi + barcha blok tepalari orasidan eng yuqorisini olamiz
      double? surfaceY =
          game.getTreeTopSurfaceUnder(leftFoot, rightFoot, centerFoot, prevBottom, nextBottom);

      for (final blk in game.blocks) {
        if (!blk.visible || blk.falling || blk.size.x <= 0) continue;
        final top = blk.position.y;
        final overlapX =
            rightFoot >= blk.position.x && leftFoot <= blk.position.x + blk.size.x;
        if (overlapX && prevBottom <= top + 1.0 && nextBottom >= top) {
          surfaceY = surfaceY == null ? top : min(surfaceY, top);
        }
      }

      if (surfaceY != null) {
        position.y = surfaceY - size.y;
        vy = 0;
        grounded = true;
        landed = true;
      }
    }

    if (!landed) {
      grounded = false;

      // Trap qayta tiklanib, o'yinchi blok ICHIDA qolsa — uni chiqaramiz
      final pRect = Rect.fromLTWH(position.x, position.y, size.x, size.y);
      for (final r in _solidRects()) {
        if (pRect.overlaps(r)) {
          if (prevBottom <= r.top + 24) {
            // oyoq tepaga yaqin — yuqoriga ko'taramiz
            position.y = r.top - size.y;
            vy = 0;
            grounded = true;
          } else {
            // yon devordan eng yaqin tomonga itamiz
            final pushLeft = pRect.right - r.left;
            final pushRight = r.right - pRect.left;
            if (pushLeft < pushRight) {
              position.x = r.left - size.x;
            } else {
              position.x = r.right;
            }
          }
          break;
        }
      }
    }

    if (position.y > 760) {
      game.respawnPlayer();
    }
  }
}