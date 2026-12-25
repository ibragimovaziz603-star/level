import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/shop_state.dart';
import 'zones_art.dart';

const double _mapW = 1306;
const double _mapH = 687;

const List<double> _syPattern = [360, 292, 385, 297, 380, 292, 382, 422, 312];

const double _zone8X = 1320;
const double _zone9X = 1520;
const double _panShift = 320;

class ZonesScreen extends StatefulWidget {
  final int unlockedZones;
  final ShopState shop;
  final VoidCallback onHome;
  final void Function(int) onStart;
  final void Function(int) onUnlockWithCoins;

  const ZonesScreen({
    super.key,
    required this.unlockedZones,
    required this.shop,
    required this.onHome,
    required this.onStart,
    required this.onUnlockWithCoins,
  });

  static Future<void> preload() => _ZnArt.load().then((_) {});

  @override
  State<ZonesScreen> createState() => _ZonesScreenState();
}

class _ZonesScreenState extends State<ZonesScreen>
    with TickerProviderStateMixin {
  static const _desc = [
    'Masofaga kelganda 1.5s ochilib, keyin yana yo\'lakka qaytuvchi tuzoq',
    'Eshik chapda chiqadi, katta chuqur sinadi, zabor ketgach yer qaytadi, eshik o\'ngga qochadi',
    'Asabbuzar zona: soxta zamin, tosh yomg\'iri, qochuvchi yer, troll qutilar va qochuvchi eshik',
    'Bosganda tushib ketadigan pol + nayzalar',
    'Barcha tuzoqlar va sovg\'alar birga',
    'Oxirgi va eng qiyin sinov',
    'Chuqurlar, devorlar, zinapoya va tikanlar',
    'Bomba, chuqurlar, ustun va qochuvchi eshiklar',
    'Oddiy zona — tuzoqlarsiz, faqat eshikka yuring',
  ];

  final int _count = 9;

  late final AnimationController _pan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );

  final ValueNotifier<double> _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  late int _selected;
  int? _hover;
  bool _busy = false;
  ui.Image? _bg;

  bool _isUnlocked(int z) {
    if (z == 1) return true;
    if (widget.shop.isZoneUnlocked(z)) return true;
    return z <= widget.unlockedZones;
  }

  bool _isCompleted(int z) {
    if (widget.shop.isZoneCompleted(z)) return true;
    return z < widget.unlockedZones;
  }

  int? _priceFor(int z) {
    if (z <= 1) return null;
    return kZonePrices[z];
  }

  @override
  void initState() {
    super.initState();
    _selected = widget.unlockedZones.clamp(1, _count);
    // Tanlangan zona 8 yoki 9 bo'lsa, pan mos holatda ochiladi
    if (_selected == 8) {
      _pan.value = 0.5;
    } else if (_selected >= 9) {
      _pan.value = 1.0;
    }

    _ticker = createTicker((e) {
      _time.value = e.inMicroseconds / 1e6;
    })..start();

    _ZnArt.load().then((im) {
      if (mounted) setState(() => _bg = im);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    _open.dispose();
    _shake.dispose();
    _pan.dispose();
    super.dispose();
  }

  Future<void> _enter(int z) async {
    if (_busy) return;

    setState(() => _selected = z);

    // 8-zona tanlansa pan 0.5 ga, 9-zona tanlansa 1.0 ga suriladi
    if (z == 8 && _pan.value < 0.45) {
      _pan.animateTo(0.5, curve: Curves.easeOut);
      return;
    }
    if (z >= 9 && _pan.value < 0.95) {
      _pan.animateTo(1.0, curve: Curves.easeOut);
      return;
    }

    if (!_isUnlocked(z)) {
      _shake.forward(from: 0);
      return;
    }

    _busy = true;
    await _open.forward(from: 0);
    if (!mounted) return;

    widget.onStart(z);
    if (!mounted) return;

    _open.value = 0;
    _busy = false;
  }

  Offset _slab(int i) {
    final double x;
    if (i < 7) {
      x = 187.0 + i * (932.0 / 6);
    } else if (i == 7) {
      x = _zone8X;
    } else {
      x = _zone9X;
    }
    return Offset(x - _pan.value * _panShift, _syPattern[i]);
  }

  void _dragUpdate(DragUpdateDetails d) {
    _pan.value -= (d.primaryDelta ?? 0) / 300;
  }

  void _dragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    // Pan 3 holatga yopishadi: 0, 0.5, 1.0
    double target;
    if (v < -200) {
      target = _pan.value < 0.5 ? 0.5 : 1.0;
    } else if (v > 200) {
      target = _pan.value > 0.5 ? 0.5 : 0.0;
    } else {
      if (_pan.value < 0.25) {
        target = 0.0;
      } else if (_pan.value < 0.75) {
        target = 0.5;
      } else {
        target = 1.0;
      }
    }
    _pan.animateTo(target, curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _dragUpdate,
      onHorizontalDragEnd: _dragEnd,
      child: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(painter: _ZnBackdrop(_bg, _time)),
            ),
            Center(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(width: _mapW, height: _mapH, child: _map()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _map() {
    final z = _selected;
    final unlocked = _isUnlocked(z);
    final completed = _isCompleted(z);
    final price = _priceFor(z);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _MapPainter(
              count: _count,
              slab: _slab,
              isUnlocked: _isUnlocked,
              completedBelow: widget.unlockedZones,
              selected: _selected,
              hover: _hover,
              time: _time,
              open: _open,
              shake: _shake,
              pan: _pan,
              shop: widget.shop,
            ),
          ),
        ),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _pan,
            builder: (context, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < _count; i++)
                  Positioned(
                    left: _slab(i).dx - 92,
                    top: _slab(i).dy - 112,
                    width: 184,
                    height: 214,
                    child: Semantics(
                      button: true,
                      label: 'Zona ${i + 1}',
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        onEnter: (_) => setState(() => _hover = i + 1),
                        onExit: (_) => setState(() => _hover = null),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _enter(i + 1),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 30,
          top: 10,
          child: _MapButton(
            label: 'KIRISH',
            icon: Icons.arrow_back,
            fill: const Color(0xFF2A1466),
            border: const Color(0xFF8B5CF6),
            onTap: widget.onHome,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 66,
          child: IgnorePointer(
            child: Text(
              '$_count ZONA',
              textAlign: TextAlign.center,
              style: _text(40),
            ),
          ),
        ),
        Positioned(
          right: 26,
          top: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: _panel(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _CoinIcon(size: 34),
                const SizedBox(width: 12),
                Text('${widget.shop.coins}', style: _text(30)),
              ],
            ),
          ),
        ),
        Positioned(
          left: 311,
          right: 84,
          bottom: 12,
          height: 93,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            decoration: _panel(),
            child: Row(
              children: [
                Text(
                  'ZONA $z',
                  style: _text(38, color: const Color(0xFFFACC15)),
                ),
                const SizedBox(width: 20),
                Container(
                  width: 3,
                  height: 54,
                  color: const Color(0xFF8B5CF6),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Text(
                    unlocked
                        ? _desc[min(z, _desc.length) - 1]
                        : 'Qulflangan. Oldingi zonani tugating yoki coin bilan oching.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _text(20, weight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 18),
                if (unlocked)
                  _MapButton(
                    label: completed ? 'QAYTA' : 'BOSHLASH',
                    icon: Icons.play_arrow_rounded,
                    fill: const Color(0xFF16A34A),
                    border: const Color(0xFF0B5D2A),
                    onTap: () => _enter(z),
                  )
                else if (price != null)
                  _MapButton(
                    label: 'OCHISH $price',
                    icon: Icons.lock_open,
                    fill: const Color(0xFFF8900C),
                    border: const Color(0xFF8A4A00),
                    trailing: const _CoinIcon(size: 26),
                    onTap: () => widget.onUnlockWithCoins(z),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

TextStyle _text(
  double size, {
  Color color = Colors.white,
  FontWeight weight = FontWeight.w900,
}) =>
    TextStyle(
      fontSize: size,
      color: color,
      fontWeight: weight,
      fontFamily: 'sans-serif',
      height: 1.2,
      decoration: TextDecoration.none,
      shadows: const [
        Shadow(color: Color(0xFF000000), offset: Offset(2, 2)),
      ],
    );

ShapeDecoration _panel() => ShapeDecoration(
      color: const Color(0xF21A0B3D),
      shape: BeveledRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFF7B3FE4), width: 4),
      ),
      shadows: const [
        BoxShadow(color: Color(0x667B3FE4), blurRadius: 14),
      ],
    );

class _CoinIcon extends StatelessWidget {
  final double size;
  const _CoinIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CoinPainter()),
    );
  }
}

class _CoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF7A4B00));
    canvas.drawCircle(c, r * 0.88, Paint()..color = const Color(0xFFFFC62E));
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.16
        ..color = const Color(0xFFE59A00),
    );
    canvas.drawRect(
      Rect.fromCenter(center: c, width: r * 0.22, height: r * 0.7),
      Paint()..color = const Color(0xFFE59A00),
    );
    canvas.drawCircle(
      c + Offset(-r * 0.38, -r * 0.4),
      r * 0.12,
      Paint()..color = const Color(0xFFFFF2B0),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _MapButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color fill;
  final Color border;
  final Widget? trailing;
  final VoidCallback onTap;

  const _MapButton({
    required this.label,
    required this.icon,
    required this.fill,
    required this.border,
    required this.onTap,
    this.trailing,
  });

  @override
  State<_MapButton> createState() => _MapButtonState();
}

