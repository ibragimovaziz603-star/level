import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../main.dart';

/// Yerdagi kichik qizil tugma. Boshida yashirin, o'yinchi yaqinlashganda
/// yerdan ko'tariladi, ustiga bosilganda pastga cho'kadi.
class FloorButton extends PositionComponent {
  final int index;
  bool revealed = false;
  bool pressed = false;
  double reveal = 0; // 0 = yashirin, 1 = to'liq chiqqan
  double press = 0; // 0 = bosilmagan, 1 = to'liq bosilgan

  FloorButton({
    required this.index,
    required double centerX,
    required double groundY,
  }) : super(
          position: Vector2(centerX - 13, groundY - 10),
          size: Vector2(26, 10),
        );

  double get centerX => position.x + size.x / 2;

  void resetState() {
    revealed = false;
    pressed = false;
    reveal = 0;
    press = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (revealed) reveal = min(1.0, reveal + dt * 9);
    if (pressed) {
      press = min(1.0, press + dt * 12);
    } else {
      press = max(0.0, press - dt * 6);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (reveal <= 0) return;

    final baseH = 4.0 * reveal;
    final capH = 6.0 * reveal * (1.0 - 0.65 * press);
    final capW = 18.0;
    final capX = (size.x - capW) / 2;
    final capY = size.y - baseH - capH;

    // Qora asos
    canvas.drawRect(
      Rect.fromLTWH(0, size.y - baseH, size.x, baseH),
      Paint()..color = const Color(0xFF09090B),
    );
    canvas.drawRect(
      Rect.fromLTWH(1, size.y - baseH, size.x - 2, baseH * 0.5),
      Paint()..color = const Color(0xFF27272A),
    );

    // Qizil tugma
    canvas.drawRect(
      Rect.fromLTWH(capX - 1, capY - 1, capW + 2, capH + 1),
      Paint()..color = const Color(0xFF000000),
    );
    canvas.drawRect(
      Rect.fromLTWH(capX, capY, capW, capH),
      Paint()..color = const Color(0xFFDC2626),
    );
    if (capH > 2) {
      canvas.drawRect(
        Rect.fromLTWH(capX + 1, capY, capW - 2, 1.5),
        Paint()..color = const Color(0xFFF87171),
      );
    }
  }
}

class Zone4Controller {
  final DevilPixelGame game;
  Zone4Controller(this.game);

  // Tugmalar joylashuvi (x markazi)
  static const List<double> buttonXs = [248.0, 376.0, 560.0];
  // O'yinchi tugmaga shu masofagacha yaqinlashganda tugma chiqadi
  static const double revealDistance = 60.0;
  // Tugma ustiga bosilgan hisoblanadigan masofa
  static const double pressDistance = 12.0;
  // Eshik x (chap chekka)
  static const double doorX = 1432.0;

  final List<FloorButton> buttons = [];

  bool get canFinish => true;

  void load() {
    // Eshik o'ngga ko'chdi, shuning uchun o'yinchi chegarasini kengaytiramiz
    game.maxPlayerX = 1480.0;

    // Qora yer
    final floor = FloorBlock(
      baseX: 0,
      baseY: game.groundY,
      baseWidth: 2400,
      height: 700,
      showSteps: false,
      theme: FloorTheme.darkBrown,
    );
    game.blocks.add(floor);
    game.add(floor);

    // Yashil eshik (belgilangan joyda, o'ng chetda)
    game.finishDoor = FinishDoorComponent(
      position: Vector2(doorX, game.groundY - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);

    // 3 ta yashirin tugma
    for (int i = 0; i < buttonXs.length; i++) {
      final b = FloorButton(
        index: i,
        centerX: buttonXs[i],
        groundY: game.groundY,
      );
      buttons.add(b);
      game.add(b);
    }
  }

  void reset() {
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    for (final b in buttons) {
      b.resetState();
    }
  }

  void update(double dt) {
    if (game.finished) return;
    final p = game.player;
    final footX = p.position.x + p.size.x * 0.5;

    for (final b in buttons) {
      final d = (footX - b.centerX).abs();

      // Yaqinlashganda tugma chiqadi (hammasi birdaniga emas)
      if (!b.revealed && d < revealDistance) {
        b.revealed = true;
      }

      // Ustiga bosilganda
      final nowPressed = b.revealed && p.grounded && d < pressDistance;
      if (nowPressed && !b.pressed) {
        _onPressed(b.index);
      }
      b.pressed = nowPressed;
    }
  }

  void _onPressed(int index) {
    // Tugma bosilganda nima bo'lishini shu yerga yozing
    // (masalan: nayza otiladi, pol tushadi, ...).
  }
}