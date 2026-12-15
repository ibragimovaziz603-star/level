import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const PixelDevilApp());

enum ScreenType { entry, hub, skins, zones, play }

class PixelSkin {
  final int id;
  final String name;
  final String kind;
  final Color body;
  final Color shade;
  final Color accent;

  const PixelSkin(this.id, this.name, this.kind, this.body, this.shade, this.accent);
}

const List<PixelSkin> kPixelSkins = [
  PixelSkin(0, 'Oq-Kulrang Mushuk', 'cat', Color(0xFFF8FAFC), Color(0xFF94A3B8), Color(0xFFF472B6)),
  PixelSkin(1, 'Baquvvat Kalamush', 'rat', Color(0xFF9CA3AF), Color(0xFF4B5563), Color(0xFFFCA5A5)),
  PixelSkin(2, 'Shoshqaloq Mushuk', 'cat', Color(0xFFFF9F1C), Color(0xFFC2410C), Color(0xFFFDE047)),
  PixelSkin(3, 'Uyquchi Sher', 'lion', Color(0xFFEAB308), Color(0xFF92400E), Color(0xFFFEF08A)),
  PixelSkin(4, 'Asab Buzar G\'oz', 'goose', Color(0xFFF1F5F9), Color(0xFFCBD5E1), Color(0xFFFB923C)),
  PixelSkin(5, 'Jahlidor Baqa', 'frog', Color(0xFF22C55E), Color(0xFF15803D), Color(0xFFFEF08A)),
  PixelSkin(6, 'Kulgili Arvoh', 'ghost', Color(0xFFE2E8F0), Color(0xFF94A3B8), Color(0xFF38BDF8)),
  PixelSkin(7, 'Temir Robot', 'robot', Color(0xFF64748B), Color(0xFF334155), Color(0xFF22D3EE)),
  PixelSkin(8, 'Tungi Mushuk', 'cat', Color(0xFF334155), Color(0xFF0F172A), Color(0xFFFACC15)),
  PixelSkin(9, 'Oq Kalamush', 'rat', Color(0xFFF1F5F9), Color(0xFF94A3B8), Color(0xFFFB7185)),
  PixelSkin(10, 'Qizil Sher', 'lion', Color(0xFFEF4444), Color(0xFF991B1B), Color(0xFFFDE047)),
  PixelSkin(11, 'Yashil G\'oz', 'goose', Color(0xFF84CC16), Color(0xFF4D7C0F), Color(0xFFF97316)),
  PixelSkin(12, 'Botqoq Baqa', 'frog', Color(0xFF10B981), Color(0xFF065F46), Color(0xFFFBBF24)),
  PixelSkin(13, 'Pushti Mushuk', 'cat', Color(0xFFF472B6), Color(0xFFBE185D), Color(0xFFFDF2F8)),
  PixelSkin(14, 'Kulrang Kalamush', 'rat', Color(0xFF6B7280), Color(0xFF374151), Color(0xFFF87171)),
  PixelSkin(15, 'Qirol Sher', 'lion', Color(0xFFF59E0B), Color(0xFF78350F), Color(0xFFFEF9C3)),
  PixelSkin(16, 'Sariq G\'oz', 'goose', Color(0xFFFACC15), Color(0xFFCA8A04), Color(0xFFEA580C)),
  PixelSkin(17, 'Neon Robot', 'robot', Color(0xFF0284C7), Color(0xFF1E3A8A), Color(0xFF67E8F9)),
  PixelSkin(18, 'Soya Arvoh', 'ghost', Color(0xFFCBD5E1), Color(0xFF64748B), Color(0xFFA855F7)),
  PixelSkin(19, 'VIP Mushuk', 'cat', Color(0xFF8B5CF6), Color(0xFF5B21B6), Color(0xFFFDE047)),
];

class PixelDevilApp extends StatefulWidget {
  const PixelDevilApp({super.key});
  @override
  State<PixelDevilApp> createState() => _PixelDevilAppState();
}

class _PixelDevilAppState extends State<PixelDevilApp> {
  ScreenType screen = ScreenType.entry;
  PixelSkin skin = kPixelSkins.first;
  int zone = 1;
  String? banner;
  bool showWinOverlay = false;
  late DevilPixelGame game;

  @override
  void initState() {
    super.initState();
    game = _createGame(1);
  }

