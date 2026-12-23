import 'package:flutter/material.dart';
import '../models/shop_state.dart';
import '../widgets/pixel_button.dart';

class ZonesScreen extends StatelessWidget {
  final int unlockedZones; // o'yin orqali ochilgan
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

  static const _desc = [
    'Masofaga kelganda 1.5s ochilib, keyin yana yo\'lakka qaytuvchi tuzoq',
    'Eshik chapda chiqadi, katta chuqur sinadi, zabor ketgach yer qaytadi, eshik o\'ngga qochadi',
    'Asabbuzar zona: soxta zamin, tosh yomg\'iri, qochuvchi yer, troll qutilar va qochuvchi eshik',
    'Bosganda tushib ketadigan pol + nayzalar',
    'Barcha tuzoqlar va sovg\'alar birga',
    'Tikanli chuqur, tushadigan toshlar va tikanli shar',
  ];

  static const _baseColor = Color(0xFF1E293B);
  static const _accentColor = Color(0xFF38BDF8);

  /// Bitta tizim: 1-zona doim ochiq, qolganlari oldingi zona tugatilsa
  /// yoki coin bilan ochilsa ochiladi. (Sinov uchun z == 6 olib tashlandi)
  bool _isUnlocked(int z) =>
      z <= unlockedZones || shop.isZoneUnlocked(z);

  @override
  Widget build(BuildContext context) {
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
                pixelButton(
                  label: 'HOME',
                  icon: Icons.home,
                  color: const Color(0xFF475569),
                  onTap: onHome,
                ),
                const Text(
                  '6 ZONA',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: Color(0xFFFACC15),
                    fontFamily: 'monospace',
                    decoration: TextDecoration.none,
                    shadows: [
                      Shadow(
                        color: Color(0xFF000000),
                        offset: Offset(2, 2),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1F35),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFFACC15), width: 2),
                  ),
                  child: Text(
                    '🪙 ${shop.coins}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFACC15),
                      fontFamily: 'monospace',
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                itemCount: _desc.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final z = i + 1;
                  final unlocked = _isUnlocked(z);
                  final completed = z < unlockedZones || shop.isZoneCompleted(z);
                  final coinPrice = kZonePrices[z];

                  return GestureDetector(
                    onTap: unlocked ? () => onStart(z) : null,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: unlocked
                              ? [
                                  Color.lerp(_baseColor, _accentColor, 0.12)!,
                                  Color.lerp(_baseColor, Colors.black, 0.15)!,
                                ]
                              : [
                                  const Color(0xFF141A2E),
                                  const Color(0xFF0E1428),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: unlocked
                              ? _accentColor.withAlpha(120)
                              : Colors.black,
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF000000),
                            offset: Offset(5, 5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: unlocked
                                    ? _accentColor.withAlpha(35)
                                    : Colors.black.withAlpha(70),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: unlocked
                                      ? _accentColor.withAlpha(150)
                                      : Colors.white.withAlpha(40),
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                unlocked
                                    ? (completed
                                        ? Icons.check_circle
                                        : Icons.lock_open)
                                    : Icons.lock,
                                color: unlocked
                                    ? (completed
                                        ? const Color(0xFF22C55E)
                                        : _accentColor)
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
                                          color: unlocked
                                              ? Colors.white
                                              : Colors.white.withAlpha(100),
                                          letterSpacing: 1.2,
                                          decoration: TextDecoration.none,
                                          shadows: unlocked
                                              ? const [
                                                  Shadow(
                                                    color: Color(0x88000000),
                                                    offset: Offset(2, 2),
                                                    blurRadius: 0,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: unlocked
                                              ? _accentColor.withAlpha(60)
                                              : Colors.black.withAlpha(90),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          completed
                                              ? 'TUGATILGAN'
                                              : '$z/${_desc.length}',
                                          style: TextStyle(
                                            color: unlocked
                                                ? (completed
                                                    ? const Color(0xFF22C55E)
                                                    : const Color(0xFFFACC15))
                                                : Colors.white.withAlpha(90),
                                            fontWeight: FontWeight.w900,
                                            fontFamily: 'monospace',
                                            fontSize: 10,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    unlocked
                                        ? _desc[i]
                                        : 'Bu zona qulflangan. Avval oldingi zonani tugating.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: unlocked
                                          ? const Color(0xFFE2E8F0)
                                          : Colors.white.withAlpha(80),
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (unlocked)
                              pixelButton(
                                label: completed ? 'QAYTA' : 'BOSHLASH',
                                color: completed
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFF16A34A),
                                compact: true,
                                onTap: () => onStart(z),
                              )
                            else if (coinPrice != null)
                              pixelButton(
                                label: 'OCHISH 🪙$coinPrice',
                                color: const Color(0xFFF59E0B),
                                compact: true,
                                onTap: () => onUnlockWithCoins(z),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(70),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.white.withAlpha(40),
                                    width: 2,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.lock,
                                      color: Colors.white54,
                                      size: 16,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'QULF',
                                      style: TextStyle(
                                        color: Colors.white54,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                        fontFamily: 'monospace',
                                        decoration: TextDecoration.none,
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
}