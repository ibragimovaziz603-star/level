import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../game/blocks.dart';
import '../game/entities.dart';
import '../game/hero.dart';
import 'zone_base.dart';

class FloorButton extends PositionComponent {
  final int index;
  bool revealed = false;
  bool pressed = false;
  double reveal = 0;
  double press = 0;

  // Yer bilan birga tushish uchun
  bool falling = false;
  double fallVy = 0;
  double alpha = 1.0;
  double _startY = 0;
  bool _hasStarted = false;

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
    falling = false;
    fallVy = 0;
    alpha = 1.0;
    if (_hasStarted) {
      position.y = _startY;
    }
  }

  void triggerFall() {
    if (falling) return;
    falling = true;
    fallVy = 30;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_hasStarted) {
      _startY = position.y;
      _hasStarted = true;
    }

    if (falling) {
      fallVy += 720 * dt;
      position.y += fallVy * dt;
      alpha = (alpha - dt * 1.5).clamp(0.0, 1.0);
      return;
    }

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
    if (reveal <= 0 || alpha <= 0) return;

    final baseH = 4.0 * reveal;
    final capH = 6.0 * reveal * (1.0 - 0.65 * press);
    final capW = 18.0;
    final capX = (size.x - capW) / 2;
    final capY = size.y - baseH - capH;
    final a = alpha.clamp(0.0, 1.0);

    canvas.drawRect(
      Rect.fromLTWH(0, size.y - baseH, size.x, baseH),
      Paint()..color = const Color(0xFF09090B).withAlpha((a * 255).round()),
    );
    canvas.drawRect(
      Rect.fromLTWH(1, size.y - baseH, size.x - 2, baseH * 0.5),
      Paint()..color = const Color(0xFF27272A).withAlpha((a * 255).round()),
    );

    canvas.drawRect(
      Rect.fromLTWH(capX - 1, capY - 1, capW + 2, capH + 1),
      Paint()..color = const Color(0xFF000000).withAlpha((a * 255).round()),
    );
    canvas.drawRect(
      Rect.fromLTWH(capX, capY, capW, capH),
      Paint()..color = const Color(0xFFDC2626).withAlpha((a * 255).round()),
    );
    if (capH > 2) {
      canvas.drawRect(
        Rect.fromLTWH(capX + 1, capY, capW - 2, 1.5),
        Paint()..color = const Color(0xFFF87171).withAlpha((a * 255).round()),
      );
    }
  }
}

class SpikeStrip extends PositionComponent {
  static const double spikeW = 12.0;
  static const double spikeH = 16.0;
  final int count;
  double rise = 0;
  bool triggered = false;

  SpikeStrip({required double x, required double groundY, required this.count})
      : super(
          position: Vector2(x, groundY - spikeH + 4),
          size: Vector2(count * spikeW, spikeH),
        );

  void resetState() {
    triggered = false;
    rise = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (triggered) rise = min(1.0, rise + dt * 10);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (rise <= 0) return;

    final visibleH = (spikeH * rise).roundToDouble();
    if (visibleH <= 0) return;

    final fill = Paint()
      ..color = const Color(0xFF202027)
      ..isAntiAlias = false;
    final highlight = Paint()
      ..color = const Color(0xFFB8B8C0)
      ..isAntiAlias = false;

    for (int i = 0; i < count; i++) {
      final x0 = i * spikeW;
      for (int row = 0; row < visibleH; row += 2) {
        final fromTop = row;
        final band = ((fromTop ~/ 2) + 1).clamp(1, 6).toDouble();
        final bandW = band * 2;
        final left = x0 + (spikeW - bandW) / 2;
        final y = size.y - visibleH + row;
        final h = min(2.0, visibleH - row);
        canvas.drawRect(Rect.fromLTWH(left, y, bandW, h), fill);

        if (bandW >= 4) {
          canvas.drawRect(
            Rect.fromLTWH(left, y, 2, h),
            highlight,
          );
        }
      }
    }
  }
}

class Zone4Controller extends ZoneBase {
  Zone4Controller(super.game);

  static const double _b1 = 248.0;
  static const double _b2 = 440.0;
  static const double _b3 = 700.0;
  static const List<double> buttonXs = [_b1, _b2, _b3];

  static const double _pitAx = 166.0;
  static const double _pitAw = 56.0;

