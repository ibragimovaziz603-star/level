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

/// Yerdan chiqadigan o'tkir tishlar (boshida yashirin).
class SpikeStrip extends PositionComponent {
  // Kichikroq, pixel-art ko'rinishidagi tikanlar.
  static const double spikeW = 12.0;
  static const double spikeH = 16.0;
  final int count;
  double rise = 0; // 0 = yashirin, 1 = to'liq chiqqan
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

    // Har bir tikan 2px qadamli to'rtburchaklardan chiziladi:
    // shu sababli uchburchak silliq emas, piksel ko'rinishida bo'ladi.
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

        // Chap chetidagi och piksel kontur.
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

/// ZONA 4 — QORA UY
///
/// 1-tugma: boshqaruv teskari bo'ladi, orqaga yurganda 1-chuqur tushadi.
/// 2-tugma: boshqaruv normal bo'ladi, o'yinchi tepaga sakraydi va pastga
///          tushishga oz qolganda tugma tagidagi yer tushib ketadi.
/// 3-tugma: xuddi shunday (tepaga sakraydi, qaytib tushishda yer tushadi).
/// Birinchi eshikka yaqinlashganda yagona eshik ikkinchi joyga ko'chadi;
/// undan keyin kichik pixel-art tikanlar va oxirgi chuqur bor.
class Zone4Controller {
  final DevilPixelGame game;
  Zone4Controller(this.game);

  // Tugmalar joylashuvi (x markazi) — oralig'i kattalashtirildi
  static const double _b1 = 248.0;
  static const double _b2 = 440.0;
  static const double _b3 = 700.0;
  static const List<double> buttonXs = [_b1, _b2, _b3];

  // 1-chuqur (1-tugmaning chap tomonida)
  static const double _pitAx = 166.0;
  static const double _pitAw = 56.0;

  // 2-tugma tagidagi chuqur
  static const double _pitCw = 110.0;
  static const double _pitCx = _b2 - _pitCw / 2;

  // 3-tugma tagidagi chuqur
  static const double _pitBw = 110.0;
  static const double _pitBx = _b3 - _pitBw / 2;

  // Pastga tushayotganda yerga shu masofa qolganda yer tushadi
  static const double _dropHeight = 90.0;
  // Chuqurning chetidan shuncha masofagacha bo'lsa ham hisoblanadi
  static const double _dropMargin = 70.0;

  // Tugma yaqinlashganda chiqadigan masofa va bosilgan hisoblanadigan masofa
  static const double revealDistance = 60.0;
  static const double pressDistance = 12.0;

  // Sakrash kuchi (manfiy = tepaga)
  static const double _launch2 = -540.0;
  static const double _launch3 = -600.0;

  // Eshik x (chap chekka)
  static const double doorX = 1432.0;

  // Bitta eshik: avval birinchi joyda turadi, yaqinlashganda
  // ikkinchi joyga ko'chadi.
  static const double _firstDoorX = 900.0;
  static const double _firstDoorTrigger = 130.0;
  bool _doorMoved = false;

  // Yerdan chiqadigan tishlar
  static const double _spikeX = 1090.0;
  static const int _spikeCount = 4;
  static const double _spikeTriggerX = 1010.0;

  // Eshik oldidagi chuqur
  static const double _pitDw = 90.0;
  static const double _pitDx = doorX - 170.0;
  static const double _pitDTrigger = 25.0;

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

  bool get canFinish => true;

