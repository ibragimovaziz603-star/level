import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/pixel_skin.dart';
import '../widgets/skin_preview.dart';
import 'hub_art.dart';

// =====================================================================
//  PERSONAJ LOBI
//  Fon rasmi: hub_art.dart (kod ichida, pubspec kerak emas).
//  Animatsiyalar: shamolda tebranuvchi barg/butalar va plash, suzuvchi
//  bulutlar, dengiz to'lqini, tushayotgan barglar, shamol chiziqlari,
//  o't, yulduzlar, oy nuri, uchar yulduz, miltillovchi derazalar.
// =====================================================================

const double _kW = 1320;
const double _kH = 687;

class HubScreen extends StatefulWidget {
  final PixelSkin skin;
  final VoidCallback onBack;
  final VoidCallback onSkins;
  final VoidCallback onPlay;
  final VoidCallback onShop;

  const HubScreen({
    super.key,
    required this.skin,
    required this.onBack,
    required this.onSkins,
    required this.onPlay,
    required this.onShop,
  });

  static ui.Image? _image;
  static Future<ui.Image>? _future;

  /// main() ichida chaqirilsa, fon miltillamasdan chiqadi.
  static Future<void> preload() => _load().then((_) {});

  static Future<ui.Image> _load() => _future ??= () async {
        final codec = await ui.instantiateImageCodec(base64Decode(kHubArtBase64));
        final frame = await codec.getNextFrame();
        return _image = frame.image;
      }();

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier<double>(0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6)..start();
    if (HubScreen._image == null) {
      HubScreen._load().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  static TextStyle _text(double size) => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w900,
        color: Colors.white,
        fontFamily: 'sans-serif',
        height: 1.0,
        decoration: TextDecoration.none,
        shadows: const [Shadow(color: Color(0xFF000000), offset: Offset(2, 2))],
      );

  @override
  Widget build(BuildContext context) {
    final image = HubScreen._image;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B0A38), Color(0xFF1B1060)],
        ),
      ),
      child: LayoutBuilder(builder: (context, box) {
        // Keng telefonlarda faqat pastdagi dengiz kesiladi, tugmalar doim ko'rinadi.
        final s = min(box.maxWidth / _kW, box.maxHeight / 570);
        final left = (box.maxWidth - _kW * s) / 2;
        final top = max(0.0, (box.maxHeight - _kH * s) / 2);
        return SizedBox.expand(
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              if (image != null)
                Positioned(
                  left: left,
                  top: top,
                  width: _kW * s,
                  height: _kH * s,
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: SizedBox(width: _kW, height: _kH, child: _scene(image)),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _scene(ui.Image image) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _LobbyPainter(image, _time)),
          ),
        ),
        // Personaj orqasidagi yorug'lik: to'q kiyim fonga qo'shilib ketmaydi
        const Positioned(
          left: 608,
          top: 188,
          width: 244,
          height: 300,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 0.62,
                colors: [Color(0xB3C9B6FF), Color(0x558B6CF0), Color(0x008B6CF0)],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
        ),
        // Tanlangan personaj (ramka ichida)
        Positioned(
          left: 583,
          top: 192,
          width: 292,
          height: 292,
          child: SkinPreview(skin: widget.skin),
        ),
        Positioned(
          left: 628,
          top: 505,
          width: 204,
          height: 40,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(widget.skin.name, style: _text(29)),
            ),
          ),
        ),
        _button(const Rect.fromLTRB(9, 13, 186, 88), 'KIRISH', Icons.arrow_back_rounded,
            const Color(0xFF5B1A9E), widget.onBack),
        _button(const Rect.fromLTRB(963, 280, 1169, 358), 'SKINS (${kPixelSkins.length})',
            Icons.palette, const Color(0xFF6A1FB5), widget.onSkins),
        _button(const Rect.fromLTRB(963, 363, 1168, 442), 'IGRA', Icons.play_arrow_rounded,
            const Color(0xFFE32B2B), widget.onPlay, shine: true),
        _button(const Rect.fromLTRB(964, 448, 1168, 525), 'SHOP', Icons.storefront,
            const Color(0xFFF8900C), widget.onShop),
      ],
    );
  }

  Widget _button(Rect r, String label, IconData icon, Color color, VoidCallback onTap,
      {bool shine = false}) {
    return Positioned.fromRect(
      rect: r,
      child: _LobbyButton(
        label: label,
        icon: icon,
        color: color,
        onTap: onTap,
        time: shine ? _time : null,
      ),
    );
  }
}

