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

    final prevX = position.x;
    final nextX = (position.x + dir * 215 * game.speedMult * dt)
        .clamp(10.0, game.maxPlayerX)
        .toDouble();

    final wall = game.z2Wall;
    if (wall != null && wall.active) {
      final wRect = Rect.fromLTWH(wall.position.x, wall.position.y, wall.size.x, wall.size.y);
      final nextRect = Rect.fromLTWH(nextX, position.y, size.x, size.y);
      if (nextRect.overlaps(wRect)) {
        position.x = prevX;
      } else {
        position.x = nextX;
      }
    } else {
      final z3w = game.z3Wall;
      if (z3w != null && z3w.visible && !z3w.falling) {
        final wRect = Rect.fromLTWH(z3w.position.x, z3w.position.y, z3w.size.x, z3w.size.y);
        final nextRect = Rect.fromLTWH(nextX, position.y, size.x, size.y);
        if (nextRect.overlaps(wRect)) {
          position.x = prevX;
        } else {
          position.x = nextX;
        }
      } else {
        position.x = nextX;
      }
    }

    vy += 940 * dt;
    final prevBottom = position.y + size.y;
    position.y += vy * dt;
    final nextBottom = position.y + size.y;

    final leftFoot = position.x + size.x * 0.25;
    final rightFoot = position.x + size.x * 0.75;
    final centerFoot = position.x + size.x * 0.5;

    final treeTop = vy >= 0
        ? game.getTreeTopSurfaceUnder(leftFoot, rightFoot, centerFoot, prevBottom, nextBottom)
        : null;

    final hasFloorUnder = vy >= 0 &&
        prevBottom <= game.groundY + 14 &&
        nextBottom >= game.groundY &&
        (game.isGroundSolidAt(leftFoot, game.groundY) ||
            game.isGroundSolidAt(rightFoot, game.groundY) ||
            game.isGroundSolidAt(centerFoot, game.groundY));

    if (treeTop != null) {
      position.y = treeTop - size.y;
      vy = 0;
      grounded = true;
    } else if (hasFloorUnder) {
      position.y = game.groundY - size.y;
      vy = 0;
      grounded = true;
    } else {
      grounded = false;
    }

    if (position.y > 760) {
      game.respawnPlayer();
    }
  }
}