  static const double _pitCw = 110.0;
  static const double _pitCx = _b2 - _pitCw / 2;

  static const double _pitBw = 110.0;
  static const double _pitBx = _b3 - _pitBw / 2;

  static const double _dropHeight = 90.0;
  static const double _dropMargin = 70.0;

  static const double revealDistance = 60.0;
  static const double pressDistance = 12.0;

  static const double _launch2 = -540.0;
  static const double _launch3 = -600.0;

  static const double doorX = 1432.0;

  static const double _firstDoorX = 900.0;
  // 1) Eshikni sal kechroq qochirish uchun masofani kattaroq qildik (130 -> 80)
  static const double _firstDoorTrigger = 80.0;
  bool _doorMoved = false;

  static const double _spikeX = 1090.0;
  static const int _spikeCount = 4;
  static const double _spikeTriggerX = 1010.0;

  static const double _pitDw = 90.0;
  static const double _pitDx = doorX - 170.0;
  static const double _pitDTrigger = 25.0;

  // 3) Yer balandligini sal kattartirish (700 -> 760)
  static const double _floorHeight = 760.0;

  final List<FloorButton> buttons = [];
  late FloorBlock _pitA;
  late FloorBlock _pitC;
  late FloorBlock _pitB;
  late FloorBlock _pitD;
  late SpikeStrip _spikes;
  bool _pitDDropped = false;

  bool _reverseActive = false;
  bool _pitAArmed = false;
  bool _pitADropped = false;
  bool _pitCArmed = false;
  bool _pitCDropped = false;
  bool _pitBArmed = false;
  bool _pitBDropped = false;

  @override
  bool get canFinish => true;