  void load() {
    // 4-zona foni: 2-rasmdagidek oltin-sariq rang.
    // Katta fon maydoni kamera harakatlanganda ham butun zonani qoplaydi.
    game.add(
      RectangleComponent(
        position: Vector2(0, -500),
        size: Vector2(2400, 2000),
        paint: Paint()..color = const Color(0xFFF2AC00),
        priority: -1000,
      ),
    );

    // Eshik o'ngga ko'chgan, shuning uchun o'yinchi chegarasini kengaytiramiz
    game.maxPlayerX = 1480.0;

    FloorBlock mk(double x, double w) {
      final b = FloorBlock(
        baseX: x,
        baseY: game.groundY,
        baseWidth: w,
        height: 700,
        showSteps: false,
        theme: FloorTheme.darkBrown,
      );
      game.blocks.add(b);
      game.add(b);
      return b;
    }

    // Qora yer bo'laklarga bo'lingan:
    // chap | chuqur A | o'rta | chuqur C | o'rta | chuqur B | o'ng
    mk(0, _pitAx);
    _pitA = mk(_pitAx, _pitAw);
    mk(_pitAx + _pitAw, _pitCx - (_pitAx + _pitAw));
    _pitC = mk(_pitCx, _pitCw);
    mk(_pitCx + _pitCw, _pitBx - (_pitCx + _pitCw));
    _pitB = mk(_pitBx, _pitBw);
    mk(_pitBx + _pitBw, _pitDx - (_pitBx + _pitBw));
    _pitD = mk(_pitDx, _pitDw);
    mk(_pitDx + _pitDw, 2400 - (_pitDx + _pitDw));

    // Faqat BITTA yashil eshik. Dastlab birinchi joyda ko'rinadi.
    // O'yinchi yaqinlashganda shu eshik ikkinchi joyga ko'chadi.
    _doorMoved = false;
    game.finishDoor = FinishDoorComponent(
      position: Vector2(_firstDoorX, game.groundY - 76),
      size: Vector2(56, 76),
    );
    game.add(game.finishDoor);

    // Yerdan chiqadigan tishlar
    _spikes = SpikeStrip(x: _spikeX, groundY: game.groundY, count: _spikeCount);
    game.add(_spikes);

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

  void update(double dt) {
    if (game.finished || game.enteringDoor) return;
    final p = game.player;
    final footX = p.position.x + p.size.x * 0.5;

    // Boshqaruv teskari bo'lib turishi (TESKARI tugmasi taymeri bekor qilmasin)
    if (_reverseActive) game.reversed = true;

    for (final b in buttons) {
      final d = (footX - b.centerX).abs();

      // Yaqinlashganda tugma chiqadi (hammasi birdaniga emas)
      if (!b.revealed && d < revealDistance) {
        b.revealed = true;
      }

      // Ustiga har safar tushganda ishlaydi (bir martalik emas)
      final nowPressed = b.revealed && p.grounded && d < pressDistance;
      if (nowPressed && !b.pressed) {
        _onPressed(b.index);
      }
      b.pressed = nowPressed;
    }

    // 1-tugmadan keyin orqaga yura boshlasa, chuqur A tushadi
    if (_pitAArmed && !_pitADropped && footX < _b1 - 6) {
      _pitADropped = true;
      _pitA.triggerFallAnim();
      game.onBanner?.call('Yer tushdi! Sakrang!');
    }

    _updateTail(dt);

    // 2 va 3-tugmadan otilgach, pastga tushishga oz qolganda yer tushadi
    if (_pitCArmed && !_pitCDropped && _aboutToLand(p, _pitCx, _pitCw)) {
      _pitCDropped = true;
      _pitC.triggerFallAnim();
      game.onBanner?.call('Yer tushdi!');
    }
    if (_pitBArmed && !_pitBDropped && _aboutToLand(p, _pitBx, _pitBw)) {
      _pitBDropped = true;
      _pitB.triggerFallAnim();
      game.onBanner?.call('Tagidagi yer tushdi!');
    }
  }

  void _updateTail(double dt) {
    final p = game.player;
    final footX = p.position.x + p.size.x * 0.5;

    // O'yinchi birinchi eshikka yaqinlashganda, o'sha bitta eshik
    // ikkinchi eshik joyiga ko'chadi. Ikkinchi eshik nusxasi yaratilmaydi.
    if (!_doorMoved &&
        (footX - (_firstDoorX + 28)).abs() < _firstDoorTrigger) {
      _doorMoved = true;
      game.finishDoor.position = Vector2(doorX, game.groundY - 76);
     game.onBanner?.call("Eshik boshqa joyga ko'chdi!");
    }

    // Tishlar chiqadi
    if (!_spikes.triggered && footX >= _spikeTriggerX) {
      _spikes.triggered = true;
      game.onBanner?.call('Yerdan tishlar chiqdi! Sakrang!');
    }
    if (_spikes.rise > 0.3) {
      final spikeTop = game.groundY + 4 -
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

    // Eshik oldidagi chuqur
    if (!_pitDDropped && footX >= _pitDx - _pitDTrigger && footX < _pitDx + _pitDw) {
      _pitDDropped = true;
      _pitD.triggerFallAnim();
      game.onBanner?.call('Eshik oldida yer tushdi! Sakrang!');
    }
  }

  /// O'yinchi pastga tushyapti, yerga oz qoldi va chuqur ustida turibdimi?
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
        // Teskari yurish + chuqur A tayyor
        _reverseActive = true;
        game.reversed = true;
        if (!_pitADropped) _pitAArmed = true;
        game.onBanner?.call('Boshqaruv teskari! Orqaga yuryapsiz!');
        break;
      case 1:
        // 2-tugma bosilganda boshqaruv normallashadi va o'yinchi sakraydi.
        // Shu bilan birga 1-tugma joyidagi A chuqur avtomatik ochiladi.
        _reverseActive = false;
        game.reversed = false;
        _launch(_launch2);

        if (!_pitADropped) {
          _pitADropped = true;
          _pitA.triggerFallAnim();
        }

        // 2-tugma ostidagi C chuqur ham avvalgi mexanizmi bo'yicha ishlaydi.
        if (!_pitCDropped) _pitCArmed = true;
        game.onBanner?.call('Tugma sizni tepaga otdi! Yer ochildi!');
        break;
      case 2:
        // Yana tepaga sakraydi, tugma qoladi, tagidagi yer tushadi
        _launch(_launch3);
        if (!_pitBDropped) _pitBArmed = true;
        game.onBanner?.call('Yana tepaga!');
        break;
    }
  }
}