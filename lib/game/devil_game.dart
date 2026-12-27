import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/pixel_skin.dart';
import '../zones/zone_base.dart';
import '../zones/zone_1.dart';
import '../zones/zone_10.dart';
import '../zones/zone_11.dart';
import '../zones/zone_12.dart';
import '../zones/zone_2.dart';
import '../zones/zone_3.dart';
import '../zones/zone_4.dart';
import '../zones/zone_5.dart';
import '../zones/zone_6.dart';
import '../zones/zone_7.dart';
import '../zones/zone_8.dart';
import '../zones/zone_9.dart';
import 'blocks.dart';
import 'entities.dart';
import 'hero.dart';

class DevilPixelGame extends FlameGame {
  PixelSkin skin;
  final int zone;
  final void Function(String msg)? onBanner;
  final VoidCallback? onZoneFinished;

  DevilPixelGame({
    required this.skin,
    required this.zone,
    this.onBanner,
    this.onZoneFinished,
  });

  late AnimatedHero player;
  late FinishDoorComponent finishDoor;
  ZoneBase? _zoneController;

  TempWallComponent? z2Wall;
  FloorBlock? z3Wall;

  final Random _rng = Random();
  final List<FloorBlock> blocks = [];
  final List<InteractiveMinecraftTree> trees = [];
  final List<SpearBolt> _spears = [];
  final List<SpearPort> _ports = [];
  final List<MysteryBox> _boxes = [];

  double _spearCooldown = 0;
  bool left = false;
  bool right = false;
  bool frozen = false;
  bool reversed = false;
  double speedMult = 1.0;
  double maxPlayerX = 1200.0;
  bool enteringDoor = false;
  bool finished = false;
  bool _winTriggered = false;

  final double groundY = 445;
  final Vector2 startPos = Vector2(70, 341);

  late final FocusNode _focusNode;
  late final TextInputListener _keyListener;

  void setSkin(PixelSkin s) {
    skin = s;
    if (isMounted) player.applySkin(s);
  }

  @override
  Color backgroundColor() {
    if (zone == 3 || zone == 4) {
      return const Color(0xFF3B2412);
    }
    return const Color(0xFFE5A50A);
  }

  @override
  Future<void> onLoad() async {
    // 1) Klaviatura listener
    _focusNode = FocusNode();
    _keyListener = TextInputListener(
      onKeyEvent: _onKeyEvent,
      focusNode: _focusNode,
    );
    add(_keyListener);

    // 2) AVVAL player — keyin zoneController
    player = AnimatedHero(skin: skin)..position = startPos.clone();
    add(player);

    // 3) Zona controller (endilikda game.player tayyor)
    _zoneController = _createZoneController();
    _zoneController!.load();

    // 4) Kamera
    camera.follow(player);
  }

  @override
  void onRemove() {
    _keyListener.removeFromParent();
    _focusNode.dispose();
    super.onRemove();
  }

