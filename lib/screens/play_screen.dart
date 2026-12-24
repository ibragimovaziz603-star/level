import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../game/devil_game.dart';
import '../models/shop_state.dart';
import '../widgets/pixel_button.dart';
import '../widgets/move_button.dart';
import '../widgets/jump_button.dart';

class PlayScreen extends StatelessWidget {
  final DevilPixelGame game;
  final int zone;
  final int gameSessionId;
  final bool showWinOverlay;
  final VoidCallback onZones;
  final VoidCallback onHome;
  final VoidCallback? onNext;
  final VoidCallback onRetry;
  final VoidCallback onMenu;
  final VoidCallback onShop;
  final ShopState shop;

  const PlayScreen({
    super.key,
    required this.game,
    required this.zone,
    required this.gameSessionId,
    required this.showWinOverlay,
    required this.onZones,
    required this.onHome,
    required this.onNext,
    required this.onRetry,
    required this.onMenu,
    required this.onShop,
    required this.shop,
  });

  @override
  Widget build(BuildContext context) {
    final freezeCount = shop.countOf('freeze');
    final reverseCount = shop.countOf('reverse');

    return Material(
      color: const Color(0xFF0E1428),
      child: Stack(
        children: [
          GameWidget(key: ValueKey('zone_${zone}_$gameSessionId'), game: game),
          Positioned(
            top: 10,
            left: 12,
            child: Row(
              children: [
                pixelButton(
                  label: 'ZONALAR',
                  icon: Icons.list,
                  color: const Color(0xFF475569),
                  onTap: onZones,
                ),
                const SizedBox(width: 8),
                pixelButton(
                  label: 'HOME',
                  icon: Icons.home,
                  color: const Color(0xFF475569),
                  onTap: onHome,
                ),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 12,
            child: Row(
              children: [
                if (freezeCount > 0) ...[
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      pixelButton(
                        label: 'QOTIRISH',
                        color: const Color(0xFF3B82F6),
                        onTap: () {
                          if (shop.useAbility('freeze')) {
                            game.freeze2s();
                          }
                        },
                      ),
                      Positioned(
                        top: -6,
                        right: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFACC15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.black, width: 2),
                          ),
                          child: Text(
                            'x$freezeCount',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              color: Color(0xFF1A1F35),
                              fontFamily: 'monospace',
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                ],
                if (reverseCount > 0) ...[
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      pixelButton(
                        label: 'TESKARI',
                        color: const Color(0xFF7C3AED),
                        onTap: () {
                          if (shop.useAbility('reverse')) {
                            game.reverse4s();
                          }
                        },
                      ),
                      Positioned(
                        top: -6,
                        right: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFACC15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.black, width: 2),
                          ),
                          child: Text(
                            'x$reverseCount',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              color: Color(0xFF1A1F35),
                              fontFamily: 'monospace',
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                ],
                pixelButton(
                  label: 'SHOP',
                  icon: Icons.store,
                  color: const Color(0xFFF59E0B),
                  onTap: onShop,
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 22,
            left: 20,
            child: Row(
              children: [
                MoveButton(
                  icon: Icons.arrow_left,
                  isLeft: true,
                  onState: (v) => game.left = v,
                ),
                const SizedBox(width: 16),
                MoveButton(
                  icon: Icons.arrow_right,
                  isLeft: false,
                  onState: (v) => game.right = v,
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 22,
            right: 22,
            child: JumpButton(onTap: () => game.player.jump()),
          ),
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
                  border: Border.all(
                    color: const Color(0xFFFACC15),
                    width: 3,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFF000000),
                      offset: Offset(8, 8),
                      blurRadius: 0,
                    ),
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
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        pixelButton(
                          label: 'QAYTA',
                          color: const Color(0xFF475569),
                          onTap: onRetry,
                        ),
                        const SizedBox(width: 12),
                        if (onNext != null)
                          pixelButton(
                            label: 'KEYINGI ->',
                            color: const Color(0xFF16A34A),
                            onTap: onNext!,
                          )
                        else
                          pixelButton(
                            label: 'MENYU',
                            color: const Color(0xFFFACC15),
                            onTap: onMenu,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}