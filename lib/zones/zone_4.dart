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
  static const double spikeW = 15.0;
  static const double spikeH = 22.0;
  final int count;
  double rise = 0;
  bool triggered = false;

  SpikeStrip({required double x, required double groundY, required this.count})
    : super(
        position: Vector2(x, groundY - spikeH),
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

    final paint = Paint()..color = const Color(0xFF0D0D0D);
    final top = size.y - spikeH * rise;

    for (int i = 0; i < count; i++) {
      final x0 = i * spikeW;
      final path = Path()
        ..moveTo(x0, size.y)
        ..lineTo(x0 + spikeW / 2, top)
        ..lineTo(x0 + spikeW, size.y)
        ..close();
      canvas.drawPath(path, paint);
    }
  }
}

class Zone4Controller extends ZoneBase {
  Zone4Controller(super.game);

  // ===== DEVORLAR VA EKRAN SILJISHI =====
  static const double _sideW = 48.0; // yon devorlar kengligi
  static const double _ceilY = 170.0; // tepa devorning pastki cheti
  static const double _minScroll = 130.0; // eshik ko'chganda kamida shuncha siljiydi
  static const double _scrollTime = 1.1; // siljish davomiyligi (s)

  /// Butun o'yin maydoni shu ichida, ekran siljishi uchun.
  final PositionComponent _stage = PositionComponent();
  late RectangleComponent _top, _left, _right;
  double _scrollT = 0;
  double _scroll = 0;

  static const double _b1 = 248.0;
  static const double _b2 = 440.0;
  static const double _b3 = 700.0;
  static const List<double> buttonXs = [_b1, _b2, _b3];

  static const double _pitAx = 120.0;
  static const double _pitAw = 100.0;

  static const double _pitCw = 110.0;
  static const double _pitCx = _b2 - _pitCw / 2;

  static const double _pitBw = 110.0;
  static const double _pitBx = _b3 + 200.0;

  static const double _dropHeight = 90.0;
  static const double _dropMargin = 70.0;

  static const double revealDistance = 60.0;
  static const double pressDistance = 12.0;

  static const double _launch2 = -540.0;
  static const double _launch3 = -600.0;
  static const double doorX = 1380.0;

  static const double _firstDoorX = 900.0;
  static const double _firstDoorTrigger = 80.0;
  bool _doorMoved = false;

  static const double _spikeX = 1090.0;
  static const int _spikeCount = 3;
  static const double _spikeTriggerX = 1010.0;

  static const double _pitDw = 90.0;
  static const double _pitDx = doorX - 170.0;
  static const double _pitDTrigger = 25.0;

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

  // ===== Orqadan chiqadigan quti =====
  static const double _boxW = 90.0;
  static const double _boxH = 50.0;
  static const double _boxGap = 8.0;
  static const double _boxSpeed = 560.0;
  static const double _boxRiseTime = 0.15;
  static const double _boxSinkTime = 1.6;
  static const double _boxSinkDepth = 80.0;
  static const double _pitBTrigger = 80.0;

  late FloorBlock _box;
  bool _boxRising = false;
  bool _boxSliding = false;
  bool _boxSinking = false;
  double _boxTimer = 0.0;

  @override
  bool get canFinish => true;

  @override
  void load() {
    game.add(_stage);
    _stage.add(
      RectangleComponent(
        position: Vector2(-500, -500),
        size: Vector2(4000, 2000),
        paint: Paint()..color = const Color(0xFFF2AC00),
        priority: -1000,
      ),
    );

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
      _stage.add(b);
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

    _box = FloorBlock(
      baseX: _pitBx - _boxW,
      baseY: game.groundY,
      baseWidth: _boxW,
      height: _boxH,
      showSteps: false,
      theme: FloorTheme.darkBrown,
    );
    _box.visible = false;
    game.blocks.add(_box);
    _stage.add(_box);

    _doorMoved = false;
    game.finishDoor = FinishDoorComponent(
      position: Vector2(_firstDoorX, game.groundY - 76),
      size: Vector2(56, 76),
    );
    _stage.add(game.finishDoor);

    _spikes = SpikeStrip(x: _spikeX, groundY: game.groundY, count: _spikeCount);
    _stage.add(_spikes);

    for (int i = 0; i < buttonXs.length; i++) {
      final b = FloorButton(
        index: i,
        centerX: buttonXs[i],
        groundY: game.groundY,
      );
      buttons.add(b);
      _stage.add(b);
    }

    // devorlar ekranga qotirilgan, maydon ularning ostida siljiydi
    RectangleComponent black() => RectangleComponent(
          paint: Paint()..color = const Color(0xFF050505),
          priority: 10,
        );
    _top = black();
    _left = black();
    _right = black();
    game.add(_top);
    game.add(_left);
    game.add(_right);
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

    _box.visible = false;
    _boxRising = false;
    _boxSliding = false;
    _boxSinking = false;
    _boxTimer = 0.0;

    _scrollT = 0;
    _scroll = 0;
    _stage.position.x = 0;
  }