class _MapButtonState extends State<_MapButton> {
  bool _down = false;
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _over = true),
      onExit: (_) => setState(() => _over = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 100),
          scale: _down ? 0.93 : (_over ? 1.06 : 1.0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
            decoration: ShapeDecoration(
              color: _over
                  ? Color.lerp(widget.fill, Colors.white, 0.14)
                  : widget.fill,
              shape: BeveledRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: widget.border, width: 4),
              ),
              shadows: [
                BoxShadow(
                  color: const Color(0xFF000000),
                  offset: Offset(0, _down ? 2 : 5),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, color: Colors.white, size: 28),
                const SizedBox(width: 10),
                Text(widget.label, style: _text(22)),
                if (widget.trailing != null) ...[
                  const SizedBox(width: 8),
                  widget.trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ZnArt {
  static Future<ui.Image>? _f;
  static Future<ui.Image> load() => _f ??= _decode();

  static Future<ui.Image> _decode() {
    final w = kZoneW;
    final h = kZoneH;
    final bytes = Uint8List(w * h * 4);
    for (int y = 0; y < h; y++) {
      final line = kZoneBase[y];
      int x = 0;
      int i = 0;
      while (i < line.length) {
        final ch = line[i];
        i++;
        int n = 0;
        while (i < line.length) {
          final code = line.codeUnitAt(i);
          if (code < 48 || code > 57) break;
          n = n * 10 + (code - 48);
          i++;
        }
        final col = kZonePalette[kZoneAlphabet.indexOf(ch)];
        for (int k = 0; k < n; k++) {
          final o = (y * w + x + k) * 4;
          bytes[o] = (col >> 16) & 0xFF;
          bytes[o + 1] = (col >> 8) & 0xFF;
          bytes[o + 2] = col & 0xFF;
          bytes[o + 3] = 0xFF;
        }
        x += n;
      }
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      bytes,
      w,
      h,
      ui.PixelFormat.rgba8888,
      (ui.Image im) => done.complete(im),
    );
    return done.future;
  }
}

class _ZnBackdrop extends CustomPainter {
  final ui.Image? img;
  final ValueNotifier<double> time;

  _ZnBackdrop(this.img, this.time) : super(repaint: time);

  static const List<List<double>> _birds = [
    [330, 22],
    [300, 34],
    [352, 40],
  ];
  static const List<List<String>> _birdFrames = [
    ['X.....X', '.X...X.', '..XXX..'],
    ['XX...XX', '..XXX..'],
    ['..XXX..', '.X...X.', 'X.....X'],
  ];
  static const List<int> _birdSeq = [0, 1, 2, 1];

  final Paint _img = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;
  final Paint _fill = Paint()..isAntiAlias = false;

  void _cell(Canvas c, double x, double y, double w, double h, Color col) {
    _fill.color = col;
    c.drawRect(Rect.fromLTWH(x, y, w, h), _fill);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final im = img;
    if (im == null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF2A137A),
              Color(0xFFB4407A),
              Color(0xFFF08A3A),
              Color(0xFF3A1A60),
            ],
            stops: [0, 0.45, 0.7, 1],
          ).createShader(Offset.zero & size),
      );
      return;
    }

    final t = time.value;
    final w = kZoneW.toDouble();
    final h = kZoneH.toDouble();
    final scale = max(size.width / w, size.height / h);
    final ox = (size.width - w * scale) / 2;
    final oy = (size.height - h * scale) / 2;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(ox, oy);
    canvas.scale(scale);

    canvas.drawImageRect(
      im,
      Rect.fromLTWH(0, 0, w, h),
      Rect.fromLTWH(0, 0, w, h),
      _img,
    );

    final pulse = 0.5 + 0.5 * sin(t * 1.2);
    for (int i = 0; i < 5; i++) {
      final r = kZoneSunR + 3.0 + i * 6.0 + pulse * 3.0;
      final a = (0.15 - i * 0.026) * (0.7 + 0.5 * pulse);
      _fill.color =
          Color.fromRGBO(255, 190, 90, a.clamp(0.0, 1.0).toDouble());
      canvas.drawCircle(Offset(kZoneSunX, kZoneSunY), r, _fill);
    }

    for (int i = 0; i < 7; i++) {
      final cw = 46.0 + (i % 4) * 14.0;
      final speed = 1.1 + (i % 5) * 0.6;
      final span = w + cw + 40;
      final x = ((i * 61.0 + speed * t) % span) - cw - 20;
      final y = 12.0 + i * 9.5;
      final col = Color.fromRGBO(
        255,
        150,
        130,
        0.10 + 0.04 * sin(t * 0.5 + i),
      );
      _cell(canvas, x.roundToDouble(), y.roundToDouble(), cw, 2, col);
      _cell(
        canvas,
        (x + cw * 0.15).roundToDouble(),
        y.roundToDouble() - 1,
        cw * 0.6,
        1,
        col,
      );
      _cell(
        canvas,
        (x + cw * 0.3).roundToDouble(),
        y.roundToDouble() + 2,
        cw * 0.5,
        1,
        col,
      );
    }

    for (int i = 0; i < kZoneWindows.length; i++) {
      final wd = kZoneWindows[i];
      final f = sin(t * (2.1 + i * 0.8) + i * 2.3) +
          sin(t * 5.3 + i * 3.1) * 0.5;
      final glow = 0.5 + 0.5 * sin(t * 3 + i);
      _cell(
        canvas,
        wd[0] - 1.5,
        wd[1] - 1.5,
        wd[2] + 3.0,
        wd[3] + 3.0,
        Color.fromRGBO(255, 160, 60, 0.08 + 0.10 * glow),
      );
      if (f < -1.2) {
        _cell(
          canvas,
          wd[0].toDouble(),
          wd[1].toDouble(),
          wd[2].toDouble(),
          wd[3].toDouble(),
          const Color(0xFF3A2250),
        );
      }
    }

    final fl = sin(t * 11) * 0.5 + sin(t * 17.3) * 0.5;
    _fill.color = Color.fromRGBO(255, 150, 40, 0.20 + 0.06 * fl);
    canvas.drawCircle(Offset(kZoneTorchX, kZoneTorchY - 2), 9 + fl, _fill);
    _cell(
      canvas,
      (kZoneTorchX - 2).roundToDouble(),
      (kZoneTorchY - 4).roundToDouble(),
      4,
      5,
      const Color(0xFFF97316),
    );
    _cell(
      canvas,
      (kZoneTorchX - 1).roundToDouble(),
      (kZoneTorchY - 7 - fl).roundToDouble(),
      2,
      7 + fl,
      const Color(0xFFFBBF24),
    );
    _cell(
      canvas,
      kZoneTorchX.roundToDouble(),
      (kZoneTorchY - 10 - fl * 1.5).roundToDouble(),
      1,
      3,
      const Color(0xFFFDE68A),
    );

    for (int i = 0; i < 30; i++) {
      final v = 5.0 + (i % 5) * 1.6;
      final x0 = (i * 37.0) % w;
      final prog = ((t * v + i * 17.0) % (h + 20));
      final y = h - prog;
      final x = x0 + sin(t * 1.3 + i) * 4 + prog * 0.12;
      final fade = (1.0 - prog / (h + 20)).clamp(0.0, 1.0).toDouble();
      final blink = 0.6 + 0.4 * sin(t * 6 + i * 1.7);
      final col =
          i % 3 == 0 ? const Color(0xFFFDE047) : const Color(0xFFFB923C);
      _cell(
        canvas,
        x.roundToDouble(),
        y.roundToDouble(),
        1,
        1,
        col.withValues(alpha: 0.85 * fade * blink),
      );
      if (i % 4 == 0) {
        _cell(
          canvas,
          x.roundToDouble() - 1,
          y.roundToDouble() - 1,
          3,
          3,
          col.withValues(alpha: 0.12 * fade),
        );
      }
    }

    for (int i = 0; i < _birds.length; i++) {
      final speed = 6.0 + i * 1.5;
      final span = w + 80.0;
      final x = (((_birds[i][0] - speed * t + 20) % span) + span) % span - 20;
      final y = _birds[i][1] + sin(t * 1.1 + i * 1.7) * 3.0;
      final f = _birdSeq[((t * 5 + i * 1.3).floor() % 4 + 4) % 4];
      final rows = _birdFrames[f];
      for (int r = 0; r < rows.length; r++) {
        for (int k = 0; k < rows[r].length; k++) {
          if (rows[r][k] == 'X') {
            _cell(
              canvas,
              x.roundToDouble() + k,
              y.roundToDouble() + r,
              1,
              1,
              const Color(0xFF1B0D33),
            );
          }
        }
      }
    }

    for (int i = 0; i < 4; i++) {
      final mw = 70.0 + i * 16.0;
      final speed = 2.0 + i * 0.7;
      final y = 150.0 + i * 9.0;
      final span = w + mw + 40;
      final x = ((i * 97.0 + speed * t) % span) - mw - 20;
      final col = Color.fromRGBO(
        190,
        120,
        200,
        0.09 + 0.03 * sin(t * 0.6 + i),
      );
      _cell(canvas, x.roundToDouble(), y, mw, 3, col);
      _cell(canvas, (x + mw * 0.2).roundToDouble(), y - 2, mw * 0.6, 2, col);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ZnBackdrop old) => old.img != img;
}

