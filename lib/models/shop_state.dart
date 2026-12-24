import 'package:flutter/foundation.dart';

class Ability {
  final String id;
  final String name;
  final String desc;
  final int price;
  final String emoji;

  const Ability({
    required this.id,
    required this.name,
    required this.desc,
    required this.price,
    required this.emoji,
  });
}

const List<Ability> kAbilities = [
  Ability(
    id: 'freeze',
    name: 'QOTIRISH',
    desc: '2 soniya muzlatish',
    price: 5,
    emoji: '❄️',
  ),
  Ability(
    id: 'reverse',
    name: 'TESKARI',
    desc: '4 soniya teskari boshqaruv',
    price: 8,
    emoji: '🔄',
  ),
];

/// Zonalarni coin bilan ochish narxlari (1-zona bepul)
const Map<int, int> kZonePrices = {
  2: 10,
  3: 25,
  4: 30,
  5: 50,
  6: 100,
  7: 150,   // ← yangi
};

class ShopState extends ChangeNotifier {
  int _coins = 0;
  final Map<String, int> _counts = {};
  final Set<int> _unlockedByCoins = {};
  final Set<int> _completedZones = {};

  int get coins => _coins;

  int countOf(String id) => _counts[id] ?? 0;

  bool has(String id) => countOf(id) > 0;

  /// Zona ochiqmi?
  /// 1-zona doim ochiq.
  /// Coin bilan ochilgan yoki oldingi zona tugatilgan bo'lsa ochiq.
  bool isZoneUnlocked(int z) {
    if (z <= 1) return true;
    if (_unlockedByCoins.contains(z)) return true;
    if (_completedZones.contains(z - 1)) return true;
    return false;
  }

  /// Zona tugatilganmi?
  bool isZoneCompleted(int z) => _completedZones.contains(z);

  /// Zona tugatilganda chaqiriladi (keyingi zonani ochadi)
  void completeZone(int z) {
    if (_completedZones.add(z)) {
      notifyListeners();
    }
  }

  void addCoins(int amount) {
    _coins += amount;
    notifyListeners();
  }

  bool buyAbility(Ability a) {
    if (_coins < a.price) return false;
    _coins -= a.price;
    _counts[a.id] = (_counts[a.id] ?? 0) + 1;
    notifyListeners();
    return true;
  }

  bool useAbility(String id) {
    final c = _counts[id] ?? 0;
    if (c <= 0) return false;
    _counts[id] = c - 1;
    notifyListeners();
    return true;
  }

  /// Zonani coin bilan ochish. Muvaffaqiyatli bo'lsa true qaytaradi.
  bool unlockZoneWithCoins(int zone, int price) {
    if (zone <= 1 || _unlockedByCoins.contains(zone)) return true;
    final price = kZonePrices[zone];
    if (price == null) return false;
    if (_coins < price) return false;
    _coins -= price;
    _unlockedByCoins.add(zone);
    notifyListeners();
    return true;
  }

  void reset() {
    _coins = 0;
    _counts.clear();
    _unlockedByCoins.clear();
    _completedZones.clear();
    notifyListeners();
  }
}