  void _onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    left =
        keysPressed.contains(LogicalKeyboardKey.keyA) ||
        keysPressed.contains(LogicalKeyboardKey.arrowLeft);
    right =
        keysPressed.contains(LogicalKeyboardKey.keyD) ||
        keysPressed.contains(LogicalKeyboardKey.arrowRight);

    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.space ||
            event.logicalKey == LogicalKeyboardKey.keyW)) {
      player.jump();
    }
  }

  ZoneBase _createZoneController() {
    switch (zone) {
      case 1:
        return Zone1Controller(this);
      case 2:
        return Zone2Controller(this);
      case 3:
        return Zone3Controller(this);
      case 4:
        return Zone4Controller(this);
      case 5:
        return Zone5Controller(this);
      case 6:
        return Zone6Controller(this);
      case 7:
        return Zone7Controller(this);
      case 8:
        return Zone8Controller(this);
      case 9:
        return Zone9Controller(this);
      case 10:
        return Zone10Controller(this);
      case 11:
        return Zone11Controller(this);
      case 12:
        return Zone12Controller(this);
      default:
        return Zone1Controller(this);
    }
  }

  bool isGroundSolidAt(double footX, double footY) {
    if (footY < groundY - 6 || footY > groundY + 20) return false;
    for (final blk in blocks) {
      if (blk.visible && !blk.falling && blk.size.x > 0) {
        if (footX >= blk.position.x && footX <= blk.position.x + blk.size.x) {
          return true;
        }
      }
    }
    return false;
  }

  double? getTreeTopSurfaceUnder(
    double leftFoot,
    double rightFoot,
    double centerFoot,
    double prevBottom,
    double nextBottom,
  ) {
    for (final t in trees) {
      if (t.broken) continue;
      final r = t.canopyWalkRect;
      final overX =
          (centerFoot >= r.left && centerFoot <= r.right) ||
          (leftFoot >= r.left && leftFoot <= r.right) ||
          (rightFoot >= r.left && rightFoot <= r.right);
      if (overX && prevBottom <= r.top + 14 && nextBottom >= r.top) {
        return r.top;
      }
    }
    return null;
  }

  void freeze2s() {
    frozen = true;
    onBanner?.call('2 soniya muzlatildi!');
    Future.delayed(const Duration(seconds: 2), () => frozen = false);
  }

  void reverse4s() {
    reversed = true;
    onBanner?.call('4 soniya tugmalar teskari!');
    Future.delayed(const Duration(seconds: 4), () => reversed = false);
  }

  void startDoorEnterAnimation() {
    if (enteringDoor || finished) return;
    enteringDoor = true;
    finishDoor.isOpen = true;
    player.vy = 0;
  }

  void respawnPlayer() {
    if (finished) return;
    frozen = false;
    reversed = false;
    speedMult = 1.0;
    enteringDoor = false;
    _winTriggered = false;
    player.position = startPos.clone();
    player.vy = 0;
    player.scaleFactor = 1.0;
    player.opacity = 1.0;

    for (final t in trees) {
      t.restoreTree();
    }

    _zoneController?.reset();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _zoneController?.update(dt);

    if (enteringDoor && !finished) {
      final targetX =
          finishDoor.position.x + finishDoor.size.x * 0.5 - player.size.x * 0.5;
      player.position.x +=
          (targetX - player.position.x) * (dt * 8.0).clamp(0.0, 1.0);
      player.animTimer += dt * 1.4;
      player.scaleFactor = (player.scaleFactor - dt * 1.65).clamp(0.1, 1.0);
      player.opacity = (player.opacity - dt * 1.85).clamp(0.0, 1.0);

      if (finishDoor.openProgress >= 0.95 && player.opacity <= 0.08) {
        finished = true;
        if (!_winTriggered) {
          _winTriggered = true;
          onZoneFinished?.call();
        }
      }
      return;
    }

    if (_ports.isNotEmpty && !finished) {
      _spearCooldown += dt;
      if (_spearCooldown >= (zone == 5 ? 1.15 : 1.75)) {
        _spearCooldown = 0;
        for (final p in _ports) {
          final bolt = SpearBolt(
            position: Vector2(
              p.position.x + (p.dirX > 0 ? 22 : -18),
              p.position.y + 11,
            ),
            dirX: p.dirX,
          );
          _spears.add(bolt);
          add(bolt);
        }
      }
    }

    final pRect = Rect.fromLTWH(
      player.position.x,
      player.position.y,
      player.size.x,
      player.size.y,
    );
    final fRect = Rect.fromLTWH(
      finishDoor.position.x,
      finishDoor.position.y,
      finishDoor.size.x,
      finishDoor.size.y,
    );

    for (final b in List<MysteryBox>.from(_boxes)) {
      if (!b.opened &&
          pRect.overlaps(
            Rect.fromLTWH(b.position.x, b.position.y, b.size.x, b.size.y),
          )) {
        b.opened = true;
        b.removeFromParent();
        if (_rng.nextBool()) {
          speedMult = 1.35;
          onBanner?.call('Sovg\'a! 3s tezlik oshdi!');
          Future.delayed(const Duration(seconds: 3), () => speedMult = 1.0);
        } else {
          reverse4s();
          onBanner?.call('Sovg\'a o\'rniga TROLL! Boshqaruv teskari!');
        }
      }
    }

    for (final bolt in List<SpearBolt>.from(_spears)) {
      bolt.position.x += bolt.dirX * 320 * dt;
      if (pRect.overlaps(
        Rect.fromLTWH(
          bolt.position.x,
          bolt.position.y,
          bolt.size.x,
          bolt.size.y,
        ),
      )) {
        respawnPlayer();
        return;
      }
      if (bolt.position.x < -80 || bolt.position.x > 1450) {
        bolt.removeFromParent();
        _spears.remove(bolt);
      }
    }

    final canFinish = _zoneController?.canFinish ?? true;
    if (!enteringDoor && !finished && canFinish && pRect.overlaps(fRect)) {
      startDoorEnterAnimation();
    }
  }
}

class TextInputListener extends Component {
  final void Function(KeyEvent, Set<LogicalKeyboardKey>) onKeyEvent;
  final FocusNode focusNode;

  TextInputListener({required this.onKeyEvent, required this.focusNode});

  @override
  void onLoad() {
    HardwareKeyboard.instance.addHandler(_handleKey);
    focusNode.requestFocus();
  }

  @override
  void onRemove() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    super.onRemove();
  }

  bool _handleKey(KeyEvent event) {
    onKeyEvent(event, HardwareKeyboard.instance.logicalKeysPressed);
    return false;
  }
}