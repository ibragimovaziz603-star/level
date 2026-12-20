import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'art_background.dart';

// =====================================================================
//  KIRISH EKRANI
//  Piksel manzara: minora, o'tirgan ritsar, qilich, osmon, tog'lar,
//  quyosh botishi, qasr, tuman va panjara.
//
//  Animatsiyalar: suzuvchi bulutlar, shamol chiziqlari, tushayotgan
//  barglar, uchayotgan qushlar, quyosh nuri, qasr derazalari miltillashi,
//  bayroq yaltirashi, qilich yaltirashi, tuman, o't tebranishi, uchqunlar.
//
//  Ishlatilishi (main.dart):
//    EntryScreen(onSolo: ..., onOnline: ..., subtitle: '...')
// =====================================================================

class EntryScreen extends StatefulWidget {
  final VoidCallback onSolo;
  final VoidCallback onOnline;
  final String subtitle;

  const EntryScreen({
    super.key,
    required this.onSolo,
    required this.onOnline,
    this.subtitle = 'Nayzalar, tuzoqlar va kutilmagan sovg\'alar!',
  });

  /// main() ichida chaqirsangiz, rasm oldindan tayyor bo'ladi (miltillashsiz)
  static Future<void> preload() => EntryArt.load().then((_) {});

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  EntryArt? _art;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _time.value = elapsed.inMicroseconds / 1000000.0;
    })..start();
    EntryArt.load().then((a) {
      if (mounted) setState(() => _art = a);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final k = (box.maxWidth / 1288.0).clamp(0.45, 1.6).toDouble();
      return Stack(
        fit: StackFit.expand,
        children: [
          if (_art == null)
            const ColoredBox(color: Color(0xFF3D6FD8))
          else
            CustomPaint(
              painter: _ScenePainter(_art!, _time),
              size: Size.infinite,
            ),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, v, child) {
                return Opacity(
                  opacity: v,
                  child: Transform.translate(
                    offset: Offset(0, (1 - v) * -40 * k),
                    child: child,
                  ),
                );
              },
              child: _buildUi(k, box.maxWidth),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildUi(double k, double maxW) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _time,
          builder: (_, __) => Transform.translate(
            offset: Offset(0, sin(_time.value * 1.6) * 3.0 * k),
            child: _TitlePanel(k: k, maxWidth: maxW),
          ),
        ),
        SizedBox(height: 16 * k),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16 * k),
          child: Text(
            widget.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: (15.5 * k).clamp(11.0, 22.0).toDouble(),
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0E1226),
              letterSpacing: 0.3,
              shadows: const [
                Shadow(color: Color(0x55FFFFFF), offset: Offset(0, 1), blurRadius: 0),
              ],
            ),
          ),
        ),
        SizedBox(height: 38 * k),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PixelButton(
              label: 'ONLINE',
              color: const Color(0xFF3B82F6),
              width: 148 * k,
              height: 62 * k,
              k: k,
              onTap: widget.onOnline,
            ),
            SizedBox(width: 22 * k),
            _PixelButton(
              label: 'SOLO',
              color: const Color(0xFF16A34A),
              width: 134 * k,
              height: 62 * k,
              k: k,
              onTap: widget.onSolo,
            ),
          ],
        ),
      ],
    );
  }
}

// =====================================================================
//  RASM MA'LUMOTINI YUKLASH (RLE -> ui.Image)
// =====================================================================

class EntryArt {
  final ui.Image base;
  final List<ui.Image> clouds;
  final Path towerClip;

  EntryArt(this.base, this.clouds, this.towerClip);

  static Future<EntryArt>? _future;
  static Future<EntryArt> load() => _future ??= _build();