/// Tiniq piksel knopka: hover'da kattalashib yorishadi, bosilganda ichkariga
/// botadi va ustidan yaltiroq chiziq o'tadi.
class _LobbyButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final ValueNotifier<double>? time;

  const _LobbyButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.time,
  });

  @override
  State<_LobbyButton> createState() => _LobbyButtonState();
}

class _LobbyButtonState extends State<_LobbyButton> with TickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 160),
  );
  late final AnimationController _hover =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
  late final AnimationController _flash =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  bool _busy = false;

  @override
  void dispose() {
    _press.dispose();
    _hover.dispose();
    _flash.dispose();
    super.dispose();
  }

  /// Animatsiya ko'rinib ulgurishi uchun o'tish biroz kechiktiriladi.
  Future<void> _tap() async {
    if (_busy) return;
    _busy = true;
    _flash.forward(from: 0);
    await _press.forward().orCancel.catchError((_) {});
    if (!mounted) return;
    await _press.reverse().orCancel.catchError((_) {});
    if (!mounted) return;
    _busy = false;
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: _tap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          _hover.forward();
          _flash.forward(from: 0);
        },
        onExit: (_) => _hover.reverse(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _press.forward(),
          onTapCancel: () {
            if (!_busy) _press.reverse();
          },
          onTap: _tap,
          child: AnimatedBuilder(
            animation: Listenable.merge([_press, _hover, _flash, widget.time]),
            builder: (_, __) => _face(),
          ),
        ),
      ),
    );
  }

  Widget _face() {
    final p = Curves.easeOut.transform(_press.value);
    final h = Curves.easeOutBack.transform(_hover.value);
    final t = widget.time?.value;
    final pulse = t == null ? 0.0 : 0.5 + 0.5 * sin(t * 2.6);
    // IGRA knopkasida har 3 soniyada o'zi yaltiraydi
    var sweep = _flash.isAnimating ? _flash.value : -1.0;
    if (sweep < 0 && t != null && t % 3 < 0.5) sweep = (t % 3) / 0.5;

    Color shade(Color to, double k) => Color.lerp(widget.color, to, k)!;
    ShapeBorder shape(double r) =>
        BeveledRectangleBorder(borderRadius: BorderRadius.circular(r));

    // kichraymaydi (scale >= 1), shuning uchun fondagi eski knopka ko'rinmaydi
    return Transform.scale(
      scale: 1 + 0.07 * h,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: const Color(0xFF12051F),
          shape: shape(11),
          shadows: [
            BoxShadow(
              color: shade(Colors.white, 0.3)
                  .withAlpha((200 * max(_hover.value, pulse * 0.6)).round().clamp(0, 255)),
              blurRadius: 18,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: DecoratedBox(
            decoration: ShapeDecoration(color: shade(Colors.black, 0.45), shape: shape(8)),
            child: Padding(
              // bosilganda yuqori qism pastga botadi
              padding: EdgeInsets.fromLTRB(3, 2 + 6 * p, 3, 8 - 6 * p),
              child: ClipPath(
                clipper: ShapeBorderClipper(shape: shape(7)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        shade(Colors.white, 0.20 + 0.12 * _hover.value),
                        shade(Colors.white, 0.10 * _hover.value),
                        shade(Colors.black, 0.12),
                      ],
                      stops: const [0, 0.18, 1],
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (sweep >= 0)
                        FractionalTranslation(
                          translation: Offset(-1.0 + 2.0 * sweep, 0),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(-1, -0.4),
                                end: Alignment(1, 0.4),
                                colors: [Color(0x00FFFFFF), Color(0x66FFFFFF), Color(0x00FFFFFF)],
                                stops: [0.35, 0.5, 0.65],
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(widget.icon, color: Colors.white, size: 36),
                                const SizedBox(width: 10),
                                Text(widget.label, style: _HubScreenState._text(27)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
//  MANZARA VA ANIMATSIYALAR
// =====================================================================

/// Shamol ta'sir qiladigan joy (rasm piksellarida).
class _Sway {
  final double x, y, rx, ry, ax, ay, speed;
  const _Sway(this.x, this.y, this.rx, this.ry, this.ax, this.ay, this.speed);
}

const List<_Sway> _sways = [
  // ustundagi va zinadagi barglar
  _Sway(40, 140, 60, 100, 4.5, 1.6, 1.7),
  _Sway(115, 100, 40, 80, 3.5, 1.2, 2.0),
  _Sway(30, 300, 70, 100, 5.0, 1.8, 1.6),
  _Sway(30, 450, 60, 90, 4.5, 1.6, 1.9),
  _Sway(80, 505, 70, 55, 3.5, 1.4, 2.2),
  _Sway(185, 510, 45, 70, 3.5, 1.2, 2.1),
  _Sway(235, 600, 50, 80, 3.5, 1.2, 1.8),
  // o'ng qirg'oqdagi butalar
  _Sway(900, 545, 80, 34, 3.0, 1.0, 2.0),
  _Sway(1040, 540, 120, 36, 3.0, 1.0, 1.7),
  _Sway(1270, 545, 90, 50, 3.5, 1.2, 1.9),
  // yigitning plashi va sochi
  _Sway(315, 505, 75, 70, 4.0, 2.0, 2.6),
  _Sway(362, 370, 55, 45, 1.4, 0.6, 2.4),
  // bulutlar (sekin suzadi)
  _Sway(420, 235, 130, 80, 9.0, 1.5, 0.35),
  _Sway(505, 300, 110, 50, 8.0, 1.0, 0.28),
  _Sway(1120, 240, 190, 80, 10.0, 1.5, 0.30),
  _Sway(1260, 180, 120, 80, 8.0, 1.0, 0.25),
];

/// Ustidan hech narsa o'tmaydigan joylar: sarlavha, tugmalar, ramka.
const List<Rect> _uiRects = [
  Rect.fromLTRB(10, 14, 184, 86),
  Rect.fromLTRB(352, 20, 966, 64),
  Rect.fromLTRB(586, 156, 874, 560),
  Rect.fromLTRB(964, 280, 1168, 524),
];

/// Rasm ustiga tortilgan to'r: uchlarini siljitib, barg va suv qimirlatiladi.
class _Mesh {
  static const double cell = 8;
  static final int cols = (_kW / cell).ceil();
  static final int rows = (_kH / cell).ceil();
  static final _Mesh instance = _Mesh._();

  late final Float32List base;
  late final Float32List pos;
  late final Uint16List indices;
  // har bir uch uchun: [uch raqami] -> (sway raqami, kuchi)
  final List<List<(int, double)>> weights = [];
  late final Float32List water;

  _Mesh._() {
    final n = (cols + 1) * (rows + 1);
    base = Float32List(n * 2);
    water = Float32List(n);
    var v = 0;
    for (var r = 0; r <= rows; r++) {
      for (var c = 0; c <= cols; c++) {
        final x = min(c * cell, _kW);
        final y = min(r * cell, _kH);
        base[v * 2] = x;
        base[v * 2 + 1] = y;
        final list = <(int, double)>[];
        final edge = c == 0 || r == 0 || c == cols || r == rows;
        final ui_ = _uiRects.any((u) => u.inflate(cell).contains(Offset(x, y)));
        if (!edge && !ui_) {
          for (var i = 0; i < _sways.length; i++) {
            final s = _sways[i];
            final dx = (x - s.x) / s.rx;
            final dy = (y - s.y) / s.ry;
            final d = dx * dx + dy * dy;
            if (d < 1) list.add((i, (1 - d) * (1 - d * 0.3)));
          }
          final startY = x < 860 ? 512.0 : 568.0;
          if (x > 565 && y > startY) {
            water[v] = min(1.0, (y - startY) / 40) * min(1.0, (x - 565) / 50);
          }
        }
        weights.add(list);
        v++;
      }
    }
    pos = Float32List.fromList(base);
    final idx = <int>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final a = r * (cols + 1) + c;
        final b = a + cols + 1;
        idx.addAll([a, a + 1, b, a + 1, b + 1, b]);
      }
    }
    indices = Uint16List.fromList(idx);
  }

  void update(double t) {
    final gust = 0.8 + 0.35 * sin(t * 0.55) + 0.15 * sin(t * 1.3);
    for (var v = 0; v < weights.length; v++) {
      final x = base[v * 2];
      final y = base[v * 2 + 1];
      var dx = 0.0, dy = 0.0;
      for (final (i, w) in weights[v]) {
        final s = _sways[i];
        final a = t * s.speed + y * 0.035 + x * 0.018;
        dx += w * s.ax * gust * (sin(a) + 0.3 * sin(a * 2.3 + y * 0.08));
        dy += w * s.ay * gust * sin(t * s.speed * 1.3 + x * 0.05);
      }
      final wt = water[v];
      if (wt > 0) dx += wt * 3.0 * sin(t * 1.9 + y * 0.24 + x * 0.006);
      pos[v * 2] = x + dx;
      pos[v * 2 + 1] = y + dy;
    }
  }
}

class _LobbyPainter extends CustomPainter {
  final ui.Image image;
  final ValueNotifier<double> time;

  _LobbyPainter(this.image, this.time)
      : _shader = ui.ImageShader(
          image,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.identity().storage,
          filterQuality: FilterQuality.low,
        ),
        super(repaint: time);

  final ui.ImageShader _shader;
  final Paint _fill = Paint()..isAntiAlias = false;

  void _rect(Canvas c, double x, double y, double w, double h, Color col) {
    _fill.color = col;
    c.drawRect(Rect.fromLTWH(x, y, w, h), _fill);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final mesh = _Mesh.instance..update(t);
    canvas.drawVertices(
      ui.Vertices.raw(
        ui.VertexMode.triangles,
        mesh.pos,
        textureCoordinates: mesh.base,
        indices: mesh.indices,
      ),
      BlendMode.srcOver,
      Paint()..shader = _shader,
    );

    // zarralar tugmalar va ramka ustiga chiqmaydi
    for (final r in _uiRects) {
      canvas.clipRect(r, clipOp: ui.ClipOp.difference);
    }

    _moon(canvas, t);
    _stars(canvas, t);
    _comet(canvas, t);
    _windows(canvas, t);
    _water(canvas, t);
    _grass(canvas, t);
    _wind(canvas, t);
    _leaves(canvas, t);
    canvas.restore();
  }

  void _glow(Canvas c, Offset o, double r, Color col) {
    c.drawCircle(
      o,
      r,
      Paint()..shader = ui.Gradient.radial(o, r, [col, col.withAlpha(0)]),
    );
  }

  void _moon(Canvas c, double t) {
    final p = 0.5 + 0.5 * sin(t * 1.1);
    _glow(c, const Offset(526, 135), 100 + p * 16,
        const Color(0xFFFFB4C8).withAlpha((28 + p * 24).round()));
  }

  void _star(Canvas c, double x, double y, double k, double u) {
    if (k <= 0.05) return;
    final col = const Color(0xFFF3E8FF).withAlpha((255 * k).round());
    final len = u * (1 + (k * 3).floor());
    _rect(c, x - len, y - u / 2, len * 2, u, col);
    _rect(c, x - u / 2, y - len, u, len * 2, col);
  }

  void _stars(Canvas c, double t) {
    const big = [
      Offset(1045, 32),
      Offset(842, 127),
      Offset(929, 90),
      Offset(1153, 140),
      Offset(1233, 72),
    ];
    for (var i = 0; i < big.length; i++) {
      final k = max(0.0, sin(t * (1.4 + i * 0.23) + i * 2.1));
      _star(c, big[i].dx, big[i].dy, k, 3);
      _glow(c, big[i], 16, const Color(0xFFC084FC).withAlpha((90 * k).round()));
    }
    final rnd = Random(5);
    for (var i = 0; i < 45; i++) {
      final x = 200 + rnd.nextDouble() * 1100;
      final y = 8 + rnd.nextDouble() * 140;
      final k = pow(max(0.0, sin(t * (0.8 + rnd.nextDouble()) + i)), 4).toDouble();
      if ((Offset(x, y) - const Offset(526, 135)).distance < 75) continue;
      _rect(c, x, y, 2, 2, Colors.white.withAlpha((200 * k).round()));
    }
  }

  void _comet(Canvas c, double t) {
    final p = (t % 4.5) / 2.0;
    if (p > 1) return;
    const a = Offset(880, 186), b = Offset(1110, 100), d = Offset(1186, 27);
    Offset at(double v) =>
        a * ((1 - v) * (1 - v)) + b * (2 * v * (1 - v)) + d * (v * v);
    for (var i = 0; i < 12; i++) {
      final v = p - i * 0.018;
      if (v < 0) break;
      final o = at(v);
      final s = 6.0 - i * 0.4;
      _rect(c, o.dx - s / 2, o.dy - s / 2, s, s,
          const Color(0xFFF5D0FE).withAlpha((230 * (1 - i / 12) * sin(p * pi)).round()));
    }
    _glow(c, at(p), 22, const Color(0xFFD8B4FE).withAlpha((140 * sin(p * pi)).round()));
  }

  void _windows(Canvas c, double t) {
    const win = [
      Offset(1295, 364), Offset(1267, 363), Offset(1238, 368), Offset(1315, 365),
      Offset(1228, 412), Offset(1278, 471), Offset(1293, 468), Offset(1222, 502),
      Offset(1233, 503), Offset(1174, 504), Offset(1183, 504), Offset(934, 496),
      Offset(942, 496), Offset(878, 499),
    ];
    for (var i = 0; i < win.length; i++) {
      final k = 0.5 + 0.3 * sin(t * 2.3 + i * 1.7) + 0.2 * sin(t * 7.1 + i * 4.3);
      _glow(c, win[i], 15,
          const Color(0xFFFFB45C).withAlpha((100 * k).clamp(0, 255).round()));
    }
  }

  void _water(Canvas c, double t) {
    final rnd = Random(21);
    for (var i = 0; i < 80; i++) {
      // yarmi oy/ramka aksi atrofida, qolgani butun dengizda
      final x = i.isEven ? 660 + rnd.nextDouble() * 150 : 580 + rnd.nextDouble() * 730;
      final y = 575 + rnd.nextDouble() * 108;
      final k = max(0.0, sin(t * (1.5 + rnd.nextDouble() * 1.5) + i));
      final w = 6 + rnd.nextDouble() * 14;
      final col = i.isEven ? const Color(0xFFFFB3D1) : const Color(0xFFB794F6);
      _rect(c, x + sin(t + i) * 4, y, w * k, 2, col.withAlpha((190 * k).round()));
    }
  }

  void _grass(Canvas c, double t) {
    // (boshlanishi, tugashi, yer balandligi)
    const patches = [
      (148.0, 196.0, 549.0),
      (262.0, 326.0, 590.0),
      (500.0, 560.0, 591.0),
      (236.0, 300.0, 687.0),
    ];
    const tones = [Color(0xFF1F1656), Color(0xFF2E2470), Color(0xFF4A3A96)];
    final rnd = Random(9);
    for (final (x0, x1, y) in patches) {
      for (var x = x0; x < x1; x += 5) {
        final h = 8 + rnd.nextDouble() * 14;
        final bend = sin(t * 2.2 + x * 0.06) * 4 + sin(t * 0.55) * 3 + 2;
        final col = tones[rnd.nextInt(3)];
        const n = 5;
        for (var i = 0; i < n; i++) {
          final f = i / n;
          _rect(c, x + bend * f * f, y - h * (f + 1 / n), i < 3 ? 3 : 2, h / n + 1, col);
        }
      }
    }
  }

  void _wind(Canvas c, double t) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;
    for (var i = 0; i < 4; i++) {
      final period = 5.0 + i * 1.3;
      final p = ((t + i * 2.4) % period) / period;
      final x = -200 + p * 1700;
      final y = 110.0 + i * 125;
      final path = Path()..moveTo(x, y);
      for (var j = 1; j <= 16; j++) {
        path.lineTo(x + j * 9, y + sin(j * 0.35 + t * 2 + i) * 7);
      }
      paint.color = const Color(0xFFE9D5FF).withAlpha((65 * sin(p * pi)).round());
      c.drawPath(path, paint);
    }
  }

  void _leaves(Canvas c, double t) {
    final rnd = Random(3);
    const tones = [
      (Color(0xFF17123F), Color(0xFF3F4A78), Color(0xFF6E6AA8)),
      (Color(0xFF211052), Color(0xFF5B2E91), Color(0xFF9B5DD0)),
    ];
    for (var i = 0; i < 18; i++) {
      final period = 8 + rnd.nextDouble() * 8;
      final offset = rnd.nextDouble() * period;
      final p = ((t + offset) % period) / period;
      final startX = -60 + rnd.nextDouble() * 500;
      final startY = -30 + rnd.nextDouble() * 300;
      final x = startX + p * (500 + rnd.nextDouble() * 700) + sin(t * 2 + i) * 18;
      final y = startY + p * 520 + sin(t * 1.4 + i * 2) * 14;
      final (dark, mid, light) = tones[i % 2];
      final u = 2.5 + (i % 3) * 0.6;
      c.save();
      c.translate(x, y);
      c.rotate(sin(t * 1.8 + i) * 1.2 + i);
      c.scale(u, u * (0.35 + 0.65 * sin(t * 3 + i).abs()));
      _rect(c, -3, -1, 6, 2, dark);
      _rect(c, -2, -2, 4, 4, dark);
      _rect(c, -2, -1, 4, 2, mid);
      _rect(c, -1, -1, 2, 1, light);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _LobbyPainter old) => old.image != image;
}