import 'dart:math';
import 'package:flutter/material.dart';
import '../models/pixel_skin.dart';
import '../models/shop_state.dart';
import '../game/devil_game.dart';
import '../screens/hub_screen.dart';
import '../screens/skins_screen.dart';
import '../screens/zones_screen.dart';
import '../screens/play_screen.dart';
import '../screens/shop_screen.dart';
import '../widgets/banner.dart';
import '../skins/entry_screen.dart';

enum ScreenType { entry, hub, skins, zones, play, shop }

const int kZoneCount = 8;

class AppRouter extends StatefulWidget {
  const AppRouter({super.key});

  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> {
  ScreenType screen = ScreenType.entry;
  PixelSkin skin = kPixelSkins.first;
  int zone = 1;
  int gameSessionId = 0;
  String? banner;
  bool showWinOverlay = false;
  int unlockedZones = 1;
  late DevilPixelGame game;
  final ShopState shop = ShopState();

  @override
  void initState() {
    super.initState();
    game = _createGame(1);
    shop.addListener(_onShopChanged);
  }

  @override
  void dispose() {
    shop.removeListener(_onShopChanged);
    shop.dispose();
    super.dispose();
  }

  void _onShopChanged() {
    if (mounted) setState(() {});
  }

  DevilPixelGame _createGame(int z) => DevilPixelGame(
        skin: skin,
        zone: z,
        onBanner: _showBanner,
        onZoneFinished: _onZoneFinished,
      );

  void _showBanner(String m) {
    if (!mounted) return;
    setState(() => banner = m);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && banner == m) setState(() => banner = null);
    });
  }

  void _onZoneFinished() {
    if (!mounted) return;
    setState(() {
      shop.completeZone(zone);
      if (zone < kZoneCount) {
        unlockedZones = max(unlockedZones, zone + 1);
      }
      showWinOverlay = true;
    });
  }

  void startZone(int z) {
    final available = z <= unlockedZones || shop.isZoneUnlocked(z);
    if (!available) {
      _showBanner('Bu zona qulflangan! Coin bilan oching yoki oldingi zonani tugating.');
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

  void unlockZoneWithCoins(int z) {
    final int price = z == 8 ? 200 : (kZonePrices[z] ?? 999999);

    if (shop.isZoneUnlocked(z)) {
      _showBanner('ZONA $z allaqachon ochilgan!');
      return;
    }

    if (shop.coins < price) {
      _showBanner('Coin yetarli emas! Kerak: 🪙$price (Sizda: 🪙${shop.coins})');
      return;
    }

    if (shop.unlockZoneWithCoins(z, price)) {
      setState(() {
        unlockedZones = max(unlockedZones, z);
      });
      _showBanner('ZONA $z ochildi! (-$price 🪙)');
    } else {
      _showBanner('Coin yetarli emas! Kerak: 🪙$price');
    }
  }

  void goTo(ScreenType s) => setState(() => screen = s);

  void setSkin(PixelSkin s) {
    setState(() {
      skin = s;
      game.setSkin(s);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          if (screen == ScreenType.entry)
            EntryScreen(
              subtitle: '',
              onOnline: () => _showBanner('ONLINE rejim tez orada! Hozir SOLO ni bosing.'),
              onSolo: () => goTo(ScreenType.hub),
            ),
          if (screen == ScreenType.hub)
            HubScreen(
              skin: skin,
              onBack: () => goTo(ScreenType.entry),
              onSkins: () => goTo(ScreenType.skins),
              onPlay: () => goTo(ScreenType.zones),
              onShop: () => goTo(ScreenType.shop),
            ),
          if (screen == ScreenType.skins)
            SkinsScreen(
              skin: skin,
              onHome: () => goTo(ScreenType.hub),
              onSelect: setSkin,
            ),
          if (screen == ScreenType.zones)
            ZonesScreen(
              unlockedZones: unlockedZones,
              shop: shop,
              onHome: () => goTo(ScreenType.hub),
              onStart: startZone,
              onUnlockWithCoins: unlockZoneWithCoins,
            ),
          if (screen == ScreenType.shop)
            ShopScreen(
              shop: shop,
              onHome: () => goTo(ScreenType.hub),
            ),
          if (screen == ScreenType.play)
            PlayScreen(
              game: game,
              zone: zone,
              gameSessionId: gameSessionId,
              showWinOverlay: showWinOverlay,
              shop: shop,
              onZones: () {
                game.left = false;
                game.right = false;
                setState(() {
                  showWinOverlay = false;
                  screen = ScreenType.zones;
                });
              },
              onHome: () {
                game.left = false;
                game.right = false;
                setState(() {
                  showWinOverlay = false;
                  screen = ScreenType.hub;
                });
              },
              onNext: zone < kZoneCount ? () => startZone(zone + 1) : null,
              onRetry: () => startZone(zone),
              onMenu: () => setState(() {
                showWinOverlay = false;
                screen = ScreenType.zones;
              }),
              onShop: () => setState(() {
                game.left = false;
                game.right = false;
                screen = ScreenType.shop;
              }),
            ),
          if (banner != null) BannerOverlay(message: banner!),
        ],
      ),
    );
  }
}