class _MapPainter extends CustomPainter {
  final int count;
  final Offset Function(int) slab;
  final bool Function(int) isUnlocked;
  final int completedBelow;
  final int selected;
  final int? hover;
  final ValueNotifier<double> time;
  final Animation<double> open;
  final Animation<double> shake;
  final Animation<double> pan;
  final ShopState shop;

  _MapPainter({
    required this.count,
    required this.slab,
    required this.isUnlocked,
    required this.completedBelow,
    required this.selected,
    required this.hover,
    required this.time,
    required this.open,
    required this.shake,
    required this.pan,
    required this.shop,
  }) : super(repaint: Listenable.merge([time, open, shake, pan]));

  final Paint _p = Paint()..isAntiAlias = false;

  void _rect(Canvas c, double x, double y, double w, double h, Color col) {
    _p.color = col;
    c.drawRect(
      Rect.fromLTWH(
        x.roundToDouble(),
        y.roundToDouble(),
        w.roundToDouble(),
        h.roundToDouble(),
      ),
      _p,
    );
  }

  void _poly(Canvas c, List<Offset> pts, Color col) {
    _p.color = col;
    c.drawPath(Path()..addPolygon(pts, true), _p);
  }

  double _half(int i) => i == count - 1 ? 90.0 : 84.0;

