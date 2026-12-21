import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'skins/sprites.dart';
import 'skins/entry_screen.dart';
import 'zones/zone_1.dart';
import 'zones/zone_2.dart';
import 'zones/zone_3.dart';
import 'zones/zone_4.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadAllSprites();
  await EntryScreen.preload();
  runApp(const PixelDevilApp());
}

enum ScreenType { entry, hub, skins, zones, play }

class PixelSkin {
  final int id;
  final String name;
  final String kind;
  final Color body;
  final Color shade;
  final Color accent;
  final bool isHuman;
  final double bellyScale;

  const PixelSkin(
    this.id,
    this.name,
    this.kind,
    this.body,
    this.shade,
    this.accent, {
    this.isHuman = false,
    this.bellyScale = 1.0,
  });
}

const List<PixelSkin> kPixelSkins = [
  PixelSkin(10, 'Fezot', 'fezot', Color(0xFFF3F4F6), Color(0xFF1F2937), Color(0xFFEF4444), isHuman: true, bellyScale: 1.25),
  PixelSkin(11, 'Teacher Azam', 'teacher_azam', Color(0xFF2563EB), Color(0xFF1E293B), Color(0xFF38BDF8), isHuman: true),
  PixelSkin(12, 'Ilxom (IXA)', 'ilxom', Color(0xFF27272A), Color(0xFF18181B), Color(0xFFF472B6), isHuman: true),
  PixelSkin(13, 'Sherzot (UPG)', 'sherzod', Color(0xFF18181B), Color(0xFF09090B), Color(0xFFF8FAFC), isHuman: true, bellyScale: 1.45),
  PixelSkin(14, 'Aslamboy', 'aslamboy', Color(0xFFF8FAFC), Color(0xFF64748B), Color(0xFF94A3B8), isHuman: true),
  PixelSkin(15, 'Donald Trump', 'trump', Color(0xFF1E3A8A), Color(0xFF172554), Color(0xFFDC2626), isHuman: true),
  PixelSkin(16, 'Elon Musk', 'musk', Color(0xFF18181B), Color(0xFF09090B), Color(0xFF38BDF8), isHuman: true),
  PixelSkin(17, 'Tony Stark', 'stark', Color(0xFF18181B), Color(0xFF09090B), Color(0xFF38BDF8), isHuman: true),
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
  int gameSessionId = 0;
  String? banner;
  bool showWinOverlay = false;
  late DevilPixelGame game;

  int unlockedZones = 1;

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
          setState(() {
            if (zone < 5) {
              unlockedZones = max(unlockedZones, zone + 1);
            }
            showWinOverlay = true;
          });
        },
      );

  void startZone(int z) {
    if (z > unlockedZones) {
      setState(() => banner = 'Bu zona hali qulflangan! Avval oldingi zonani tugating.');
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && banner == 'Bu zona hali qulflangan! Avval oldingi zonani tugating.') {
          setState(() => banner = null);
        }
      });
      return;
    }
    setState(() {
      zone = z;
      gameSessionId++;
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
        backgroundColor: const Color(0xFF0E1428),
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
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF2A2F4A), Color(0xFF1A1F35)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFACC15), width: 2.5),
                        boxShadow: const [
                          BoxShadow(color: Color(0xFFFFD54F), offset: Offset(0, 0), blurRadius: 14, spreadRadius: 1),
                          BoxShadow(color: Color(0xFF000000), offset: Offset(5, 5), blurRadius: 0),
                        ],
                      ),
                      child: Text(
                        banner!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFFACC15),
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                          fontSize: 14,
                          letterSpacing: 0.5,
                          shadows: [Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0)],
                        ),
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

  Widget _entryScreen() => EntryScreen(
        subtitle: '8 pixel odam, nayzalar va kutilmagan sovg\'alar!',
        onOnline: () => setState(() => banner = 'ONLINE rejim tez orada! Hozir SOLO ni bosing.'),
        onSolo: () => setState(() => screen = ScreenType.hub),
      );

  // ===== PIXEL KNOPKA =====
  Widget _pixelButton({
    required String label,
    required Color color,
    required VoidCallback onTap,
    IconData? icon,
    bool compact = false,
  }) {
    final darker = Color.lerp(color, Colors.black, 0.35)!;
    final brighter = Color.lerp(color, Colors.white, 0.18)!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          boxShadow: const [
            BoxShadow(color: Color(0xFF000000), offset: Offset(5, 5), blurRadius: 0),
          ],
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 22,
            vertical: compact ? 10 : 14,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [brighter, color, darker],
            ),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white, size: compact ? 16 : 18),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: compact ? 13 : 16,
                  letterSpacing: compact ? 1.0 : 1.5,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hubScreen() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A2342), Color(0xFF0E1428), Color(0xFF1F2A4A)],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _HubBgPainter())),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _pixelButton(
                        label: 'KIRISH',
                        icon: Icons.arrow_back,
                        color: const Color(0xFF475569),
                        onTap: () => setState(() => screen = ScreenType.entry),
                      ),
                      const Text(
                        'PERSONAJ LOBI',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: Color(0xFFFACC15),
                          fontFamily: 'monospace',
                          shadows: [Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0)],
                        ),
                      ),
                      const SizedBox(width: 110),
                    ],
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: Container(
                                    margin: const EdgeInsets.all(12),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [Color(0xFFFCE7A6), Color(0xFFF5D76E)],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: Colors.black, width: 3),
                                      boxShadow: const [
                                        BoxShadow(color: Color(0xFF000000), offset: Offset(8, 8), blurRadius: 0),
                                      ],
                                    ),
                                    child: SkinPreview(skin: skin),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1A1F35),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFFACC15), width: 2),
                                ),
                                child: Text(
                                  skin.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                    color: Color(0xFFFACC15),
                                    fontFamily: 'monospace',
                                    letterSpacing: 1.2,
                                    shadows: [Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0)],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _pixelButton(
                                label: 'SKINS (${kPixelSkins.length})',
                                icon: Icons.palette,
                                color: const Color(0xFF7C3AED),
                                onTap: () => setState(() => screen = ScreenType.skins),
                              ),
                              const SizedBox(height: 18),
                              _pixelButton(
                                label: 'IGRA',
                                icon: Icons.play_arrow,
                                color: const Color(0xFFDC2626),
                                onTap: () => setState(() => screen = ScreenType.zones),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _skinsScreen() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A2342), Color(0xFF0E1428), Color(0xFF1F2A4A)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _pixelButton(
                    label: 'HOME',
                    icon: Icons.home,
                    color: const Color(0xFF475569),
                    onTap: () => setState(() => screen = ScreenType.hub),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1F35),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFACC15), width: 2),
                    ),
                    child: Text(
                      'Tanlangan: ${skin.name}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFACC15),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  itemCount: kPixelSkins.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemBuilder: (_, i) {
                    final s = kPixelSkins[i];
                    final active = s.id == skin.id;
                    return GestureDetector(
                      onTap: () {
                        if (active) {
                          setState(() => screen = ScreenType.hub);
                        } else {
                          setState(() {
                            skin = s;
                            game.setSkin(s);
                          });
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: active
                                ? [const Color(0xFFFEF08A), const Color(0xFFFACC15)]
                                : [Colors.white, const Color(0xFFE2E8F0)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active ? const Color(0xFFDC2626) : Colors.black,
                            width: active ? 3 : 2,
                          ),
                          boxShadow: const [
                            BoxShadow(color: Color(0xFF000000), offset: Offset(4, 4), blurRadius: 0),
                          ],
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                                child: SkinPreview(skin: s, animate: active),
                              ),
                            ),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                              decoration: BoxDecoration(
                                color: active ? const Color(0xFFDC2626) : const Color(0xFF1A1F35),
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(10),
                                  bottomRight: Radius.circular(10),
                                ),
                              ),
                              child: Text(
                                s.name,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );

  Widget _zonesScreen() {
    const desc = [
      'Masofaga kelganda 1.5s ochilib, keyin yana yo\'lakka qaytuvchi tuzoq',
      'Eshik chapda chiqadi, katta chuqur sinadi, zabor ketgach yer qaytadi, eshik o\'ngga qochadi',
      'Asabbuzar zona: soxta zamin, tosh yomg\'iri, qochuvchi yer, troll qutilar va qochuvchi eshik',
      'Bosganda tushib ketadigan pol + nayzalar',
      'Barcha tuzoqlar va sovg\'alar birga',
    ];

    const baseColor = Color(0xFF1E293B);
    const accentColor = Color(0xFF38BDF8);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A2342), Color(0xFF0E1428), Color(0xFF1F2A4A)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _pixelButton(
                  label: 'HOME',
                  icon: Icons.home,
                  color: const Color(0xFF475569),
                  onTap: () => setState(() => screen = ScreenType.hub),
                ),
                const Text(
                  '5 ZONA',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: Color(0xFFFACC15),
                    fontFamily: 'monospace',
                    shadows: [Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0)],
                  ),
                ),
                const SizedBox(width: 100),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                itemCount: 5,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final z = i + 1;
                  final unlocked = z <= unlockedZones;
                  final completed = z < unlockedZones;

                  return GestureDetector(
                    onTap: unlocked ? () => startZone(z) : null,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: unlocked
                              ? [
                                  Color.lerp(baseColor, accentColor, 0.12)!,
                                  Color.lerp(baseColor, Colors.black, 0.15)!,
                                ]
                              : [
                                  const Color(0xFF141A2E),
                                  const Color(0xFF0E1428),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: unlocked ? accentColor.withAlpha(120) : Colors.black,
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(color: Color(0xFF000000), offset: Offset(5, 5), blurRadius: 0),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: unlocked ? accentColor.withAlpha(35) : Colors.black.withAlpha(70),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: unlocked ? accentColor.withAlpha(150) : Colors.white.withAlpha(40),
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                unlocked
                                    ? (completed ? Icons.check_circle : Icons.lock_open)
                                    : Icons.lock,
                                color: unlocked
                                    ? (completed ? const Color(0xFF22C55E) : accentColor)
                                    : Colors.white.withAlpha(90),
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'ZONA $z',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontFamily: 'monospace',
                                          fontSize: 18,
                                          color: unlocked ? Colors.white : Colors.white.withAlpha(100),
                                          letterSpacing: 1.2,
                                          shadows: unlocked
                                              ? const [Shadow(color: Color(0x88000000), offset: Offset(2, 2), blurRadius: 0)]
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: unlocked ? accentColor.withAlpha(60) : Colors.black.withAlpha(90),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          completed ? 'TUGATILGAN' : '${i + 1}/5',
                                          style: TextStyle(
                                            color: unlocked
                                                ? (completed ? const Color(0xFF22C55E) : const Color(0xFFFACC15))
                                                : Colors.white.withAlpha(90),
                                            fontWeight: FontWeight.w900,
                                            fontFamily: 'monospace',
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    unlocked ? desc[i] : 'Bu zona qulflangan. Avval oldingi zonani tugating.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: unlocked ? const Color(0xFFE2E8F0) : Colors.white.withAlpha(80),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (unlocked)
                              _pixelButton(
                                label: completed ? 'QAYTA' : 'BOSHLASH',
                                color: completed ? const Color(0xFF2563EB) : const Color(0xFF16A34A),
                                compact: true,
                                onTap: () => startZone(z),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(70),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.white.withAlpha(40), width: 2),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.lock, color: Colors.white54, size: 16),
                                    SizedBox(width: 6),
                                    Text(
                                      'QULF',
                                      style: TextStyle(
                                        color: Colors.white54,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playScreen() => Stack(
        children: [
          GameWidget(key: ValueKey('zone_${zone}_$gameSessionId'), game: game),
          Positioned(
            top: 10,
            left: 12,
            child: Row(
              children: [
                _pixelButton(
                  label: 'ZONALAR',
                  icon: Icons.list,
                  color: const Color(0xFF475569),
                  onTap: () {
                    game.left = false;
                    game.right = false;
                    setState(() {
                      showWinOverlay = false;
                      screen = ScreenType.zones;
                    });
                  },
                ),
                const SizedBox(width: 8),
                _pixelButton(
                  label: 'HOME',
                  icon: Icons.home,
                  color: const Color(0xFF475569),
                  onTap: () {
                    game.left = false;
                    game.right = false;
                    setState(() {
                      showWinOverlay = false;
                      screen = ScreenType.hub;
                    });
                  },
                ),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 12,
            child: Row(
              children: [
                _pixelButton(
                  label: 'QOTIRISH',
                  color: const Color(0xFF3B82F6),
                  onTap: () => game.freeze2s(),
                ),
                const SizedBox(width: 8),
                _pixelButton(
                  label: 'TESKARI',
                  color: const Color(0xFF7C3AED),
                  onTap: () => game.reverse4s(),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 18,
            left: 18,
            child: Row(
              children: [
                _moveBtn(Icons.arrow_left, (v) => game.left = v, isLeft: true),
                const SizedBox(width: 14),
                _moveBtn(Icons.arrow_right, (v) => game.right = v, isLeft: false),
              ],
            ),
          ),
          Positioned(bottom: 18, right: 18, child: _jumpButton()),
          if (showWinOverlay)
            Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1A1F35), Color(0xFF0E1428)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFACC15), width: 3),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFF000000), offset: Offset(8, 8), blurRadius: 0),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'ZONA $zone TUGADI!',
                      style: const TextStyle(
                        color: Color(0xFFFACC15),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _pixelButton(
                          label: 'QAYTA',
                          color: const Color(0xFF475569),
                          onTap: () => startZone(zone),
                        ),
                        const SizedBox(width: 12),
                        if (zone < 5)
                          _pixelButton(
                            label: 'KEYINGI ->',
                            color: const Color(0xFF16A34A),
                            onTap: () => startZone(zone + 1),
                          )
                        else
                          _pixelButton(
                            label: 'MENYU',
                            color: const Color(0xFFFACC15),
                            onTap: () => setState(() {
                              showWinOverlay = false;
                              screen = ScreenType.zones;
                            }),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      );

  // ===== CHIROYLI HARAKAT TUGMASI =====
  Widget _moveBtn(IconData icon, void Function(bool) onState, {bool isLeft = true}) {
    return Listener(
      onPointerDown: (_) => onState(true),
      onPointerUp: (_) => onState(false),
      onPointerCancel: (_) => onState(false),
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isLeft
                ? [const Color(0xFF64748B), const Color(0xFF334155), const Color(0xFF1E293B)]
                : [const Color(0xFF64748B), const Color(0xFF334155), const Color(0xFF1E293B)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black, width: 3.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF000000), offset: Offset(0, 6), blurRadius: 0),
            BoxShadow(color: Color(0xFF000000), offset: Offset(5, 5), blurRadius: 0),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 5,
              left: 8,
              right: 8,
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(75),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Positioned(
              bottom: 5,
              left: 8,
              right: 8,
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(110),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Center(
              child: Icon(
                icon,
                color: Colors.white,
                size: 42,
                shadows: const [Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== CHIROYLI JUMP TUGMASI =====
  Widget _jumpButton() {
    return Listener(
      onPointerDown: (_) => game.player.jump(),
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF87171), Color(0xFFEF4444), Color(0xFF991B1B)],
          ),
          border: Border.all(color: Colors.black, width: 4.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF000000), offset: Offset(0, 7), blurRadius: 0),
            BoxShadow(color: Color(0xFF000000), offset: Offset(6, 6), blurRadius: 0),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 9,
              left: 16,
              right: 16,
              child: Container(
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(65),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Positioned(
              bottom: 10,
              left: 20,
              right: 20,
              child: Container(
                height: 7,
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(90),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const Center(
              child: Text(
                'JUMP',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace',
                  fontSize: 17,
                  letterSpacing: 1.5,
                  shadows: [Shadow(color: Color(0xFF000000), offset: Offset(2, 2), blurRadius: 0)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFFFACC15).withAlpha(30);
    for (int i = 0; i < 40; i++) {
      final x = (i * 137.5) % size.width;
      final y = (i * 73.3) % size.height;
      canvas.drawRect(Rect.fromLTWH(x, y, 4, 4), p);
    }
    final p2 = Paint()..color = const Color(0xFF38BDF8).withAlpha(20);
    for (int i = 0; i < 20; i++) {
      final x = (i * 211.7) % size.width;
      final y = (i * 91.3) % size.height;
      canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), p2);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PixelCharacterPainter extends CustomPainter {
  final PixelSkin skin;
  final double walkPhase;
  final bool facingRight;
  final double scaleFactor;
  final double opacity;
  final double clock;
  final double phone;
  final bool airborne;

  PixelCharacterPainter({
    required this.skin,
    required this.walkPhase,
    required this.facingRight,
    this.scaleFactor = 1.0,
    this.opacity = 1.0,
    this.clock = 0,
    this.phone = 0,
    this.airborne = false,
  });

  void _px(Canvas canvas, double unit, double gx, double gy, double gw, double gh, Color color) {
    canvas.drawRect(
      Rect.fromLTWH(gx * unit, gy * unit, gw * unit, gh * unit),
      Paint()..color = color.withAlpha((color.alpha * opacity.clamp(0.0, 1.0)).round()),
    );
  }

  void _paintAnimal(Canvas canvas, double unit, double bob, double legShift, Color outline) {
    final tailSwing = cos(walkPhase * pi * 2) * 1.0;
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
  }

  void _paintFezotDetailed(Canvas canvas, double unit, double bob, double legShift, double armSwing, Color outline) {
    const hair = Color(0xFF121214);
    const skinBase = Color(0xFFE2AE81);
    const skinLight = Color(0xFFEFC499);
    const skinShade = Color(0xFFB97F58);
    const white = Color(0xFFF8FAFC);
    const whiteShade = Color(0xFFCBD5E1);
    const grey = Color(0xFF94A3B8);
    const red = Color(0xFFDC2626);
    const pants = Color(0xFF1B1C20);
    const pantsLight = Color(0xFF2B2D33);
    const letterCol = Color(0xFF1F2937);

    void r(double x, double y, double w, double h, Color c) => _px(canvas, unit, x, y, w, h, c);

    void glyph(List<String> rows, double gx, double gy) {
      const c = 0.55;
      for (int y = 0; y < rows.length; y++) {
        for (int x = 0; x < rows[y].length; x++) {
          if (rows[y][x] == '1') r(gx + x * c, gy + y * c, c, c, letterCol);
        }
      }
    }

    final liftL = max(0.0, legShift) * 0.45;
    final liftR = max(0.0, -legShift) * 0.45;
    final lx = 3.9 + legShift * 0.6;
    final rx = 8.1 - legShift * 0.6;

    r(lx, 11.8, 4.0, 2.6 - liftL, outline);
    r(lx + 0.4, 12.0, 3.2, 2.2 - liftL, pants);
    r(lx + 0.4, 12.0, 0.8, 2.2 - liftL, pantsLight);
    r(lx - 0.4, 14.0 - liftL, 4.8, 1.7, outline);
    r(lx, 14.3 - liftL, 4.0, 1.1, white);
    r(lx, 15.0 - liftL, 4.0, 0.4, whiteShade);

    r(rx, 11.8, 4.0, 2.6 - liftR, outline);
    r(rx + 0.4, 12.0, 3.2, 2.2 - liftR, pants);
    r(rx + 0.4, 12.0, 0.8, 2.2 - liftR, pantsLight);
    r(rx - 0.4, 14.0 - liftR, 4.8, 1.7, outline);
    r(rx, 14.3 - liftR, 4.0, 1.1, white);
    r(rx, 15.0 - liftR, 4.0, 0.4, whiteShade);

    r(3.1, 7.4 + bob, 9.8, 4.6, outline);
    r(3.5, 7.7 + bob, 9.0, 3.9, white);
    r(3.5, 11.0 + bob, 9.0, 0.6, whiteShade);
    r(4.2, 7.4 + bob, 7.6, 1.0, whiteShade);

    r(6.9, 8.0 + bob, 0.4, 1.0, grey);
    r(8.7, 8.0 + bob, 0.4, 1.0, grey);

    if (facingRight) {
      glyph(['101', '101', '101', '111'], 3.8, 8.9 + bob);
      glyph(['111', '101', '111', '100'], 5.5, 8.9 + bob);
      glyph(['111', '100', '101', '111'], 7.2, 8.9 + bob);
    } else {
      r(4.2, 9.3 + bob, 3.6, 0.6, grey);
    }

    r(10.0, 8.0 + bob, 1.0, 0.5, grey);
    r(9.5, 8.5 + bob, 1.0, 0.5, grey);
    r(9.1, 9.0 + bob, 1.0, 0.5, grey);
    r(11.2, 8.0 + bob, 1.2, 0.5, red);
    r(10.7, 8.5 + bob, 1.2, 0.5, red);
    r(10.2, 9.0 + bob, 1.2, 0.5, red);

    final lay = -armSwing * 0.4;
    final ray = armSwing * 0.4;

    r(1.7, 7.9 + bob + lay, 1.8, 3.8, outline);
    r(2.0, 8.2 + bob + lay, 1.2, 2.4, white);
    r(2.0, 10.3 + bob + lay, 1.2, 0.4, whiteShade);
    r(2.0, 10.7 + bob + lay, 1.2, 0.9, skinBase);

    r(12.5, 7.9 + bob + ray, 1.8, 3.8, outline);
    r(12.8, 8.2 + bob + ray, 1.2, 2.4, white);
    r(12.8, 10.3 + bob + ray, 1.2, 0.4, whiteShade);
    r(12.8, 10.7 + bob + ray, 1.2, 0.9, skinBase);

    r(3.1, 4.0 + bob, 1.3, 2.2, outline);
    r(3.4, 4.3 + bob, 0.9, 1.6, skinBase);
    r(11.6, 4.0 + bob, 1.3, 2.2, outline);
    r(11.7, 4.3 + bob, 0.9, 1.6, skinBase);

    r(3.8, 0.4 + bob, 8.4, 7.0, outline);
    r(4.2, 2.6 + bob, 7.6, 4.4, skinBase);
    r(4.6, 3.0 + bob, 5.6, 2.0, skinLight);
    r(10.0, 3.6 + bob, 1.6, 3.2, skinShade);

    r(4.2, 0.8 + bob, 7.6, 2.2, hair);
    r(5.0, 0.4 + bob, 1.4, 0.6, hair);
    r(7.2, 0.2 + bob, 1.6, 0.8, hair);
    r(9.6, 0.4 + bob, 1.4, 0.6, hair);
    r(4.2, 2.8 + bob, 0.9, 1.9, hair);
    r(10.9, 2.8 + bob, 0.9, 1.9, hair);
    r(5.1, 2.8 + bob, 0.8, 0.5, hair);
    r(6.7, 2.8 + bob, 0.8, 0.5, hair);
    r(8.4, 2.8 + bob, 0.8, 0.5, hair);
    r(10.0, 2.8 + bob, 0.8, 0.5, hair);

    r(5.0, 3.6 + bob, 2.4, 0.6, hair);
    r(8.6, 3.6 + bob, 2.4, 0.6, hair);

    r(5.4, 4.4 + bob, 1.8, 1.2, white);
    r(8.8, 4.4 + bob, 1.8, 1.2, white);
    r(6.2, 4.5 + bob, 0.9, 1.0, hair);
    r(9.6, 4.5 + bob, 0.9, 1.0, hair);
    r(5.4, 5.6 + bob, 1.8, 0.3, skinShade);
    r(8.8, 5.6 + bob, 1.8, 0.3, skinShade);

    r(7.6, 5.3 + bob, 0.9, 1.0, skinShade);
    r(7.0, 6.4 + bob, 2.0, 0.4, const Color(0xFF7A3E3E));
    r(4.8, 6.6 + bob, 6.4, 0.4, skinShade);
  }

  void _paintHuman(Canvas canvas, double unit, double bob, double legShift, double armSwing, Color outline) {
    if (skin.kind == 'fezot') {
      _paintFezotDetailed(canvas, unit, bob, legShift, armSwing, outline);
      return;
    }

    const skinTone = Color(0xFFF3C69F);
    const blackHair = Color(0xFF18181B);
    const darkHair = Color(0xFF27272A);

    final extraW = (skin.bellyScale - 1.0) * 3.8;
    final torsoW = 6.4 + extraW;
    final torsoX = 8.0 - torsoW * 0.5;

    switch (skin.kind) {
      case 'teacher_azam':
        _px(canvas, unit, 4.2, 0.7 + bob, 7.6, 2.8, darkHair);
        _px(canvas, unit, 3.8, 1.5 + bob, 1.4, 3.2, darkHair);
        _px(canvas, unit, 10.8, 1.5 + bob, 1.4, 3.0, darkHair);
        break;
      case 'aslamboy':
        _px(canvas, unit, 4.6, 0.9 + bob, 6.8, 2.4, blackHair);
        _px(canvas, unit, 10.2, 1.4 + bob, 1.5, 2.2, blackHair);
        break;
      case 'sherzod':
        _px(canvas, unit, 5.0, 1.1 + bob, 6.0, 2.0, blackHair);
        _px(canvas, unit, 4.5, 2.2 + bob, 1.0, 2.0, const Color(0xFF52525B));
        break;
      case 'ilxom':
        _px(canvas, unit, 4.4, 2.4 + bob, 7.2, 1.6, blackHair);
        _px(canvas, unit, 4.6, 0.8 + bob, 6.8, 1.8, const Color(0xFFF472B6));
        _px(canvas, unit, 2.8, 2.2 + bob, 10.4, 1.0, const Color(0xFFEC4899));
        _px(canvas, unit, 10.6, 3.2 + bob, 0.8, 2.2, const Color(0xFFF472B6));
        break;
      case 'trump':
        _px(canvas, unit, 4.4, 0.6 + bob, 7.4, 2.4, const Color(0xFFFACC15));
        _px(canvas, unit, 4.2, 1.4 + bob, 1.2, 1.8, const Color(0xFFEAB308));
        _px(canvas, unit, 10.4, 1.2 + bob, 1.6, 1.6, const Color(0xFFFDE047));
        break;
      case 'musk':
        _px(canvas, unit, 4.6, 0.9 + bob, 6.8, 2.3, const Color(0xFF1E293B));
        _px(canvas, unit, 4.5, 1.8 + bob, 1.0, 2.0, const Color(0xFF1E293B));
        break;
      case 'stark':
        _px(canvas, unit, 4.2, 0.8 + bob, 7.6, 2.6, darkHair);
        _px(canvas, unit, 3.8, 1.6 + bob, 1.3, 2.8, darkHair);
        _px(canvas, unit, 10.9, 1.6 + bob, 1.3, 2.6, darkHair);
        break;
      case 'rick':
        _px(canvas, unit, 3.0, 0.5 + bob, 10.0, 2.8, const Color(0xFF38BDF8));
        _px(canvas, unit, 2.2, 1.5 + bob, 2.0, 2.0, const Color(0xFF7DD3FC));
        _px(canvas, unit, 11.8, 1.5 + bob, 2.0, 2.0, const Color(0xFF7DD3FC));
        break;
      case 'spiderman':
        _px(canvas, unit, 4.8, 1.4 + bob, 6.4, 5.2, const Color(0xFFDC2626));
        break;
    }

    if (skin.kind != 'spiderman') {
      _px(canvas, unit, 4.6, 2.2 + bob, 6.8, 4.6, outline);
      _px(canvas, unit, 5.0, 2.6 + bob, 6.0, 3.8, skin.kind == 'trump' ? const Color(0xFFFDBA74) : skinTone);

      if (skin.kind == 'stark') {
        _px(canvas, unit, 5.4, 3.6 + bob, 2.4, 1.8, outline);
        _px(canvas, unit, 8.2, 3.6 + bob, 2.4, 1.8, outline);
        _px(canvas, unit, 5.8, 4.0 + bob, 1.5, 0.9, const Color(0xFF334155));
        _px(canvas, unit, 8.6, 4.0 + bob, 1.5, 0.9, const Color(0xFF334155));
      } else if (skin.kind == 'teacher_azam') {
        _px(canvas, unit, 5.5, 3.6 + bob, 2.2, 1.8, outline);
        _px(canvas, unit, 8.3, 3.6 + bob, 2.2, 1.8, outline);
        _px(canvas, unit, 5.9, 4.0 + bob, 1.4, 1.0, Colors.white);
        _px(canvas, unit, 8.7, 4.0 + bob, 1.4, 1.0, Colors.white);
        _px(canvas, unit, 6.5, 4.2 + bob, 0.8, 0.8, outline);
        _px(canvas, unit, 9.3, 4.2 + bob, 0.8, 0.8, outline);
      } else {
        _px(canvas, unit, 6.2, 4.0 + bob, 1.1, 1.2, outline);
        _px(canvas, unit, 9.1, 4.0 + bob, 1.1, 1.2, outline);
      }

      if (skin.kind == 'sherzod' || skin.kind == 'teacher_azam' || skin.kind == 'stark') {
        _px(canvas, unit, 5.4, 5.4 + bob, 5.6, 1.4, const Color(0xFF18181B));
        if (skin.kind == 'sherzod') {
          _px(canvas, unit, 6.6, 5.5 + bob, 1.8, 0.9, const Color(0xFFF87171));
        }
      } else if (skin.kind == 'aslamboy') {
        _px(canvas, unit, 7.0, 5.5 + bob, 2.0, 0.8, const Color(0xFFBE123C));
      } else {
        _px(canvas, unit, 7.3, 5.6 + bob, 1.5, 0.7, outline);
      }
    } else {
      _px(canvas, unit, 6.0, 3.8 + bob, 1.5, 1.4, Colors.white);
      _px(canvas, unit, 9.0, 3.8 + bob, 1.5, 1.4, Colors.white);
    }

    _px(canvas, unit, torsoX - 0.3, 7.0 + bob, torsoW + 0.6, 4.6, outline);
    _px(canvas, unit, torsoX, 7.3 + bob, torsoW, 4.0, skin.body);

    if (skin.kind == 'teacher_azam') {
      _px(canvas, unit, torsoX + 1.8, 7.3 + bob, torsoW - 3.6, 4.0, const Color(0xFF93C5FD));
    } else if (skin.kind == 'aslamboy') {
      _px(canvas, unit, torsoX + torsoW - 2.4, 8.2 + bob, 1.4, 1.4, const Color(0xFFCBD5E1));
    } else if (skin.kind == 'trump') {
      _px(canvas, unit, torsoX + 2.0, 7.3 + bob, torsoW - 4.0, 4.0, Colors.white);
      _px(canvas, unit, torsoX + torsoW * 0.42, 7.4 + bob, 1.2, 3.4, const Color(0xFFDC2626));
    } else if (skin.kind == 'stark') {
      _px(canvas, unit, torsoX + torsoW * 0.44, 8.4 + bob, 1.4, 1.4, const Color(0xFF38BDF8));
    } else if (skin.kind == 'ilxom') {
      _px(canvas, unit, torsoX + 1.2, 10.4 + bob, torsoW - 2.4, 0.9, const Color(0xFFF472B6));
    }

    final leftArmY = 7.4 + bob - armSwing * 0.75;
    final rightArmY = 7.4 + bob + armSwing * 0.75;
    final armCol = (skin.kind == 'trump' || skin.kind == 'musk' || skin.kind == 'stark')
        ? skin.body
        : (skin.kind == 'teacher_azam' ? const Color(0xFF2563EB) : skinTone);

    _px(canvas, unit, torsoX - 1.6, leftArmY, 1.5, 3.4, armCol);
    _px(canvas, unit, torsoX - 1.6, leftArmY + 3.0, 1.5, 1.0, skinTone);
    _px(canvas, unit, torsoX + torsoW + 0.1, rightArmY, 1.5, 3.4, armCol);
    _px(canvas, unit, torsoX + torsoW + 0.1, rightArmY + 3.0, 1.5, 1.0, skinTone);

    final shoeColor = skin.kind == 'ilxom' ? const Color(0xFFF472B6) : const Color(0xFF18181B);
    final pantsColor = skin.kind == 'aslamboy'
        ? const Color(0xFF64748B)
        : (skin.kind == 'trump' ? const Color(0xFF1E3A8A) : const Color(0xFF18181B));

    _px(canvas, unit, 5.3 + legShift, 11.4, 2.0, 2.6, outline);
    _px(canvas, unit, 5.5 + legShift, 11.5, 1.6, 2.3, pantsColor);
    _px(canvas, unit, 5.3 + legShift, 13.7, 2.3, 1.3, shoeColor);

    _px(canvas, unit, 8.7 - legShift, 11.4, 2.0, 2.6, outline);
    _px(canvas, unit, 8.9 - legShift, 11.5, 1.6, 2.3, pantsColor);
    _px(canvas, unit, 8.7 - legShift, 13.7, 2.3, 1.3, shoeColor);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 16.0;
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.scale(scaleFactor, scaleFactor);
    canvas.translate(-size.width * 0.5, -size.height * 0.5);

    if (!facingRight) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    final isWalking = walkPhase > 0.01;
    final bob = isWalking ? sin(walkPhase * pi * 2) * 0.65 : 0.0;
    final legShift = isWalking ? sin(walkPhase * pi * 2) * 1.7 : 0.0;
    final armSwing = isWalking ? sin(walkPhase * pi * 2) * 1.5 : 0.0;
    const outline = Color(0xFF18181B);

    if (skin.kind == 'fezot' && FezotSprite.image != null) {
      FezotSprite.paint(
        canvas,
        size,
        walkPhase: walkPhase,
        facingRight: facingRight,
        opacity: opacity,
        clock: clock,
        phone: phone,
        airborne: airborne,
      );
    } else if (kSprites.containsKey(skin.kind) && kSprites[skin.kind]!.image != null) {
      kSprites[skin.kind]!.paint(
        canvas,
        size,
        walkPhase: walkPhase,
        facingRight: facingRight,
        opacity: opacity,
        clock: clock,
        phone: phone,
        airborne: airborne,
      );
    } else if (skin.isHuman) {
      _paintHuman(canvas, unit, bob, legShift, armSwing, outline);
    } else {
      _paintAnimal(canvas, unit, bob, legShift, outline);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PixelCharacterPainter old) =>
      old.skin.id != skin.id ||
      old.walkPhase != walkPhase ||
      old.facingRight != facingRight ||
      old.scaleFactor != scaleFactor ||
      old.opacity != opacity ||
      old.clock != clock ||
      old.phone != phone ||
      old.airborne != airborne;
}

class PixelDoorPainter extends CustomPainter {
  final double openProgress;

  PixelDoorPainter({this.openProgress = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final p = openProgress.clamp(0.0, 1.0);
    final u = size.width / 12.0;
    void px(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x * u, y * u, w * u, h * u), Paint()..color = c);

    px(1, 0, 10, 16, const Color(0xFF3E1C14));
    px(2, 1, 8, 15, const Color(0xFF78350F));
    px(3, 2, 6, 14, const Color(0xFF0F172A));
    if (p > 0.05) {
      px(3.5, 2.5, 5, 13, Color.lerp(const Color(0xFF1E293B), const Color(0xFFFEF08A), p * 0.45)!);
    }

    final leafWidth = (6.0 * (1.0 - p * 0.78)).clamp(1.2, 6.0);
    px(3, 2, leafWidth, 14, const Color(0xFF16A34A));
    if (leafWidth > 2.2) {
      px(3.6, 3.2, leafWidth - 1.2, 4.2, const Color(0xFF22C55E));
      px(3.6, 8.8, leafWidth - 1.2, 5.2, const Color(0xFF15803D));
    }
    final knobX = (3.0 + leafWidth - 1.1).clamp(3.2, 8.2);
    px(knobX, 8, 0.9, 1.8, const Color(0xFFFACC15));
  }

  @override
  bool shouldRepaint(covariant PixelDoorPainter oldDelegate) => oldDelegate.openProgress != openProgress;
}

class _TreeParticle {
  double x, y, vx, vy, size, life;
  Color color;
  _TreeParticle({required this.x, required this.y, required this.vx, required this.vy, required this.size, required this.color, required this.life});
}

class InteractiveMinecraftTree extends PositionComponent with TapCallbacks, HasGameReference<DevilPixelGame> {
  final bool isBirch;
  final double groundY;
  bool broken = false;
  final List<_TreeParticle> _particles = [];
  final Random _rng = Random();

  static const double _u = 16.0;

  InteractiveMinecraftTree({required this.isBirch, required double trunkX, required this.groundY})
      : super(position: Vector2(trunkX - 3 * _u, groundY - 10 * _u), size: Vector2(7 * _u, 10 * _u));

  Rect get canopyWalkRect {
    final topY = position.y + 1.2 * _u;
    return Rect.fromLTWH(position.x + 0.6 * _u, topY, 5.8 * _u, 14);
  }

  void restoreTree() {
    broken = false;
    _particles.clear();
  }

  void breakTree() {
    if (broken) return;
    broken = true;
    for (int i = 0; i < 28; i++) {
      final isLeaf = i < 18;
      final col = isLeaf
          ? (i % 3 == 0 ? const Color(0xFF5D993A) : const Color(0xFF3E6B29))
          : (isBirch ? const Color(0xFFE5E7EB) : const Color(0xFF6D4C2F));
      _particles.add(_TreeParticle(
        x: size.x * 0.5 + (_rng.nextDouble() - 0.5) * 44,
        y: size.y * 0.45 + (_rng.nextDouble() - 0.5) * 48,
        vx: (_rng.nextDouble() - 0.5) * 190,
        vy: -60 - _rng.nextDouble() * 140,
        size: 6 + _rng.nextDouble() * 6,
        color: col,
        life: 0.75 + _rng.nextDouble() * 0.35,
      ));
    }
    game.onBanner?.call(isBirch ? 'Qayin daraxti buzildi!' : 'Eman daraxti buzildi!');
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!broken) breakTree();
  }

  void _px(Canvas canvas, double x, double y, double w, double h, Color color) {
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
  }

  @override
  void update(double dt) {
    super.update(dt);
    for (final p in List<_TreeParticle>.from(_particles)) {
      p.vy += 460 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      if (p.life <= 0) _particles.remove(p);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    for (final p in _particles) {
      final a = p.life.clamp(0.0, 1.0);
      _px(canvas, p.x, p.y, p.size, p.size, p.color.withAlpha((a * 255).round()));
    }

    if (broken) return;

    final trunkX = 3.0 * _u;
    final baseY = size.y;

    for (int i = 1; i <= 6; i++) {
      final y = baseY - i * _u;
      if (isBirch) {
        _px(canvas, trunkX, y, _u, _u, const Color(0xFFF1F5F9));
        _px(canvas, trunkX + _u * 0.72, y, _u * 0.28, _u, const Color(0xFFCBD5E1));
        _px(canvas, trunkX + _u * 0.18, y + _u * 0.3, _u * 0.4, _u * 0.16, const Color(0xFF27272A));
        if (i % 2 == 0) {
          _px(canvas, trunkX + _u * 0.42, y + _u * 0.65, _u * 0.32, _u * 0.16, const Color(0xFF27272A));
        }
      } else {
        _px(canvas, trunkX, y, _u, _u, const Color(0xFF744F2E));
        _px(canvas, trunkX + _u * 0.7, y, _u * 0.3, _u, const Color(0xFF52351C));
        _px(canvas, trunkX + _u * 0.22, y + _u * 0.15, _u * 0.18, _u * 0.7, const Color(0xFF5A3B20));
      }
    }

    final topY = 1.2 * _u;
    final leafDark = isBirch ? const Color(0xFF2E5222) : const Color(0xFF274A1C);
    final leafMid = isBirch ? const Color(0xFF41702D) : const Color(0xFF3A6627);
    final leafLight = isBirch ? const Color(0xFF5A943B) : const Color(0xFF518734);

    final rows = [
      (2, 0, 3, leafLight),
      (1, 1, 5, leafMid),
      (0, 2, 7, leafMid),
      (1, 3, 5, leafDark),
      (2, 4, 3, leafDark),
    ];
    for (final (dx, dy, wBlocks, col) in rows) {
      for (int b = 0; b < wBlocks; b++) {
        final bx = (dx + b) * _u;
        final by = topY + dy * _u;
        _px(canvas, bx, by, _u, _u, col);
        if ((b + dy) % 2 == 0) {
          _px(canvas, bx + 2, by + 2, _u * 0.42, _u * 0.42, leafLight);
        }
      }
    }
  }
}

class MinecraftSceneryComponent extends PositionComponent {
  final double groundY;
  MinecraftSceneryComponent({required this.groundY}) : super() {
    position = Vector2.zero();
  }

  void _px(Canvas canvas, double x, double y, double w, double h, Color color) {
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
  }

  void _drawGrassTuft(Canvas canvas, double x, double baseY, {bool withFlower = false}) {
    const g1 = Color(0xFF4B7C2A);
    const g2 = Color(0xFF689F38);
    _px(canvas, x, baseY - 8, 3, 8, g1);
    _px(canvas, x + 4, baseY - 11, 3, 11, g2);
    _px(canvas, x + 8, baseY - 7, 3, 7, g1);
    if (withFlower) {
      _px(canvas, x + 3, baseY - 14, 5, 4, const Color(0xFFFACC15));
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    for (final gx in [120.0, 290.0, 410.0, 520.0, 650.0, 790.0, 950.0, 1120.0]) {
      _drawGrassTuft(canvas, gx, groundY, withFlower: gx == 410.0 || gx == 790.0);
    }
  }
}

class FloorTheme {
  final Color dirtMain, dirtDark, dirtLight, grassTop, grassHighlight, grassEdge;
  const FloorTheme({
    required this.dirtMain,
    required this.dirtDark,
    required this.dirtLight,
    required this.grassTop,
    required this.grassHighlight,
    required this.grassEdge,
  });

  static const classic = FloorTheme(
    dirtMain: Color(0xFF6B4423),
    dirtDark: Color(0xFF4E3018),
    dirtLight: Color(0xFF82552E),
    grassTop: Color(0xFF5B8C32),
    grassHighlight: Color(0xFF74A843),
    grassEdge: Color(0xFF446B23),
  );

  static const darkBrown = FloorTheme(
    dirtMain: Color(0xFF3B2412),
    dirtDark: Color(0xFF28170A),
    dirtLight: Color(0xFF4D3019),
    grassTop: Color(0xFF5A3A1E),
    grassHighlight: Color(0xFF6F4A28),
    grassEdge: Color(0xFF422913),
  );
}

class FloorBlock extends PositionComponent {
  bool visible = true;
  bool falling = false;
  double fallVy = 0;
  double alpha = 1.0;

  final double baseX, baseY, baseWidth;
  final bool showSteps;
  final FloorTheme theme;

  FloorBlock({
    required this.baseX,
    required this.baseY,
    required this.baseWidth,
    required double height,
    this.showSteps = true,
    this.theme = FloorTheme.classic,
  }) : super(position: Vector2(baseX, baseY), size: Vector2(baseWidth, height));

  void triggerFallAnim() {
    if (falling || !visible) return;
    falling = true;
    fallVy = 45;
  }

  void restoreGeometry() {
    position.setValues(baseX, baseY);
    size.x = baseWidth;
    visible = true;
    falling = false;
    fallVy = 0;
    alpha = 1.0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (falling && visible) {
      fallVy += 720 * dt;
      position.y += fallVy * dt;
      alpha = (alpha - dt * 1.5).clamp(0.0, 1.0);
      if (position.y > baseY + 320) {
        visible = false;
        falling = false;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!visible || size.x <= 0 || alpha <= 0) return;
    final a = alpha.clamp(0.0, 1.0);
    final w = size.x + 1.2;
    final h = size.y;

    const stepW = 14.0;
    const stepH = 22.0;
    const numSteps = 5;
    final double stepZoneW = showSteps ? numSteps * stepW : 0.0;

    final poly = Path()..moveTo(-0.6, 0);
    if (showSteps && w > stepZoneW + 20) {
      final flatEnd = w - stepZoneW;
      poly.lineTo(flatEnd, 0);
      double curX = flatEnd;
      double curY = 0;
      for (int i = 0; i < numSteps; i++) {
        curY += stepH;
        poly.lineTo(curX, curY);
        curX += stepW;
        poly.lineTo(curX, curY);
      }
      poly.lineTo(curX, h);
    } else {
      poly.lineTo(w, 0);
      poly.lineTo(w, h);
    }
    poly.lineTo(-0.6, h);
    poly.close();

    canvas.drawPath(poly, Paint()..color = const Color(0xFF050505).withAlpha((a * 255).round()));
  }
}

class TempWallComponent extends PositionComponent {
  bool active = false;
  double timer = 0;
  final VoidCallback? onExpired;

  TempWallComponent({required super.position, required super.size, this.onExpired});

  void spawnFor(double seconds) {
    active = true;
    timer = seconds;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (active) {
      timer -= dt;
      if (timer <= 0) {
        active = false;
        timer = 0;
        onExpired?.call();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!active) return;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), Paint()..color = const Color(0xFF050505));
  }
}

class DevilPixelGame extends FlameGame with KeyboardEvents {
  PixelSkin skin;
  final int zone;
  final void Function(String msg)? onBanner;
  final VoidCallback? onZoneFinished;

  DevilPixelGame({required this.skin, required this.zone, this.onBanner, this.onZoneFinished});

  late AnimatedHero player;
  late FinishDoorComponent finishDoor;
  TempWallComponent? z2Wall;
  FloorBlock? z3Wall;
  Zone1Controller? _zone1;
  Zone2Controller? _zone2;
  Zone3Controller? _zone3;
  Zone4Controller? _zone4;
  FloorTheme get floorTheme => zone == 3 ? FloorTheme.darkBrown : FloorTheme.classic;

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

  void setSkin(PixelSkin s) {
    skin = s;
    if (isMounted) player.applySkin(s);
  }

  @override
  Color backgroundColor() => zone == 4 ? const Color(0xFF3B2412) : const Color(0xFFE5A50A);

  @override
  Future<void> onLoad() async {
    if (zone == 1) {
      _zone1 = Zone1Controller(this)..load();
    } else if (zone == 2) {
      _zone2 = Zone2Controller(this)..load();
    } else if (zone == 3) {
      _zone3 = Zone3Controller(this)..load();
    } else if (zone == 4) {
      _zone4 = Zone4Controller(this)..load();
    } else {
      final blk = FloorBlock(baseX: 0, baseY: groundY, baseWidth: 2400, height: 700, showSteps: true);
      blocks.add(blk);
      add(blk);

      finishDoor = FinishDoorComponent(position: Vector2(820, groundY - 76), size: Vector2(56, 76));
      add(finishDoor);

      if (zone == 5) {
        final p1 = SpearPort(position: Vector2(250, groundY - 32), dirX: 1);
        final p2 = SpearPort(position: Vector2(560, groundY - 32), dirX: -1);
        _ports.addAll([p1, p2]);
        addAll([p1, p2]);
      }
      if (zone == 5) {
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
    if (footY < groundY - 6 || footY > groundY + 20) return false;
    for (final blk in blocks) {
      if (blk.visible && !blk.falling && blk.size.x > 0) {
        if (footX >= blk.position.x && footX <= blk.position.x + blk.size.x) return true;
      }
    }
    return false;
  }

  double? getTreeTopSurfaceUnder(double leftFoot, double rightFoot, double centerFoot, double prevBottom, double nextBottom) {
    for (final t in trees) {
      if (t.broken) continue;
      final r = t.canopyWalkRect;
      final overX = (centerFoot >= r.left && centerFoot <= r.right) ||
          (leftFoot >= r.left && leftFoot <= r.right) ||
          (rightFoot >= r.left && rightFoot <= r.right);
      if (overX && prevBottom <= r.top + 14 && nextBottom >= r.top) return r.top;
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

  void _startDoorEnterAnimation() {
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

    for (final t in trees) t.restoreTree();

    if (zone == 1) {
      _zone1?.reset();
    } else if (zone == 2) {
      _zone2?.reset();
    } else if (zone == 3) {
      _zone3?.reset();
    } else if (zone == 4) {
      _zone4?.reset();
    } else {
      finishDoor.isOpen = false;
      finishDoor.openProgress = 0;
      for (final s in _spears) s.removeFromParent();
      _spears.clear();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (zone == 1) {
      _zone1?.update(dt);
    } else if (zone == 2) {
      _zone2?.update(dt);
    } else if (zone == 3) {
      _zone3?.update(dt);
    } else if (zone == 4) {
      _zone4?.update(dt);
    }

    if (enteringDoor && !finished) {
      final targetX = finishDoor.position.x + finishDoor.size.x * 0.5 - player.size.x * 0.5;
      player.position.x += (targetX - player.position.x) * (dt * 8.0).clamp(0.0, 1.0);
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
      if (bolt.position.x < -80 || bolt.position.x > 1450) {
        bolt.removeFromParent();
        _spears.remove(bolt);
      }
    }

    final canFinish = (zone != 2 || (_zone2?.canFinish ?? false)) &&
        (zone != 3 || (_zone3?.canFinish ?? false)) &&
        (zone != 4 || (_zone4?.canFinish ?? true));
    if (!enteringDoor && !finished && canFinish && pRect.overlaps(fRect)) {
      _startDoorEnterAnimation();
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
  double scaleFactor = 1.0;
  double opacity = 1.0;
  double clock = 0;

  AnimatedHero({required this.skin}) : super(size: _sizeFor(skin));

  static Vector2 _sizeFor(PixelSkin s) {
    if (s.kind == 'fezot') return Vector2(FezotSprite.heroW, FezotSprite.heroH);
    final sp = kSprites[s.kind];
    if (sp != null) return Vector2(sp.heroW, sp.heroH);
    return Vector2(48, 48);
  }

  void applySkin(PixelSkin s) {
    final bottom = position.y + size.y;
    skin = s;
    size = _sizeFor(s);
    position.y = bottom - size.y;
  }

  void jump() {
    if (grounded && !game.frozen && !game.finished && !game.enteringDoor) {
      vy = -335;
      grounded = false;
    }
  }

  Iterable<Rect> _solidRects() sync* {
    for (final blk in game.blocks) {
      if (blk.visible && !blk.falling && blk.size.x > 0) {
        yield Rect.fromLTWH(blk.position.x, blk.position.y, blk.size.x, blk.size.y);
      }
    }
    final wall = game.z2Wall;
    if (wall != null && wall.active) {
      yield Rect.fromLTWH(wall.position.x, wall.position.y, wall.size.x, wall.size.y);
    }
    final z3w = game.z3Wall;
    if (z3w != null && z3w.visible && !z3w.falling) {
      yield Rect.fromLTWH(z3w.position.x, z3w.position.y, z3w.size.x, z3w.size.y);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    PixelCharacterPainter(
      skin: skin,
      walkPhase: animTimer * 4.5,
      facingRight: facingRight,
      scaleFactor: scaleFactor,
      opacity: opacity,
      clock: clock,
      airborne: !grounded,
    ).paint(canvas, Size(size.x, size.y));
  }

  @override
  void update(double dt) {
    super.update(dt);
    clock += dt;
    if (game.frozen || game.finished || game.enteringDoor) return;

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

    var nextX = (position.x + dir * 215 * game.speedMult * dt).clamp(10.0, game.maxPlayerX).toDouble();

    if (dir != 0) {
      for (final r in _solidRects()) {
        final test = Rect.fromLTWH(nextX, position.y, size.x, size.y);
        if (test.overlaps(r)) {
          nextX = dir > 0 ? r.left - size.x : r.right;
        }
      }
    }
    position.x = nextX;

    vy += 940 * dt;
    final prevBottom = position.y + size.y;
    position.y += vy * dt;
    final nextBottom = position.y + size.y;

    final leftFoot = position.x + size.x * 0.25;
    final rightFoot = position.x + size.x * 0.75;
    final centerFoot = position.x + size.x * 0.5;

    bool landed = false;

    if (vy >= 0) {
      double? surfaceY = game.getTreeTopSurfaceUnder(leftFoot, rightFoot, centerFoot, prevBottom, nextBottom);

      for (final blk in game.blocks) {
        if (!blk.visible || blk.falling || blk.size.x <= 0) continue;
        final top = blk.position.y;
        final overlapX = rightFoot >= blk.position.x && leftFoot <= blk.position.x + blk.size.x;
        if (overlapX && prevBottom <= top + 1.0 && nextBottom >= top) {
          surfaceY = surfaceY == null ? top : min(surfaceY, top);
        }
      }

      if (surfaceY != null) {
        position.y = surfaceY - size.y;
        vy = 0;
        grounded = true;
        landed = true;
      }
    }

    if (!landed) {
      grounded = false;
      final pRect = Rect.fromLTWH(position.x, position.y, size.x, size.y);
      for (final r in _solidRects()) {
        if (pRect.overlaps(r)) {
          if (prevBottom <= r.top + 24) {
            position.y = r.top - size.y;
            vy = 0;
            grounded = true;
          } else {
            final pushLeft = pRect.right - r.left;
            final pushRight = r.right - pRect.left;
            if (pushLeft < pushRight) {
              position.x = r.left - size.x;
            } else {
              position.x = r.right;
            }
          }
          break;
        }
      }
    }

    if (position.y > 760) {
      game.respawnPlayer();
    }
  }
}

class FinishDoorComponent extends PositionComponent {
  bool isOpen = false;
  double openProgress = 0.0;

  FinishDoorComponent({required super.position, required super.size});

  @override
  void update(double dt) {
    super.update(dt);
    if (isOpen && openProgress < 1.0) {
      openProgress = (openProgress + dt * 3.5).clamp(0.0, 1.0);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    PixelDoorPainter(openProgress: openProgress).paint(canvas, Size(size.x, size.y));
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

class SkinPreview extends StatefulWidget {
  final PixelSkin skin;
  final bool animate;
  const SkinPreview({super.key, required this.skin, this.animate = true});

  @override
  State<SkinPreview> createState() => _SkinPreviewState();
}

class _SkinPreviewState extends State<SkinPreview> with SingleTickerProviderStateMixin {
  static const double _loop = 12.0;
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 12));
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant SkinPreview old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.animate && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final d = min(box.maxWidth, box.maxHeight);
      return Center(
        child: SizedBox(
          width: d,
          height: d,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = widget.animate ? _c.value * _loop : 0.0;
              double phone = 0, walk = 0;
              if (t >= 2 && t < 3) {
                phone = t - 2;
              } else if (t >= 3 && t < 8) {
                phone = 1;
              } else if (t >= 8 && t < 9) {
                phone = 9 - t;
              } else if (t >= 9) {
                walk = (t - 9) * 4.5;
              }
              return CustomPaint(
                painter: PixelCharacterPainter(
                  skin: widget.skin,
                  walkPhase: walk,
                  facingRight: true,
                  clock: t,
                  phone: phone,
                ),
              );
            },
          ),
        ),
      );
    });
  }
}