  DevilPixelGame _createGame(int z) => DevilPixelGame(
        skin: skin,
        zone: z,
        onBanner: (m) {
          if (!mounted) return;
          setState(() => banner = m);
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted && banner == m) setState(() => banner = null);
          });
        },
        onZoneFinished: () {
          if (!mounted) return;
          setState(() => showWinOverlay = true);
        },
      );

  void startZone(int z) {
    setState(() {
      zone = z;
      showWinOverlay = false;
      banner = null;
      screen = ScreenType.play;
      game = _createGame(z);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF4EBD9),
        body: SafeArea(
          child: Stack(
            children: [
              if (screen == ScreenType.entry) _entryScreen(),
              if (screen == ScreenType.hub) _hubScreen(),
              if (screen == ScreenType.skins) _skinsScreen(),
              if (screen == ScreenType.zones) _zonesScreen(),
              if (screen == ScreenType.play) _playScreen(),
              if (banner != null)
                Positioned(
                  top: 12,
                  left: 24,
                  right: 24,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Text(
                        banner!,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entryScreen() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'PIXEL DEVIL TROLL',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 1.5),
            ),
            const SizedBox(height: 8),
            const Text('Mushuk va kalamushlar, nayzalar va kutilmagan sovg\'alar!'),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () => setState(() => banner = 'ONLINE rejim tez orada! Hozir SOLO ni bosing.'),
                  child: const Text('ONLINE'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                  onPressed: () => setState(() => screen = ScreenType.hub),
                  child: const Text('SOLO'),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _hubScreen() => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(onPressed: () => setState(() => screen = ScreenType.entry), child: const Text('<- Kirish')),
                const Text('PERSONAJ LOBI', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(width: 60),
              ],
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCE7A6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.black, width: 2),
                        ),
                        child: SizedBox(
                          width: 112,
                          height: 112,
                          child: CustomPaint(painter: PixelCharacterPainter(skin: skin, walkPhase: 0.4, facingRight: true)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(skin.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () => setState(() => screen = ScreenType.skins),
                        child: const Text('SKINS (20)'),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
                        onPressed: () => setState(() => screen = ScreenType.zones),
                        child: const Text('IGRA'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _skinsScreen() => Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(onPressed: () => setState(() => screen = ScreenType.hub), child: const Text('HOME')),
                Text('Tanlangan: ${skin.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                itemCount: kPixelSkins.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (_, i) {
                  final s = kPixelSkins[i];
                  final active = s.id == skin.id;
                  return GestureDetector(
                    onTap: () => setState(() {
                      skin = s;
                      game.setSkin(s);
                    }),
                    child: Container(
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFFFEF08A) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: active ? Colors.red : Colors.black, width: active ? 2.5 : 1.2),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: CustomPaint(painter: PixelCharacterPainter(skin: s, walkPhase: 0.5, facingRight: true)),
                          ),
                          const SizedBox(height: 4),
                          Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );

  Widget _zonesScreen() => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(onPressed: () => setState(() => screen = ScreenType.hub), child: const Text('HOME')),
                const Text('5 ZONA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(width: 60),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: 5,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final z = i + 1;
                  const desc = [
                    'Maxsus ssenariy: 2-chuqur kengayishi, qaytish va 1s tiklanish',
                    'Eshikka yaqinlashganda qochadigan finish',
                    'Kutilmagan sovg\'a yoki troll qutilari',
                    'Bosganda tushib ketadigan pol + nayzalar',
                    'Barcha tuzoqlar va sovg\'alar birga',
                  ];
                  return ListTile(
                    tileColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Colors.black26)),
                    title: Text('Zona $z', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(desc[i]),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                      onPressed: () => startZone(z),
                      child: const Text('BOSHLASH'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );

  Widget _playScreen() => Stack(
        children: [
          GameWidget(game: game),
          Positioned(
            top: 10,
            left: 12,
            child: Row(
              children: [
                ElevatedButton(
                  onPressed: () => setState(() {
                    showWinOverlay = false;
                    screen = ScreenType.zones;
                  }),
                  child: const Text('Zonalar'),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: () => setState(() {
                    showWinOverlay = false;
                    screen = ScreenType.hub;
                  }),
                  child: const Text('HOME'),
                ),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 12,
            child: Row(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  onPressed: () => game.freeze2s(),
                  child: const Text('Qotirish'),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
                  onPressed: () => game.reverse4s(),
                  child: const Text('Teskari'),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 18,
            left: 18,
            child: Row(
              children: [
                _moveBtn(Icons.arrow_left, (v) => game.left = v),
                const SizedBox(width: 10),
                _moveBtn(Icons.arrow_right, (v) => game.right = v),
              ],
            ),
          ),
          Positioned(
            bottom: 18,
            right: 18,
            child: GestureDetector(
              onTapDown: (_) => game.player.jump(),
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(color: Color(0xFFDC2626), shape: BoxShape.circle),
                child: const Center(child: Text('JUMP', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              ),
            ),
          ),
          if (showWinOverlay)
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.amber, width: 2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'ZONA $zone TUGADI!',
                      style: const TextStyle(color: Colors.amber, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          onPressed: () => startZone(zone),
                          child: const Text('Qayta'),
                        ),
                        const SizedBox(width: 10),
                        if (zone < 5)
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                            onPressed: () => startZone(zone + 1),
                            child: const Text('Keyingi Zona ->'),
                          )
                        else
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                            onPressed: () => setState(() {
                              showWinOverlay = false;
                              screen = ScreenType.zones;
                            }),
                            child: const Text('Zonalar menyusi'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      );

  Widget _moveBtn(IconData icon, void Function(bool) onState) => Listener(
        onPointerDown: (_) => onState(true),
        onPointerUp: (_) => onState(false),
        onPointerCancel: (_) => onState(false),
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: Colors.white, size: 34),
        ),
      );
}

class PixelCharacterPainter extends CustomPainter {
  final PixelSkin skin;
  final double walkPhase;
  final bool facingRight;

  PixelCharacterPainter({
    required this.skin,
    required this.walkPhase,
    required this.facingRight,
  });

  void _px(Canvas canvas, double unit, int gx, int gy, int gw, int gh, Color color) {
    canvas.drawRect(
      Rect.fromLTWH(gx * unit, gy * unit, gw * unit, gh * unit),
      Paint()..color = color,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 16.0;
    canvas.save();
    if (!facingRight) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    final bob = (sin(walkPhase * pi * 2) * 0.6).round();
    final legShift = (sin(walkPhase * pi * 2) * 1.5).round();
    const outline = Color(0xFF18181B);

    final tailSwing = (cos(walkPhase * pi * 2) * 1.0).round();
    if (skin.kind == 'rat') {
      _px(canvas, unit, 0, 10 + tailSwing, 3, 1, skin.accent);
      _px(canvas, unit, 2, 9 + tailSwing, 2, 1, skin.accent);
    } else {
      _px(canvas, unit, 1, 6 + tailSwing, 2, 5, skin.shade);
      _px(canvas, unit, 2, 5 + tailSwing, 2, 2, skin.body);
    }

    if (skin.kind == 'cat' || skin.kind == 'lion') {
      _px(canvas, unit, 4, 2 + bob, 2, 2, outline);
      _px(canvas, unit, 10, 2 + bob, 2, 2, outline);
      _px(canvas, unit, 4, 3 + bob, 1, 1, skin.accent);
      _px(canvas, unit, 10, 3 + bob, 1, 1, skin.accent);
    } else if (skin.kind == 'rat') {
      _px(canvas, unit, 4, 2 + bob, 3, 3, outline);
      _px(canvas, unit, 10, 2 + bob, 3, 3, outline);
      _px(canvas, unit, 5, 3 + bob, 1, 1, skin.accent);
      _px(canvas, unit, 11, 3 + bob, 1, 1, skin.accent);
    } else if (skin.kind == 'goose') {
      _px(canvas, unit, 12, 5 + bob, 3, 2, skin.accent);
    }

    _px(canvas, unit, 3, 4 + bob, 10, 8, outline);
    _px(canvas, unit, 4, 5 + bob, 8, 6, skin.body);
    _px(canvas, unit, 4, 9 + bob, 8, 2, skin.shade);

    _px(canvas, unit, 5, 6 + bob, 2, 2, Colors.white);
    _px(canvas, unit, 9, 6 + bob, 2, 2, Colors.white);
    _px(canvas, unit, 6, 7 + bob, 1, 1, outline);
    _px(canvas, unit, 10, 7 + bob, 1, 1, outline);
    _px(canvas, unit, 8, 8 + bob, 1, 1, skin.accent);

    _px(canvas, unit, 4 + legShift, 12, 3, 3, outline);
    _px(canvas, unit, 5 + legShift, 12, 2, 2, skin.shade);
    _px(canvas, unit, 9 - legShift, 12, 3, 3, outline);
    _px(canvas, unit, 10 - legShift, 12, 2, 2, skin.shade);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PixelCharacterPainter old) =>
      old.skin.id != skin.id || old.walkPhase != walkPhase || old.facingRight != facingRight;
}

class PixelDoorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 12.0;
    void p(int x, int y, int w, int h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x * u, y * u, w * u, h * u), Paint()..color = c);

    p(1, 0, 10, 16, const Color(0xFF3E1C14));
    p(2, 1, 8, 15, const Color(0xFF78350F));
    p(3, 2, 6, 14, const Color(0xFF16A34A));
    p(4, 3, 4, 5, const Color(0xFF22C55E));
    p(4, 9, 4, 6, const Color(0xFF15803D));
    p(8, 8, 1, 2, const Color(0xFFFACC15));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FloorBlock extends PositionComponent {
  bool visible = true;
  final double baseX;
  final double baseWidth;

  FloorBlock({
    required this.baseX,
    required double baseY,
    required this.baseWidth,
    required double height,
  }) : super(position: Vector2(baseX, baseY), size: Vector2(baseWidth, height));

  void setGeometry(double newX, double newWidth) {
    position.x = newX;
    size.x = newWidth;
  }

  void restoreGeometry() {
    position.x = baseX;
    size.x = baseWidth;
    visible = true;
  }

  @override
  void render(Canvas canvas) {
    if (!visible || size.x <= 0) return;
    canvas.drawRect(
      Rect.fromLTWH(-0.6, 0, size.x + 1.2, size.y),
      Paint()..color = const Color(0xFF18181B),
    );
  }
}

class DevilPixelGame extends FlameGame with KeyboardEvents {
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
  final Random _rng = Random();
  final List<FloorBlock> _blocks = [];
  final List<SpearBolt> _spears = [];
  final List<SpearPort> _ports = [];
  final List<MysteryBox> _boxes = [];

  // 1-zona ssenariy bosqichlari:
  // 0: 1-chuqurga kelganda yo'qoladi
  // 1: 1-chuqurdan o'tgach, 2-chuqurga sakramoqchi bo'lganda bo'shliq kengayadi (1 sakrashda o'tib bo'lmaydi)
  // 2: Orqaga qaytganda 1 soniya ichida joyiga qaytadi va 1 sakrashda bemalol o'tish mumkin bo'ladi
  int z1Stage = 0;
  double _z1RestoreTimer = 0;
  bool _z1Restoring = false;

  double _spearCooldown = 0;
  double _dodgeCooldown = 0;
  bool left = false;
  bool right = false;
  bool frozen = false;
  bool reversed = false;
  double speedMult = 1.0;
  bool finished = false;

  final double groundY = 430;
  final Vector2 startPos = Vector2(70, 326);

  void setSkin(PixelSkin s) {
    skin = s;
    if (isMounted) player.skin = s;
  }

  @override
  Color backgroundColor() => const Color(0xFFF4EBD9);

  @override
  Future<void> onLoad() async {
    // 1-zona bloklari (boshlanishida choklarsiz bitta uzluksiz yer ko'rinishida):
    // [0] : 0..240
    // [1] : 240..325 (1-tushib ketadigan yer)
    // [2] : 325..465 (oraliq yer)
    // [3] : 465..545 (2-tushib ketadigan yer)
    // [4] : 545..1400 (oxirigacha yer; 2-chuqur kengayganda boshlanishi 685 ga siljiydi)
    if (zone == 1) {
      const defs = [
        (0.0, 240.0),
        (240.0, 85.0),
        (325.0, 140.0),
        (465.0, 80.0),
        (545.0, 855.0),
      ];
      for (final (bx, bw) in defs) {
        final blk = FloorBlock(baseX: bx, baseY: groundY, baseWidth: bw, height: 260);
        _blocks.add(blk);
        add(blk);
      }
      finishDoor = FinishDoorComponent(position: Vector2(840, groundY - 76), size: Vector2(56, 76));
      add(finishDoor);
    } else {
      final blk = FloorBlock(baseX: 0, baseY: groundY, baseWidth: 1400, height: 260);
      _blocks.add(blk);
      add(blk);

      finishDoor = FinishDoorComponent(position: Vector2(820, groundY - 76), size: Vector2(56, 76));
      add(finishDoor);

      if (zone == 4 || zone == 5) {
        final p1 = SpearPort(position: Vector2(250, groundY - 32), dirX: 1);
        final p2 = SpearPort(position: Vector2(560, groundY - 32), dirX: -1);
        _ports.addAll([p1, p2]);
        addAll([p1, p2]);
      }
      if (zone == 3 || zone == 5) {
        final b1 = MysteryBox(position: Vector2(335, groundY - 42));
        final b2 = MysteryBox(position: Vector2(645, groundY - 42));
        _boxes.addAll([b1, b2]);
        addAll([b1, b2]);
      }
    }

    player = AnimatedHero(skin: skin)..position = startPos.clone();
    add(player);
  }

  bool isGroundSolidAt(double footX, double footY) {
    if (footY < groundY - 6 || footY > groundY + 18) return false;
    for (final blk in _blocks) {
      if (blk.visible && blk.size.x > 0) {
        if (footX >= blk.position.x && footX <= blk.position.x + blk.size.x) {
          return true;
        }
      }
    }
    return false;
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

  void respawnPlayer() {
    if (finished) return;
    frozen = false;
    reversed = false;
    speedMult = 1.0;
    player.position = startPos.clone();
    player.vy = 0;

    if (zone == 1) {
      // 2-chuqur kengaygan bosqichga yetib borgan bo'lsa, qayta tirilganda ham kengaygan holda qoladi
      if (z1Stage >= 1 && z1Stage < 2) {
        _expandSecondGap();
      }
    } else {
      for (final s in _spears) {
        s.removeFromParent();
      }
      _spears.clear();
    }
  }

  void _expandSecondGap() {
    if (_blocks.length < 5) return;
    _blocks[3].visible = false;
    // Chuqur 465 dan 685 gacha kengayadi (~220px) — 1 sakrashda o'tib bo'lmaydigan masofa
    _blocks[4].setGeometry(685.0, 715.0);
  }

  void _startRestoreSecondGap() {
    if (_z1Restoring) return;
    _z1Restoring = true;
    _z1RestoreTimer = 1.0; // 1 soniyadan keyin joyiga qaytadi
    onBanner?.call('Orqaga qaytdi! 1 soniyada joyiga qaytadi...');
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_dodgeCooldown > 0) _dodgeCooldown -= dt;

    if (_z1Restoring) {
      _z1RestoreTimer -= dt;
      if (_z1RestoreTimer <= 0) {
        _z1Restoring = false;
        z1Stage = 2;
        // Asl holat: [3] 465..545 ko'rinadi, [4] 545..1400 joyiga qaytadi -> 1 sakrashda bemalol o'tish mumkin
        _blocks[3].restoreGeometry();
        _blocks[4].restoreGeometry();
        onBanner?.call('Joyiga qaytdi! Endi sakrab o\'ting!');
      }
    }

    if (zone == 1 && !finished) {
      final centerX = player.position.x + player.size.x * 0.5;
      final goingLeft = left && !right;

      // 1) 1-chuqurga kelganda yer yo'qoladi
      if (z1Stage == 0 && centerX >= 235) {
        _blocks[1].visible = false;
      }

      // 2) 1-chuqurdan o'tib, 2-chuqur oldidan sakraganda bo'shliq kengayadi (1 sakrashda o'tib bo'lmaydi)
      if (z1Stage == 0 && centerX >= 435 && !player.grounded) {
        z1Stage = 1;
        _expandSecondGap();
        onBanner?.call('Chuqur kengayib ketdi! 1 sakrashda o\'tib bo\'lmaydi!');
      }

      // 3) Kengaygan joydan sakrab/harakatlanib orqaga qaytganda 1 soniyada joyiga qaytadi
      if (z1Stage == 1 && !_z1Restoring && goingLeft && centerX <= 462) {
        _startRestoreSecondGap();
      }
    }

    if (_ports.isNotEmpty && !finished) {
      _spearCooldown += dt;
      if (_spearCooldown >= (zone == 5 ? 1.15 : 1.75)) {
        _spearCooldown = 0;
        for (final p in _ports) {
          final bolt = SpearBolt(
            position: Vector2(p.position.x + (p.dirX > 0 ? 22 : -18), p.position.y + 11),
            dirX: p.dirX,
          );
          _spears.add(bolt);
          add(bolt);
        }
      }
    }

    final pRect = Rect.fromLTWH(player.position.x, player.position.y, player.size.x, player.size.y);
    final fRect = Rect.fromLTWH(finishDoor.position.x, finishDoor.position.y, finishDoor.size.x, finishDoor.size.y);

    if ((zone == 2 || zone == 5) && !finished && _dodgeCooldown <= 0 && pRect.inflate(38).overlaps(fRect)) {
      _dodgeCooldown = 1.1;
      finishDoor.position.x = finishDoor.position.x > 600 ? 210 : 820;
      onBanner?.call('Eshik qochib ketdi! Quving!');
    }

    for (final b in List<MysteryBox>.from(_boxes)) {
      if (!b.opened && pRect.overlaps(Rect.fromLTWH(b.position.x, b.position.y, b.size.x, b.size.y))) {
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
      if (pRect.overlaps(Rect.fromLTWH(bolt.position.x, bolt.position.y, bolt.size.x, bolt.size.y))) {
        respawnPlayer();
        return;
      }
      if (bolt.position.x < -80 || bolt.position.x > 1350) {
        bolt.removeFromParent();
        _spears.remove(bolt);
      }
    }

    if (!finished && pRect.overlaps(fRect)) {
      finished = true;
      onZoneFinished?.call();
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    left = keysPressed.contains(LogicalKeyboardKey.keyA) || keysPressed.contains(LogicalKeyboardKey.arrowLeft);
    right = keysPressed.contains(LogicalKeyboardKey.keyD) || keysPressed.contains(LogicalKeyboardKey.arrowRight);
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.space || event.logicalKey == LogicalKeyboardKey.keyW)) {
      player.jump();
    }
    return KeyEventResult.handled;
  }
}

class AnimatedHero extends PositionComponent with HasGameReference<DevilPixelGame> {
  PixelSkin skin;
  double vy = 0;
  bool grounded = false;
  bool facingRight = true;
  double animTimer = 0;

  AnimatedHero({required this.skin}) : super(size: Vector2(48, 48));

  void jump() {
    if (grounded && !game.frozen && !game.finished) {
      vy = -365;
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
    ).paint(canvas, Size(size.x, size.y));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.frozen || game.finished) return;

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

    position.x = (position.x + dir * 215 * game.speedMult * dt).clamp(10, 1100);
    vy += 940 * dt;
    final prevBottom = position.y + size.y;
    position.y += vy * dt;
    final nextBottom = position.y + size.y;

    final leftFoot = position.x + size.x * 0.25;
    final rightFoot = position.x + size.x * 0.75;
    final centerFoot = position.x + size.x * 0.5;

    final hasFloorUnder = vy >= 0 &&
        prevBottom <= game.groundY + 12 &&
        nextBottom >= game.groundY &&
        (game.isGroundSolidAt(leftFoot, game.groundY) ||
            game.isGroundSolidAt(rightFoot, game.groundY) ||
            game.isGroundSolidAt(centerFoot, game.groundY));

    if (hasFloorUnder) {
      position.y = game.groundY - size.y;
      vy = 0;
      grounded = true;
    } else {
      grounded = false;
    }

    if (position.y > 560) {
      game.respawnPlayer();
    }
  }
}

class FinishDoorComponent extends PositionComponent {
  FinishDoorComponent({required super.position, required super.size});
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    PixelDoorPainter().paint(canvas, Size(size.x, size.y));
  }
}

class SpearPort extends RectangleComponent {
  final double dirX;
  SpearPort({required Vector2 position, required this.dirX})
      : super(position: position, size: Vector2(22, 32), paint: Paint()..color = const Color(0xFF09090B));
}

class SpearBolt extends PositionComponent {
  final double dirX;
  SpearBolt({required Vector2 position, required this.dirX}) : super(position: position, size: Vector2(36, 12));

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.save();
    if (dirX < 0) {
      canvas.translate(size.x, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawRect(Rect.fromLTWH(0, size.y * 0.35, size.x * 0.65, size.y * 0.3), Paint()..color = const Color(0xFF92400E));
    final tip = Path()
      ..moveTo(size.x * 0.65, 0)
      ..lineTo(size.x, size.y * 0.5)
      ..lineTo(size.x * 0.65, size.y)
      ..close();
    canvas.drawPath(tip, Paint()..color = const Color(0xFFDC2626));
    canvas.restore();
  }
}

class MysteryBox extends PositionComponent {
  bool opened = false;
  MysteryBox({required Vector2 position}) : super(position: position, size: Vector2(36, 36));

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.x, size.y), const Radius.circular(6)),
      Paint()..color = const Color(0xFFF59E0B),
    );
    final tp = TextPainter(
      text: const TextSpan(text: '?', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 20)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((size.x - tp.width) / 2, (size.y - tp.height) / 2));
  }
}