  Offset _float(int i) {
    final b = slab(i);
    var dy = sin(time.value * 1.3 + i * 1.7) * 5;
    if (hover == i + 1) dy -= 4;
    return b + Offset(0, dy);
  }

  bool _completed(int z) {
    if (shop.isZoneCompleted(z)) return true;
    return z < completedBelow;
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < count - 3; i++) {
      _chain(
        canvas,
        _float(i),
        _float(i + 1),
        _half(i),
        _half(i + 1),
        isUnlocked(i + 2),
      );
    }
    for (var i = 0; i < count - 2; i++) {
      _zone(canvas, i);
    }
    _zone8(canvas);
    _zone9(canvas);
  }

  void _zone(Canvas canvas, int i) {
    final o = _float(i);
    _island(canvas, o, i);
    _tower(canvas, o, i + 1);
    _torches(canvas, o, i);
    _badge(canvas, o, i + 1);
  }

  /// 8-zona: pan 0 -> xira, pan 0.5 -> tiniq
  void _zone8(Canvas canvas) {
    final i = count - 2;
    final t = (pan.value / 0.5).clamp(0.0, 1.0).toDouble();
    final faded = t < 0.98;
    if (faded) {
      final blur = 4.0 * (1 - t);
      canvas.saveLayer(
        null,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, 0.45 + 0.55 * t)
          ..imageFilter = ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      );
    }
    _chain(
      canvas,
      _float(i - 1),
      _float(i),
      _half(i - 1),
      _half(i),
      isUnlocked(i + 1),
    );
    _zone(canvas, i);
    if (faded) canvas.restore();
  }

  /// 9-zona: pan 0.5 -> xira, pan 1.0 -> tiniq
  void _zone9(Canvas canvas) {
    final i = count - 1;
    final t = ((pan.value - 0.5) / 0.5).clamp(0.0, 1.0).toDouble();
    final faded = t < 0.98;
    if (faded) {
      final blur = 4.0 * (1 - t);
      canvas.saveLayer(
        null,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, 0.45 + 0.55 * t)
          ..imageFilter = ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      );
    }
    _chain(
      canvas,
      _float(i - 1),
      _float(i),
      _half(i - 1),
      _half(i),
      isUnlocked(i + 1),
    );
    _zone(canvas, i);
    if (faded) canvas.restore();
  }

  void _chain(Canvas c, Offset a, Offset b, double ha, double hb, bool ready) {
    final from = Offset(a.dx + ha - 2, a.dy + 14);
    final to = Offset(b.dx - hb + 2, b.dy + 14);
    final mid = (from + to) / 2 + const Offset(0, 22);
    Offset at(double v) =>
        from * ((1 - v) * (1 - v)) + mid * (2 * v * (1 - v)) + to * (v * v);
    final dark = ready ? const Color(0xFF9B7EDD) : const Color(0xFF2A2240);
    final light = ready ? const Color(0xFFD8C4FF) : const Color(0xFF5A4C80);
    for (var k = 0; k <= 10; k++) {
      final o = at(k / 10);
      final horizontal = k.isEven;
      _rect(
        c,
        o.dx - (horizontal ? 4 : 2),
        o.dy - (horizontal ? 2 : 4),
        horizontal ? 8 : 4,
        horizontal ? 4 : 8,
        dark,
      );
      _rect(
        c,
        o.dx - (horizontal ? 3 : 1),
        o.dy - (horizontal ? 1 : 3),
        horizontal ? 4 : 2,
        horizontal ? 2 : 4,
        light,
      );
    }
    final w = at(0.12);
    _rect(c, w.dx - 5, w.dy + 4, 10, 16, const Color(0xFF14102A));
    _rect(c, w.dx - 3, w.dy + 6, 6, 12, const Color(0xFF6B5E8C));
  }

  void _island(Canvas c, Offset o, int i) {
    final x = o.dx, y = o.dy;
    final on = isUnlocked(i + 1);
    final half = _half(i);

    final left = on ? const Color(0xFF46397A) : const Color(0xFF382F5E);
    final body = on ? const Color(0xFF3A2E66) : const Color(0xFF2E2652);
    final right = on ? const Color(0xFF241C42) : const Color(0xFF1E183A);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..isAntiAlias = false
      ..color = const Color(0xFF110D24);

    final cone = Path()
      ..moveTo(x - half + 4, y + 22)
      ..lineTo(x + half - 4, y + 22)
      ..lineTo(x + half - 16, y + 44)
      ..lineTo(x + 22, y + 74)
      ..lineTo(x, y + 92)
      ..lineTo(x - 22, y + 74)
      ..lineTo(x - half + 16, y + 44)
      ..close();
    _p.color = body;
    c.drawPath(cone, _p);
    _poly(c, [
      Offset(x - half + 4, y + 22),
      Offset(x - 4, y + 22),
      Offset(x - 6, y + 80),
      Offset(x - 22, y + 74),
      Offset(x - half + 16, y + 44),
    ], left);
    _poly(c, [
      Offset(x + 10, y + 22),
      Offset(x + half - 4, y + 22),
      Offset(x + half - 16, y + 44),
      Offset(x + 22, y + 74),
      Offset(x, y + 92),
    ], right);
    c.drawPath(cone, outline);
    for (var k = 0; k < 4; k++) {
      final cx = x - half * 0.5 + k * half * 0.34 + (i * 7) % 9;
      _rect(c, cx, y + 30 + k * 8, 3, 12, const Color(0xFF6A58A8));
      _rect(c, cx + 3, y + 38 + k * 8, 3, 6, const Color(0xFF120D26));
    }

    _rect(c, x - half - 2, y - 2, half * 2 + 4, 28, const Color(0xFF110D24));
    _rect(
      c,
      x - half,
      y,
      half * 2,
      22,
      on ? const Color(0xFF6E6296) : const Color(0xFF584E7E),
    );
    _rect(
      c,
      x - half,
      y,
      half * 2,
      5,
      on ? const Color(0xFF9488BD) : const Color(0xFF7468A0),
    );
    _rect(c, x - half, y + 17, half * 2, 5, const Color(0xFF4B4172));
    final n = (half * 2 / 20).floor();
    for (var k = 0; k < n; k++) {
      _rect(c, x - half + 8 + k * 20, y + 22, 9, 9, const Color(0xFF4B4172));
      _rect(c, x - half + 8 + k * 20, y + 22, 9, 3, const Color(0xFF3A3160));
    }

    final moss = on ? const Color(0xFF7C8B2E) : const Color(0xFF55602F);
    _rect(c, x - half - 2, y - 6, half * 2 + 4, 6, moss);
    for (var k = 0; k < 13; k++) {
      final fx = x - half + k * 14 + ((k * 5 + i * 3) % 6);
      _rect(
        c,
        fx,
        y - 6,
        4,
        3,
        k.isEven ? const Color(0xFFD4B13A) : const Color(0xFF9DAF3C),
      );
      _rect(c, fx + 5, y + 1, 3, 3, const Color(0xFF3B4624));
    }

    for (final sx in [-half + 6, half - 28]) {
      for (var k = 0; k < 4; k++) {
        final gx = x + sx + k * 6;
        final gh = 8.0 + (k * 5 + i) % 7;
        final bend = sin(time.value * 2.2 + gx * 0.1) * 1.5;
        _rect(c, gx, y - 6 - gh, 3, gh, const Color(0xFF2F4A2A));
        _rect(
          c,
          gx + bend,
          y - 9 - gh,
          3,
          4,
          k.isEven ? const Color(0xFFE8663A) : const Color(0xFFD9B13A),
        );
      }
    }
  }

  void _tower(Canvas c, Offset o, int z) {
    final on = isUnlocked(z);
    final done = _completed(z);
    final sel = z == selected;
    final big = z == count;
    final t = time.value;
    var x = o.dx;
    if (sel && !on && shake.status == AnimationStatus.forward) {
      x += sin(shake.value * pi * 6) * 8;
    }
    final k = big ? 1.04 : 1.0;
    final top = o.dy - 94 * k;

    if (on) {
      final pulse = 0.5 + 0.5 * sin(t * 2.5 + z);
      final center = Offset(x, top + 48);
      final col = done ? const Color(0xFF4ADE80) : const Color(0xFFFACC15);
      final r = 92 * (0.9 + pulse * 0.1);
      c.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [col.withAlpha(sel ? 120 : 60), col.withAlpha(0)],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }

    _rect(c, x - 43, top - 5, 86, 100, const Color(0xFF110D24));
    _rect(c, x - 40, top, 80, 94, const Color(0xFF1C1634));
    final pillar = on ? const Color(0xFFA79BCB) : const Color(0xFF5E557E);
    final pillarHi = on ? const Color(0xFFD0C6EC) : const Color(0xFF7A709E);
    final pillarLo = on ? const Color(0xFF6E628F) : const Color(0xFF433B62);
    for (final px in [x - 40, x + 24]) {
      _rect(c, px, top + 4, 16, 90, pillar);
      _rect(c, px, top + 4, 4, 90, pillarHi);
      _rect(c, px + 12, top + 4, 4, 90, pillarLo);
    }
    _rect(c, x - 44, top - 7, 88, 12, const Color(0xFF231C3E));
    _rect(c, x - 40, top - 4, 80, 4, const Color(0xFF3A3060));
    _rect(c, x - 24, top + 6, 48, 88, const Color(0xFF2B170F));

    final dx = x - 20, dy = top + 10, dw = 40.0, dh = 84.0;
    if (on) {
      _openDoor(c, dx, dy, dw, dh, sel ? open.value : 0);
    } else {
      _rect(c, dx, dy, dw, dh, const Color(0xFF0B2E29));
      _rect(c, dx + 4, dy + 4, dw - 8, dh - 4, const Color(0xFF0F3B33));
      _rect(c, dx + 4, dy + 4, 4, dh - 4, const Color(0xFF14504A));
      _padlock(c, Offset(x, dy + 44));
    }

    if (sel) {
      final ay = top - 36 + sin(t * 5) * 6;
      _poly(
        c,
        [Offset(x - 21, ay - 3), Offset(x + 21, ay - 3), Offset(x, ay + 22)],
        const Color(0xFF12051F),
      );
      _poly(
        c,
        [Offset(x - 15, ay), Offset(x + 15, ay), Offset(x, ay + 16)],
        const Color(0xFFFDE047),
      );
    }
  }

  void _openDoor(Canvas c, double x, double y, double w, double h, double p) {
    p = p.clamp(0.0, 1.0);
    _rect(c, x - 2, y - 2, w + 4, h + 2, const Color(0xFF78350F));
    _rect(c, x, y, w, h, const Color(0xFF3E1C14));
    _rect(
      c,
      x + 2,
      y + 2,
      w - 4,
      h - 2,
      Color.lerp(const Color(0xFF1E293B), const Color(0xFFFEF08A), p * 0.55)!,
    );
    final leaf = (w - 6) * (1.0 - p * 0.78);
    _rect(c, x + 3, y + 3, leaf, h - 3, const Color(0xFF16A34A));
    if (leaf > 10) {
      _rect(c, x + 7, y + 9, leaf - 8, 24, const Color(0xFF22C55E));
      _rect(c, x + 7, y + 40, leaf - 8, 34, const Color(0xFF15803D));
    }
    _rect(c, x + 3 + leaf - 7, y + h * 0.5, 4, 8, const Color(0xFFFACC15));
  }

  void _padlock(Canvas c, Offset o) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..isAntiAlias = false
      ..color = const Color(0xFFD5DAE6);
    c.drawArc(Rect.fromLTWH(o.dx - 9, o.dy - 24, 18, 26), pi, pi, false, ring);
    c.drawRect(
      Rect.fromLTWH(o.dx - 9, o.dy - 12, 4, 14),
      Paint()..color = const Color(0xFFD5DAE6),
    );
    c.drawRect(
      Rect.fromLTWH(o.dx + 5, o.dy - 12, 4, 14),
      Paint()..color = const Color(0xFFD5DAE6),
    );
    _rect(c, o.dx - 18, o.dy - 2, 36, 30, const Color(0xFF2A1B00));
    _rect(c, o.dx - 16, o.dy, 32, 26, const Color(0xFFF4B400));
    _rect(c, o.dx - 16, o.dy + 18, 32, 8, const Color(0xFFC98B00));
    _rect(c, o.dx - 16, o.dy, 32, 4, const Color(0xFFFFD24D));
    _rect(c, o.dx - 3, o.dy + 8, 6, 11, const Color(0xFF3A2200));
  }

  void _torches(Canvas c, Offset o, int i) {
    final t = time.value;
    for (final side in [-1, 1]) {
      final tx = o.dx + side * 66.0;
      final ty = o.dy;
      final ph = i * 2.0 + side;
      final f = sin(t * 11 + ph) * 0.5 + sin(t * 17.3 + ph * 1.7) * 0.5;
      c.drawCircle(
        Offset(tx, ty - 34),
        20 + f * 2,
        Paint()..color = Color.fromRGBO(255, 150, 50, 0.16 + 0.05 * f),
      );
      _rect(c, tx - 2, ty - 24, 4, 24, const Color(0xFF7A4A24));
      _rect(c, tx - 6, ty - 30, 12, 7, const Color(0xFF4A2A14));
      final fh = 15 + f * 4;
      _rect(c, tx - 5, ty - 30 - fh, 10, fh, const Color(0xFFF97316));
      _rect(c, tx - 3, ty - 30 - fh * 0.78, 6, fh * 0.78, const Color(0xFFFBBF24));
      _rect(c, tx - 1.5, ty - 30 - fh * 0.5, 3, fh * 0.5, const Color(0xFFFDE68A));
      _rect(c, tx - 1, ty - 32 - fh - f * 2, 2, 4, const Color(0xFFFB923C));
    }
  }

  void _badge(Canvas c, Offset o, int z) {
    final on = isUnlocked(z);
    final done = _completed(z);
    final badge = Offset(o.dx, o.dy + 34);
    c.drawCircle(badge, 22, Paint()..color = const Color(0xFF0E0A1E));
    c.drawCircle(
      badge,
      17,
      Paint()
        ..color = done
            ? const Color(0xFF16A34A)
            : (on ? const Color(0xFFF59E0B) : const Color(0xFF475569)),
    );
    final tp = TextPainter(
      text: TextSpan(text: done ? '✓' : '$z', style: _text(22)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, badge - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}