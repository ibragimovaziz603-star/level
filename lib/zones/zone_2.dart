import 'package:flame/components.dart';
import '../game/devil_game.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import 'zone_base.dart';

class Zone2Controller extends ZoneBase {
  Zone2Controller(super.game);

  int stage = 0;
  double _recoverTimer = 0;

  @override
  bool get canFinish => stage >= 6;

  @override
  void load() {
    const defs = [
      (0.0, 72.0),
      (72.0, 83.0),
      (155.0, 80.0),
      (235.0, 2165.0),
    ];
    for (final (bx, bw) in defs) {
      final blk = FloorBlock(
        baseX: bx,
        baseY: game.groundY,
        baseWidth: bw,
        height: 700,
        showSteps: true,
      );
      game.blocks.add(blk);
      game.add(blk);
    }

    game.finishDoor = FinishDoorComponent(
      position: Vector2(820, game.groundY - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);

    game.z2Wall = TempWallComponent(
      position: Vector2(72, game.groundY - 175),
      size: Vector2(36, 175),
      onExpired: () {
        for (final b in game.blocks) {
          b.restoreGeometry();
        }
        game.onBanner?.call('Zabor ketdi va yer qaytdi!');
      },
    );
    game.add(game.z2Wall!);
  }

  void _restoreFirstGapOnly() {
    if (game.blocks.length > 2) {
      game.blocks[1].restoreGeometry();
      game.blocks[2].visible = false;
      game.blocks[2].falling = false;
    }
  }

  void _hideWallSideGround() {
    if (game.blocks.length > 2) {
      game.blocks[1].visible = false;
      game.blocks[1].falling = false;
      game.blocks[2].visible = false;
      game.blocks[2].falling = false;
    }
  }

  @override
  void reset() {
    stage = 0;
    _recoverTimer = 0;
    for (final b in game.blocks) {
      b.restoreGeometry();
    }
    game.finishDoor.position = Vector2(820, game.groundY - 76);
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    game.z2Wall?.active = false;
    game.z2Wall?.timer = 0;
  }

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;

    final centerX = game.player.position.x + game.player.size.x * 0.5;

    if (stage == 0 && centerX >= game.finishDoor.position.x - 30) {
      stage = 1;
      game.finishDoor.position = Vector2(18, game.groundY - 76);
      game.onBanner?.call('Eshik chap tomonda paydo bo\'ldi!');
    }

    if (stage == 1 && centerX <= 270 && game.blocks.length > 2) {
      stage = 2;
      game.blocks[2].visible = false;
      game.onBanner?.call('Oldingizda yer yo\'qoldi!');
    }

    if (stage == 2 && !game.player.grounded && centerX >= 140 && centerX <= 295 && game.blocks.length > 1) {
      stage = 3;
      _recoverTimer = 1.2;
      game.blocks[1].triggerFallAnim();
      game.onBanner?.call('2-sinish kattaroq sindi! 1.2s da qaytadi...');
    }

    if (stage == 3) {
      _recoverTimer -= dt;
      if (_recoverTimer <= 0) {
        stage = 4;
        _restoreFirstGapOnly();
        game.onBanner?.call('Yer 1-chuqur holatiga qaytdi!');
      }
    }

    if (stage == 4 && !game.player.grounded && centerX >= 135 && centerX <= 290) {
      stage = 5;
      _hideWallSideGround();
      game.z2Wall?.spawnFor(1.5);
      game.onBanner?.call('Zabor chiqdi va yer yo\'qoldi! 1.5s...');
    }

    final wallGone = !(game.z2Wall?.active ?? false);
    if (stage == 5 &&
        wallGone &&
        centerX <= game.finishDoor.position.x + game.finishDoor.size.x + 36) {
      stage = 6;
      game.finishDoor.position = Vector2(1060, game.groundY - 76);
      game.onBanner?.call('Eshik yana o\'ng tomonga qaytib qoldi! Oxirigacha yuguring!');
    }
  }
}