  /// Devorlarni joylaydi va eshik ko'chgach ekranni o'ngga siljitadi.
  void _updateScreen(double dt) {
    final w = game.size.x;

    if (_doorMoved) _scrollT = min(1.0, _scrollT + dt / _scrollTime);
    // tor ekranda ham eshik o'ng devordan 40 piksel ichkarida qoladi
    final target = max(_minScroll, doorX + 56 + 40 + _sideW - w);
    final k = _scrollT * _scrollT * (3 - 2 * _scrollT);
    _scroll = target * k;
    _stage.position.x = -_scroll;

    _top.size.setValues(w, _ceilY);
    _left.position.setValues(0, _ceilY - 1);
    _left.size.setValues(_sideW, game.groundY - _ceilY + 1);
    _right.position.setValues(w - _sideW, _ceilY - 1);
    _right.size.setValues(_sideW, game.groundY - _ceilY + 1);
  }

  void _dropButtonForPit(int buttonIndex) {
    if (buttonIndex >= 0 && buttonIndex < buttons.length) {
      buttons[buttonIndex].triggerFall();
    }
  }

  @override
  void update(double dt) {
    final p = game.player;
    // o'yinchi ham maydon bilan birga siljiydi
    if (p.isMounted && p.parent != _stage) {
      p.priority = 3;
      p.parent = _stage;
    }
    _updateScreen(dt);
    if (game.finished || game.enteringDoor) return;

    // o'yinchi devorlar orasida qoladi
    final minX = _scroll + _sideW;
    final maxX = _scroll + game.size.x - _sideW - p.size.x;
    game.maxPlayerX = maxX;
    p.position.x = p.position.x.clamp(minX, maxX);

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
      _dropButtonForPit(0);
      game.onBanner?.call('Yer tushdi! Sakrang!');
    }

    _updateTail(dt);

    if (_pitCArmed && !_pitCDropped && _aboutToLand(p, _pitCx, _pitCw)) {
      _pitCDropped = true;
      _pitC.triggerFallAnim();
      _dropButtonForPit(1);
      game.onBanner?.call('Yer tushdi!');
    }

    // 3-chuqur: tugma bosilsa ham, bosilmasa ham tushadi
    final nearPitB =
        footX >= _pitBx - _pitBTrigger && footX < _pitBx + _pitBw;
    final dropB =
        (nearPitB && (!_pitBArmed || p.grounded)) ||
        (_pitBArmed && _aboutToLand(p, _pitBx, _pitBw));

    if (!_pitBDropped && dropB) {
      _pitBDropped = true;
      _pitB.triggerFallAnim();
      _dropButtonForPit(2);
      if (!_pitBArmed) _spawnBox(p); // tugma bosilsa quti chiqmaydi
      game.onBanner?.call('Tagidagi yer tushdi!');
    }

    _updateBox(dt, p);
  }

  void _updateTail(double dt) {
    final p = game.player;
    final footX = p.position.x + p.size.x * 0.5;

    if (!_doorMoved && (footX - (_firstDoorX + 28)).abs() < _firstDoorTrigger) {
      _doorMoved = true;
      game.finishDoor.position = Vector2(doorX, game.groundY - 76);
      game.onBanner?.call("Eshik boshqa joyga ko'chdi!");
    }

    if (!_spikes.triggered && footX >= _spikeTriggerX) {
      _spikes.triggered = true;
      game.onBanner?.call('Yerdan tishlar chiqdi! Sakrang!');
    }
    if (_spikes.rise > 0.3) {
      final spikeTop =
          game.groundY - (SpikeStrip.spikeH * _spikes.rise).roundToDouble();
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

  void _spawnBox(AnimatedHero p) {
    _box.position.x = min(p.position.x - _boxW - _boxGap, _pitBx - _boxW);
    _box.position.y = game.groundY;
    _box.visible = true;
    _boxRising = true;
    _boxTimer = 0.0;
  }

  void _updateBox(double dt, AnimatedHero p) {
    if (_boxRising) {
      _boxTimer += dt;
      final t = (_boxTimer / _boxRiseTime).clamp(0.0, 1.0);
      _box.position.y = game.groundY - _boxH * t;
      if (t >= 1.0) {
        _boxRising = false;
        _boxSliding = true;
      }
    } else if (_boxSliding) {
      final newX = min(_box.position.x + _boxSpeed * dt, _pitBx - _boxW);
      final moved = newX - _box.position.x;
      _box.position.x = newX;

      final top = _box.position.y;
      final left = _box.position.x;
      final right = left + _boxW;
      final pLeft = p.position.x;
      final pRight = pLeft + p.size.x;
      final pBottom = p.position.y + p.size.y;
      final overlapX = pRight > left && pLeft < right;

      if (p.grounded && overlapX && (pBottom - top).abs() < 6) {
        p.position.x += moved; // ustida tursa, birga olib boradi
      } else if (overlapX && pBottom > top && p.position.y < top + _boxH) {
        final onRight = pLeft + p.size.x / 2 >= left + _boxW / 2;
        p.position.x = onRight ? right : left - p.size.x;
      }

      if (newX >= _pitBx - _boxW) {
        _boxSliding = false;
        _boxSinking = true;
        _boxTimer = 0.0;
      }
    } else if (_boxSinking) {
      _boxTimer += dt;
      final t = (_boxTimer / _boxSinkTime).clamp(0.0, 1.0);
      _box.position.y = game.groundY - _boxH + _boxSinkDepth * t;
      if (t >= 1.0) {
        _boxSinking = false;
        _box.visible = false;
      }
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