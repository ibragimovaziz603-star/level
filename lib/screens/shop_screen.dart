import 'package:flutter/material.dart';
import '../models/shop_state.dart';
import '../widgets/pixel_button.dart';

class ShopScreen extends StatelessWidget {
  final ShopState shop;
  final VoidCallback onHome;

  const ShopScreen({super.key, required this.shop, required this.onHome});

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
                  'DO\'KON',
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1F35),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFFFACC15),
                      width: 2,
                    ),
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
              child: Row(
                children: [
                  Expanded(
                    child: _Panel(
                      title: 'COIN SOTIB OLISH',
                      children: [
                        _CoinPack(
                          amount: 10,
                          price: '1 000 so\'m',
                          onTap: () {
                            shop.addCoins(10);
                            _toast(context, '+10 coin!');
                          },
                        ),
                        const SizedBox(height: 12),
                        _CoinPack(
                          amount: 100,
                          price: '10 000 so\'m',
                          onTap: () {
                            shop.addCoins(100);
                            _toast(context, '+100 coin!');
                          },
                        ),
                        const SizedBox(height: 12),
                        _CoinPack(
                          amount: 10000,
                          price: '100 000 so\'m',
                          onTap: () {
                            shop.addCoins(10000);
                            _toast(context, '+10 000 coin!');
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _Panel(
                      title: 'QOBILIYATLAR',
                      children: kAbilities.map((a) {
                        final count = shop.countOf(a.id);
                        final canBuy = shop.coins >= a.price;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _AbilityCard(
                            ability: a,
                            count: count,
                            canBuy: canBuy,
                            onTap: () {
                              if (shop.buyAbility(a)) {
                                _toast(context, '${a.name} x1 sotib olindi!');
                              } else {
                                _toast(context, 'Coin yetarli emas!');
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Scaffold talab qilmaydigan xavfsiz toast (Overlay orqali).
  void _toast(BuildContext context, String msg) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        bottom: 40,
        left: 0,
        right: 0,
        child: IgnorePointer(
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1F35),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFFACC15),
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFF000000),
                      offset: Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Text(
                  msg,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFACC15),
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 900), () {
      if (entry.mounted) entry.remove();
    });
  }
}

class _Panel extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Panel({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF141A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF38BDF8).withAlpha(120),
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF000000),
            offset: Offset(5, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFFFACC15),
              fontFamily: 'monospace',
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Column(children: children),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoinPack extends StatelessWidget {
  final int amount;
  final String price;
  final VoidCallback onTap;
  const _CoinPack({
    required this.amount,
    required this.price,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFEF08A), Color(0xFFFACC15)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.black, width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF000000),
              offset: Offset(4, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            const Text('🪙', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '+$amount coin',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: Color(0xFF1A1F35),
                  fontFamily: 'monospace',
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            Text(
              price,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: Color(0xFF1A1F35),
                fontFamily: 'monospace',
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AbilityCard extends StatelessWidget {
  final Ability ability;
  final int count;
  final bool canBuy;
  final VoidCallback onTap;
  const _AbilityCard({
    required this.ability,
    required this.count,
    required this.canBuy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasAny = count > 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: hasAny
                ? [const Color(0xFF16A34A), const Color(0xFF15803D)]
                : canBuy
                    ? [const Color(0xFF3B82F6), const Color(0xFF1E40AF)]
                    : [const Color(0xFF334155), const Color(0xFF1E293B)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.black, width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF000000),
              offset: Offset(4, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            Text(ability.emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ability.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      color: Colors.white,
                      fontFamily: 'monospace',
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    ability.desc,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                      fontFamily: 'monospace',
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (hasAny)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(70),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'x$count',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: Colors.white,
                        fontFamily: 'monospace',
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  '🪙 ${ability.price}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: Color(0xFFFACC15),
                    fontFamily: 'monospace',
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  canBuy ? '+ SOTIB OLISH' : 'COIN KAM',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 9,
                    color: canBuy ? Colors.white : Colors.white54,
                    fontFamily: 'monospace',
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}