  static Future<EntryArt> _build() async {
    final base = await _decode(kArtBase, kArtW, kArtH);
    final clouds = <ui.Image>[];
    for (final c in kArtClouds) {
      clouds.add(await _decode(c.rows, c.w, c.h));
    }

    // bulutlar minora ortidan chiqishi uchun kesish chizig'i
    final path = Path();
    final right = kArtW.toDouble() + 40;
    path.moveTo(right, 0);
    path.lineTo(kArtTowerEdge[0].toDouble(), 0);
    for (int y = 0; y < kArtTowerEdge.length; y++) {
      path.lineTo(kArtTowerEdge[y].toDouble(), y.toDouble());
      path.lineTo(kArtTowerEdge[y].toDouble(), y + 1.0);
    }
    path.lineTo(kArtTowerEdge.last.toDouble(), kArtH.toDouble());
    path.lineTo(right, kArtH.toDouble());
    path.close();

    return EntryArt(base, clouds, path);
  }

  static Future<ui.Image> _decode(List<String> rows, int w, int h) {
    final bytes = Uint8List(w * h * 4);
    for (int y = 0; y < h; y++) {
      final line = rows[y];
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
        if (ch != '.') {
          final idx = kArtAlphabet.indexOf(ch);
          final col = kArtPalette[idx];
          for (int k = 0; k < n; k++) {
            final o = (y * w + x + k) * 4;
            bytes[o] = (col >> 16) & 0xFF;
            bytes[o + 1] = (col >> 8) & 0xFF;
            bytes[o + 2] = col & 0xFF;
            bytes[o + 3] = 0xFF;
          }
        }
        x += n;
      }
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(bytes, w, h, ui.PixelFormat.rgba8888, (ui.Image im) => done.complete(im));
    return done.future;
  }
}

// =====================================================================
//  MANZARA VA ANIMATSIYALAR
// =====================================================================

class _Blade {
  final double x;
  final double h;
  final double phase;
  final int tone;
  const _Blade(this.x, this.h, this.phase, this.tone);
}

class _ScenePainter extends CustomPainter {
  final EntryArt art;
  final ValueNotifier<double> time;

  _ScenePainter(this.art, this.time) : super(repaint: time);

  static const List<double> _cloudSpeed = [1.8, 1.2, 0.9, 1.5, 1.0, 1.1, 0.8];

  // barglar boshlang'ich joyi (rasmdagi barglar bilan bir xil)
  static const List<List<double>> _leafStart = [
    [80, 45],
    [198, 54],
    [304, 76],
    [269, 141],
    [210, 170],
    [150, 20],
    [340, 110],
  ];

  static const List<List<double>> _birdStart = [
    [362, 74],
    [317, 89],
    [327, 96],
  ];

  static const List<List<String>> _leafFrames = [
    [
      '..DDD..',
      '.DGGGD.',
      'DGLLGGD',
      '.DGLGD.',
      '..DDD..',
    ],
    [
      '....DD.',
      '..DDGGD',
      '.DGLLGD',
      'DGGLGD.',
      'DGGD...',
      '.DD....',
    ],
    [
      '..DD...',
      '.DGGD..',
      '.DGLD..',
      '.DGGD..',
      '..DD...',
    ],
    [
      '.DD....',
      'DGGD...',
      'DGLGGD.',
      '.DGLLGD',
      '..DDGGD',
      '....DD.',
    ],
  ];

  static const Map<String, Color> _leafPal = {
    'D': Color(0xFF2E8B3A),
    'G': Color(0xFF4CBB45),
    'L': Color(0xFF8EE35E),
  };

  static const List<List<String>> _birdFrames = [
    [
      'X.....X',
      '.X...X.',
      '..XXX..',
    ],
    [
      'XX...XX',
      '..XXX..',
    ],
    [
      '..XXX..',
      '.X...X.',
      'X.....X',
    ],
  ];
  static const List<int> _birdSeq = [0, 1, 2, 1];
  static const Map<String, Color> _birdPal = {'X': Color(0xFF111B45)};

  static final List<_Blade> _blades = _makeBlades();

  static List<_Blade> _makeBlades() {
    final rnd = Random(11);
    final list = <_Blade>[];
    void zone(double x0, double x1, double step) {
      for (double x = x0; x < x1; x += step) {
        list.add(_Blade(
          x + rnd.nextDouble() * 1.5,
          5.0 + rnd.nextDouble() * 7.0,
          rnd.nextDouble() * 6.28,
          rnd.nextInt(3),
        ));
      }
    }

    zone(0, 26, 2.4);
    zone(122, 190, 2.8);
    zone(262, 384, 2.6);
    return list;
  }