  @override
  void load() {
    game.add(
      RectangleComponent(
        position: Vector2(0, -500),
        size: Vector2(2400, 2000),
        paint: Paint()..color = const Color(0xFFF2AC00),
        priority: -1000,
      ),
    );

    game.maxPlayerX = 1480.0;

    FloorBlock mk(double x, double w) {
      final b = FloorBlock(
        baseX: x,
        baseY: game.groundY,
        baseWidth: w,
        height: _floorHeight,
        showSteps: false,
        theme: FloorTheme.darkBrown,
      );
      game.blocks.add(b);
      game.add(b);
      return b;
    }

    mk(0, _pitAx);
    _pitA = mk(_pitAx, _pitAw);
    mk(_pitAx + _pitAw, _pitCx - (_pitAx + _pitAw));
    _pitC = mk(_pitCx, _pitCw);
    mk(_pitCx + _pitCw, _pitBx - (_pitCx + _pitCw));
    _pitB = mk(_pitBx, _pitBw);
    mk(_pitBx + _pitBw, _pitDx - (_pitBx + _pitBw));
    _pitD = mk(_pitDx, _pitDw);
    mk(_pitDx + _pitDw, 2400 - (_pitDx + _pitDw));

    _doorMoved = false;
    game.finishDoor = FinishDoorComponent(
      position: Vector2(_firstDoorX, game.groundY - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);

    _spikes = SpikeStrip(x: _spikeX, groundY: game.groundY, count: _spikeCount);
    game.add(_spikes);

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

  @override
  void reset() {
    for (final b in game.blocks) {
      b.restoreGeometry();
    }
    game.finishDoor.isOpen = false;
    game.finishDoor.openProgress = 0;
    for (final b in buttons) {
      b.resetState();
    }
    _reverseActive = false;
    _pitAArmed = false;
    _pitADropped = false;
    _pitCArmed = false;
    _pitCDropped = false;
    _pitBArmed = false;
    _pitBDropped = false;
    _pitDDropped = false;
    _doorMoved = false;
    game.finishDoor.position = Vector2(_firstDoorX, game.groundY - 76);
    _spikes.resetState();
  }

  // 2) Yer tushganda tegishli tugmani ham tushirish yordamchisi
  void _dropButtonForPit(int buttonIndex) {
    if (buttonIndex >= 0 && buttonIndex < buttons.length) {
      buttons[buttonIndex].triggerFall();
    }
  }

  @override
  void update(double dt) {
    if (game.finished || game.enteringDoor) return;
    final p = game.player;
    final footX = p.position.x + p.size.x * 0.5;

    if (_reverseActive) game.reversed = true;

    for (final b in buttons) {
      final d = (footX - b.centerX).abs();

      if (!b.revealed && d < revealDistance) {
        b.revealed = true;
      }

      final nowPressed =
          b.revealed && !b.falling && p.grounded && d < pressDistance;
      if (nowPressed && !b.pressed) {
        _onPressed(b.index);
      }
      b.pressed = nowPressed;
    }

    if (_pitAArmed && !_pitADropped && footX < _b1 - 6) {
      _pitADropped = true;
      _pitA.triggerFallAnim();
      _dropButtonForPit(0); // 1-tugma ham tushadi
      game.onBanner?.call('Yer tushdi! Sakrang!');
    }

    _updateTail(dt);

    if (_pitCArmed && !_pitCDropped && _aboutToLand(p, _pitCx, _pitCw)) {
      _pitCDropped = true;
      _pitC.triggerFallAnim();
      _dropButtonForPit(1); // 2-tugma ham tushadi
      game.onBanner?.call('Yer tushdi!');
    }
    if (_pitBArmed && !_pitBDropped && _aboutToLand(p, _pitBx, _pitBw)) {
      _pitBDropped = true;
      _pitB.triggerFallAnim();
      _dropButtonForPit(2); // 3-tugma ham tushadi
      game.onBanner?.call('Tagidagi yer tushdi!');
    }
  }

  void _updateTail(double dt) {
    final p = game.player;
    final footX = p.position.x + p.size.x * 0.5;

    if (!_doorMoved &&
        (footX - (_firstDoorX + 28)).abs() < _firstDoorTrigger) {
      _doorMoved = true;
      game.finishDoor.position = Vector2(doorX, game.groundY - 76);
      game.onBanner?.call("Eshik boshqa joyga ko'chdi!");
    }

    if (!_spikes.triggered && footX >= _spikeTriggerX) {
      _spikes.triggered = true;
      game.onBanner?.call('Yerdan tishlar chiqdi! Sakrang!');
    }
    if (_spikes.rise > 0.3) {
      final spikeTop = game.groundY +
          4 -
          (SpikeStrip.spikeH * _spikes.rise).roundToDouble();
      final bottom = p.position.y + p.size.y;
      final left = p.position.x + p.size.x * 0.25;
      final right = p.position.x + p.size.x * 0.75;
      final overlapX =
          right > _spikeX + 4 && left < _spikeX + _spikes.size.x - 4;
      if (overlapX && bottom > spikeTop) {
        game.onBanner?.call('Tishlarga tushdingiz!');
        game.respawnPlayer();
        return;
      }
    }

    if (!_pitDDropped &&
        footX >= _pitDx - _pitDTrigger &&
        footX < _pitDx + _pitDw) {
      _pitDDropped = true;
      _pitD.triggerFallAnim();
      game.onBanner?.call('Eshik oldida yer tushdi! Sakrang!');
    }
  }

  bool _aboutToLand(AnimatedHero p, double pitX, double pitW) {
    if (p.vy <= 0) return false;
    final bottom = p.position.y + p.size.y;
    if (bottom < game.groundY - _dropHeight) return false;
    final footX = p.position.x + p.size.x * 0.5;
    return footX >= pitX - _dropMargin && footX <= pitX + pitW + _dropMargin;
  }

  void _launch(double vy) {
    final p = game.player;
    p.vy = vy;
    p.grounded = false;
  }

  void _onPressed(int index) {
    switch (index) {
      case 0:
        _reverseActive = true;
        game.reversed = true;
        if (!_pitADropped) _pitAArmed = true;
        game.onBanner?.call('Boshqaruv teskari! Orqaga yuryapsiz!');
        break;
      case 1:
        _reverseActive = false;
        game.reversed = false;
        _launch(_launch2);

        if (!_pitADropped) {
          _pitADropped = true;
          _pitA.triggerFallAnim();
          _dropButtonForPit(0);
        }

        if (!_pitCDropped) _pitCArmed = true;
        game.onBanner?.call('Tugma sizni tepaga otdi! Yer ochildi!');
        break;
      case 2:
        _launch(_launch3);
        if (!_pitBDropped) _pitBArmed = true;
        game.onBanner?.call('Yana tepaga!');
        break;
    }
  }
}