  final Paint _img = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;
  final Paint _fill = Paint()..isAntiAlias = false;

  void _cell(Canvas c, double x, double y, double w, double h, Color col) {
    _fill.color = col;
    c.drawRect(Rect.fromLTWH(x, y, w, h), _fill);
  }

  void _sprite(Canvas c, List<String> rows, Map<String, Color> pal, double x, double y) {
    final px = x.roundToDouble();
    final py = y.roundToDouble();
    for (int r = 0; r < rows.length; r++) {
      final row = rows[r];
      int i = 0;
      while (i < row.length) {
        final ch = row[i];
        if (ch == '.') {
          i++;
          continue;
        }
        int j = i;
        while (j < row.length && row[j] == ch) {
          j++;
        }
        _cell(c, px + i, py + r, (j - i).toDouble(), 1, pal[ch]!);
        i = j;
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = time.value;
    final w = kArtW.toDouble();
    final h = kArtH.toDouble();

    final scale = max(size.width / w, size.height / h);
    final ox = (size.width - w * scale) / 2;
    final oy = (size.height - h * scale) * 0.75;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(ox, oy);
    canvas.scale(scale);

    // 1) asosiy rasm
    canvas.drawImageRect(art.base, Rect.fromLTWH(0, 0, w, h), Rect.fromLTWH(0, 0, w, h), _img);

    // 2) quyosh nuri (nafas oladi)
    final pulse = 0.5 + 0.5 * sin(t * 1.3);
    for (int i = 0; i < 5; i++) {
      final r = kSunR + 3.0 + i * 5.0 + pulse * 2.5;
      final a = (0.16 - i * 0.027) * (0.7 + 0.5 * pulse);
      _fill.color = Color.fromRGBO(255, 224, 160, a.clamp(0.0, 1.0).toDouble());
      canvas.drawCircle(Offset(kSunX, kSunY), r, _fill);
    }

    // 3) suzuvchi bulutlar (minora ortidan chiqadi)
    canvas.save();
    canvas.clipPath(art.towerClip, doAntiAlias: false);
    for (int i = 0; i < kArtClouds.length; i++) {
      final c = kArtClouds[i];
      final cw = c.w.toDouble();
      final ch = c.h.toDouble();
      final span = w + cw + 24.0;
      final x = ((c.x + _cloudSpeed[i % _cloudSpeed.length] * t + cw + 12.0) % span) - cw - 12.0;
      canvas.drawImageRect(
        art.clouds[i],
        Rect.fromLTWH(0, 0, cw, ch),
        Rect.fromLTWH(x.roundToDouble(), c.y.toDouble(), cw, ch),
        _img,
      );
    }
    canvas.restore();

    // 4) shamol chiziqlari
    for (int i = 0; i < 6; i++) {
      final len = 14.0 + i * 3.0;
      final speed = 26.0 + i * 5.0;
      final period = (w + len + 60) / speed;
      final local = ((t + i * 2.3) % (period * 2));
      if (local > period) continue;
      final x = local * speed - len - 20;
      final y = 12.0 + i * 17.0 + sin(i * 1.7) * 6.0;
      final a = 0.20 * sin(local / period * pi);
      _cell(canvas, x.roundToDouble(), y.roundToDouble(), len, 1, Color.fromRGBO(235, 242, 255, a.clamp(0.0, 1.0).toDouble()));
      _cell(canvas, (x + len * 0.3).roundToDouble(), y.roundToDouble() + 1, len * 0.5, 1, Color.fromRGBO(235, 242, 255, (a * 0.6).clamp(0.0, 1.0).toDouble()));
    }

    // 5) bayroq (minoradagi) yaltirashi
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(28, 14, 25, 49));
    for (int y = 14; y < 64; y++) {
      final off = ((t * 7 + y * 0.7) % 34) - 6;
      _cell(canvas, 28 + off, y.toDouble(), 3, 1, const Color(0x1AB4C8FF));
    }
    canvas.restore();

    // 6) qilich yaltirashi
    final gp = (t % 6.5) / 1.3;
    if (gp < 1) {
      final gy = 136 + gp * 40;
      final ga = sin(gp * pi);
      _cell(canvas, 118, gy.roundToDouble(), 2, 3, Color.fromRGBO(255, 255, 255, (0.75 * ga).clamp(0.0, 1.0).toDouble()));
      _cell(canvas, 119, gy.roundToDouble() - 1, 1, 5, Color.fromRGBO(255, 250, 220, (0.45 * ga).clamp(0.0, 1.0).toDouble()));
    }

    // 7) qasr derazalari miltillashi
    for (int i = 0; i < kArtWindows.length; i++) {
      final wd = kArtWindows[i];
      final f = sin(t * (2.3 + i * 0.7) + i * 1.9) + sin(t * 5.1 + i * 3.3) * 0.5;
      final glow = 0.5 + 0.5 * sin(t * 3 + i);
      _cell(
        canvas,
        wd[0] - 1.5,
        wd[1] - 1.5,
        wd[2] + 3.0,
        wd[3] + 3.0,
        Color.fromRGBO(255, 170, 70, 0.08 + 0.10 * glow),
      );
      if (f < -1.15) {
        _cell(canvas, wd[0].toDouble(), wd[1].toDouble(), wd[2].toDouble(), wd[3].toDouble(), const Color(0xFF2B3A7A));
      }
    }

    // 8) tuman (pastdagi bulutlar ustida sekin suzadi)
    for (int i = 0; i < 5; i++) {
      final mw = 60.0 + i * 14.0;
      final speed = 2.2 + i * 0.7;
      final y = 150.0 + i * 11.0;
      final span = w + mw + 40;
      final x = ((i * 83.0 + speed * t) % span) - mw - 20;
      final a = 0.10 + 0.04 * sin(t * 0.6 + i);
      final col = Color.fromRGBO(222, 226, 255, a);
      _cell(canvas, x.roundToDouble(), y, mw, 3, col);
      _cell(canvas, (x + mw * 0.18).roundToDouble(), y - 2, mw * 0.64, 2, col);
      _cell(canvas, (x + mw * 0.38).roundToDouble(), y - 4, mw * 0.26, 2, col);
    }

    // 9) uchqunlar (ritsar yonida)
    for (int i = 0; i < 9; i++) {
      final bx = 24.0 + i * 15.0 + sin(t * 0.7 + i * 2.1) * 6.0;
      final by = 130.0 + (i % 4) * 14.0 + cos(t * 0.9 + i * 1.3) * 5.0;
      final blink = 0.5 + 0.5 * sin(t * 2.6 + i * 1.9);
      if (blink > 0.25) {
        _cell(canvas, bx.roundToDouble() - 1, by.roundToDouble() - 1, 3, 3, Color.fromRGBO(255, 240, 150, 0.10 * blink));
        _cell(canvas, bx.roundToDouble(), by.roundToDouble(), 1, 1, Color.fromRGBO(255, 245, 170, 0.85 * blink));
      }
    }

    // 10) qushlar
    for (int i = 0; i < _birdStart.length; i++) {
      final speed = 5.0 + i * 1.4;
      final span = w + 80.0;
      final x = ((_birdStart[i][0] - speed * t + 20) % span + span) % span - 20;
      final y = _birdStart[i][1] + sin(t * 0.9 + i * 1.7) * 3.5;
      final f = _birdSeq[((t * 5 + i * 1.3).floor() % 4 + 4) % 4];
      _sprite(canvas, _birdFrames[f], _birdPal, x, y);
    }

    // 11) tushayotgan barglar
    for (int i = 0; i < _leafStart.length; i++) {
      final vx = 5.5 + (i % 3) * 2.2;
      final vy = 3.2 + (i % 4) * 1.1;
      final x = ((_leafStart[i][0] + vx * t + sin(t * 1.1 + i) * 3.0 + 20) % (w + 40)) - 20;
      final y = ((_leafStart[i][1] + vy * t + 15) % (h + 30)) - 15;
      final f = ((t * 3 + i) % 4).floor();
      _sprite(canvas, _leafFrames[f], _leafPal, x, y);
    }

    // 12) shamolda tebranadigan o't
    const darkG = Color(0xFF1E3B2C);
    const midG = Color(0xFF2E5E34);
    const lightG = Color(0xFF55903C);
    final gust = 0.6 + 0.4 * sin(t * 0.5);
    for (final b in _blades) {
      final sway = sin(t * 1.9 + b.phase) * 0.8 + gust * 0.9;
      final bh = b.h.roundToDouble();
      final col = b.tone == 0 ? darkG : (b.tone == 1 ? midG : lightG);
      _cell(canvas, b.x.roundToDouble(), h - (bh * 0.5).roundToDouble(), 1, (bh * 0.5).roundToDouble(), col);
      _cell(canvas, (b.x + sway * 0.5).roundToDouble(), h - (bh * 0.8).roundToDouble(), 1, (bh * 0.3).roundToDouble() + 1, col);
      _cell(canvas, (b.x + sway).roundToDouble(), h - bh, 1, (bh * 0.2).roundToDouble() + 1, lightG);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => old.art != art;
}

// =====================================================================
//  PIKSEL SHRIFT (5x7)
// =====================================================================

class _PixelFont {
  static const Map<String, List<String>> g = {
    'A': ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
    'B': ['####.', '#...#', '#...#', '####.', '#...#', '#...#', '####.'],
    'C': ['.###.', '#...#', '#....', '#....', '#....', '#...#', '.###.'],
    'D': ['####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.'],
    'E': ['#####', '#....', '#....', '####.', '#....', '#....', '#####'],
    'F': ['#####', '#....', '#....', '####.', '#....', '#....', '#....'],
    'G': ['.###.', '#...#', '#....', '#.###', '#...#', '#...#', '.####'],
    'H': ['#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
    'I': ['.###.', '..#..', '..#..', '..#..', '..#..', '..#..', '.###.'],
    'J': ['..###', '...#.', '...#.', '...#.', '...#.', '#..#.', '.##..'],
    'K': ['#...#', '#..#.', '#.#..', '##...', '#.#..', '#..#.', '#...#'],
    'L': ['#....', '#....', '#....', '#....', '#....', '#....', '#####'],
    'M': ['#...#', '##.##', '#.#.#', '#.#.#', '#...#', '#...#', '#...#'],
    'N': ['#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#'],
    'O': ['.###.', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
    'P': ['####.', '#...#', '#...#', '####.', '#....', '#....', '#....'],
    'Q': ['.###.', '#...#', '#...#', '#...#', '#.#.#', '#..#.', '.##.#'],
    'R': ['####.', '#...#', '#...#', '####.', '#.#..', '#..#.', '#...#'],
    'S': ['.####', '#....', '#....', '.###.', '....#', '....#', '####.'],
    'T': ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..'],
    'U': ['#...#', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'],
    'V': ['#...#', '#...#', '#...#', '#...#', '#...#', '.#.#.', '..#..'],
    'W': ['#...#', '#...#', '#...#', '#.#.#', '#.#.#', '##.##', '#...#'],
    'X': ['#...#', '#...#', '.#.#.', '..#..', '.#.#.', '#...#', '#...#'],
    'Y': ['#...#', '#...#', '.#.#.', '..#..', '..#..', '..#..', '..#..'],
    'Z': ['#####', '....#', '...#.', '..#..', '.#...', '#....', '#####'],
    '0': ['.###.', '#...#', '#..##', '#.#.#', '##..#', '#...#', '.###.'],
    '1': ['..#..', '.##..', '..#..', '..#..', '..#..', '..#..', '.###.'],
    '2': ['.###.', '#...#', '....#', '...#.', '..#..', '.#...', '#####'],
    '3': ['####.', '....#', '....#', '.###.', '....#', '....#', '####.'],
    '4': ['...#.', '..##.', '.#.#.', '#..#.', '#####', '...#.', '...#.'],
    '5': ['#####', '#....', '####.', '....#', '....#', '#...#', '.###.'],
    '6': ['..##.', '.#...', '#....', '####.', '#...#', '#...#', '.###.'],
    '7': ['#####', '....#', '...#.', '..#..', '.#...', '.#...', '.#...'],
    '8': ['.###.', '#...#', '#...#', '.###.', '#...#', '#...#', '.###.'],
    '9': ['.###.', '#...#', '#...#', '.####', '....#', '...#.', '.##..'],
    '!': ['..#..', '..#..', '..#..', '..#..', '..#..', '.....', '..#..'],
    '.': ['.....', '.....', '.....', '.....', '.....', '.##..', '.##..'],
    ',': ['.....', '.....', '.....', '.....', '.##..', '..#..', '.#...'],
    '-': ['.....', '.....', '.....', '#####', '.....', '.....', '.....'],
    '+': ['.....', '..#..', '..#..', '#####', '..#..', '..#..', '.....'],
    ':': ['.....', '.##..', '.##..', '.....', '.##..', '.##..', '.....'],
    '\'': ['..#..', '..#..', '.#...', '.....', '.....', '.....', '.....'],
    '>': ['#....', '.#...', '..#..', '...#.', '..#..', '.#...', '#....'],
    ' ': ['.....', '.....', '.....', '.....', '.....', '.....', '.....'],
  };

  static double measure(String text, double ux) {
    if (text.isEmpty) return 0;
    return (text.length * 6 - 1) * ux;
  }

  static void draw(Canvas canvas, String text, double x, double y, double ux, double uy, Color color) {
    final p = Paint()
      ..isAntiAlias = false
      ..color = color;
    for (int ci = 0; ci < text.length; ci++) {
      final rows = g[text[ci].toUpperCase()] ?? g[' ']!;
      final gx = x + ci * 6 * ux;
      for (int r = 0; r < 7; r++) {
        final row = rows[r];
        int i = 0;
        while (i < 5) {
          if (row[i] != '#') {
            i++;
            continue;
          }
          int j = i;
          while (j < 5 && row[j] == '#') {
            j++;
          }
          canvas.drawRect(Rect.fromLTWH(gx + i * ux, y + r * uy, (j - i) * ux, uy), p);
          i = j;
        }
      }
    }
  }
}

// =====================================================================
//  SARLAVHA PANELI
// =====================================================================

class _TitlePanel extends StatelessWidget {
  final double k;
  final double maxWidth;
  const _TitlePanel({required this.k, required this.maxWidth});

  static const String _text = 'PIXEL DEVIL TROLL';

  @override
  Widget build(BuildContext context) {
    double ux = max(2.0, (3.5 * k).roundToDouble());
    final double uy = max(3.0, (4.7 * k).roundToDouble());
    // juda tor ekranda sig'ishi uchun
    final maxTextW = maxWidth * 0.82 - 60 * k;
    while (ux > 2 && _PixelFont.measure(_text, ux) > maxTextW) {
      ux -= 1;
    }
    final textW = _PixelFont.measure(_text, ux);
    final textH = 7 * uy;
    final padX = 26 * k;
    final padY = 20 * k;
    final shadow = max(4.0, (6 * k).roundToDouble());
    final w = textW + padX * 2;
    final h = textH + padY * 2;
    return CustomPaint(
      size: Size(w + shadow, h + shadow),
      painter: _TitlePainter(w: w, h: h, ux: ux, uy: uy, shadow: shadow, border: max(3.0, (4 * k).roundToDouble()), padX: padX, padY: padY),
    );
  }
}

class _TitlePainter extends CustomPainter {
  final double w, h, ux, uy, shadow, border, padX, padY;
  _TitlePainter({
    required this.w,
    required this.h,
    required this.ux,
    required this.uy,
    required this.shadow,
    required this.border,
    required this.padX,
    required this.padY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    // soya
    p.color = const Color(0x8C2A3A7A);
    canvas.drawRect(Rect.fromLTWH(shadow, shadow, w, h), p);
    // chegara
    p.color = Colors.black;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p);
    // ichki fon
    p.color = const Color(0xFF1D1D20);
    canvas.drawRect(Rect.fromLTWH(border, border, w - border * 2, h - border * 2), p);
    // ichki yengil chiziq (yuqori/chap)
    p.color = const Color(0xFF2C2C32);
    canvas.drawRect(Rect.fromLTWH(border, border, w - border * 2, max(1.0, border * 0.4)), p);
    canvas.drawRect(Rect.fromLTWH(border, border, max(1.0, border * 0.4), h - border * 2), p);
    // matn: soya + sariq
    _PixelFont.draw(canvas, 'PIXEL DEVIL TROLL', padX + ux * 0.8, padY + uy * 0.7, ux, uy, const Color(0xFF7A5200));
    _PixelFont.draw(canvas, 'PIXEL DEVIL TROLL', padX, padY, ux, uy, const Color(0xFFF7BE1C));
    // matn ustidagi yengil yaltirash
    _PixelFont.draw(canvas, 'PIXEL DEVIL TROLL', padX, padY - uy * 0.0, ux, uy * 0.0001, const Color(0x00000000));
  }

  @override
  bool shouldRepaint(covariant _TitlePainter old) => old.w != w || old.h != h || old.ux != ux || old.uy != uy;
}

// =====================================================================
//  PIKSEL TUGMA
// =====================================================================

class _PixelButton extends StatefulWidget {
  final String label;
  final Color color;
  final double width;
  final double height;
  final double k;
  final VoidCallback onTap;

  const _PixelButton({
    required this.label,
    required this.color,
    required this.width,
    required this.height,
    required this.k,
    required this.onTap,
  });

  @override
  State<_PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<_PixelButton> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final shadow = max(4.0, (6 * widget.k).roundToDouble());
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _down = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: CustomPaint(
          size: Size(widget.width + shadow, widget.height + shadow),
          painter: _ButtonPainter(
            label: widget.label,
            color: widget.color,
            bw: widget.width,
            bh: widget.height,
            shadow: shadow,
            k: widget.k,
            hover: _hover,
            down: _down,
          ),
        ),
      ),
    );
  }
}

class _ButtonPainter extends CustomPainter {
  final String label;
  final Color color;
  final double bw, bh, shadow, k;
  final bool hover, down;

  _ButtonPainter({
    required this.label,
    required this.color,
    required this.bw,
    required this.bh,
    required this.shadow,
    required this.k,
    required this.hover,
    required this.down,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final border = max(3.0, (4 * k).roundToDouble());
    final ox = down ? (shadow * 0.7).roundToDouble() : (hover ? -(shadow * 0.2).roundToDouble() : 0.0);
    final oy = ox;

    // soya
    p.color = const Color(0x8C1A2250);
    canvas.drawRect(Rect.fromLTWH(shadow, shadow, bw, bh), p);

    // chegara
    p.color = Colors.black;
    canvas.drawRect(Rect.fromLTWH(ox, oy, bw, bh), p);

    // ichki rang
    final fill = hover ? Color.lerp(color, Colors.white, 0.14)! : color;
    p.color = fill;
    canvas.drawRect(Rect.fromLTWH(ox + border, oy + border, bw - border * 2, bh - border * 2), p);

    // yuqori yengil, pastki to'q chiziq (hajm)
    final hi = max(2.0, (3 * k).roundToDouble());
    p.color = Color.lerp(fill, Colors.white, 0.28)!;
    canvas.drawRect(Rect.fromLTWH(ox + border, oy + border, bw - border * 2, hi), p);
    p.color = Color.lerp(fill, Colors.black, 0.28)!;
    canvas.drawRect(Rect.fromLTWH(ox + border, oy + bh - border - hi, bw - border * 2, hi), p);

    // matn
    final ux = max(2.0, (2.5 * k).roundToDouble());
    final uy = max(3.0, (3.4 * k).roundToDouble());
    final tw = _PixelFont.measure(label, ux);
    final tx = ox + (bw - tw) / 2;
    final ty = oy + (bh - 7 * uy) / 2;
    _PixelFont.draw(canvas, label, tx + ux * 0.7, ty + uy * 0.7, ux, uy, const Color(0x66000000));
    _PixelFont.draw(canvas, label, tx, ty, ux, uy, Colors.white);
  }

  @override
  bool shouldRepaint(covariant _ButtonPainter old) =>
      old.hover != hover || old.down != down || old.color != color || old.label != label || old.bw != bw;
}