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

class ShopState extends ChangeNotifier {
  int _coins = 0;
  final Map<String, int> _counts = {};

  int get coins => _coins;

  /// Miqdorni olish (0 = yo'q)
  int countOf(String id) => _counts[id] ?? 0;

  /// Miqdori > 0 bo'lsa true
  bool has(String id) => countOf(id) > 0;

  void addCoins(int amount) {
    _coins += amount;
    notifyListeners();
  }

  /// Qobiliyat sotib olish (1 dona)
  bool buyAbility(Ability a) {
    if (_coins < a.price) return false;
    _coins -= a.price;
    _counts[a.id] = (_counts[a.id] ?? 0) + 1;
    notifyListeners();
    return true;
  }

  /// Qobiliyatni ishlatish (1 dona kamayadi)
  bool useAbility(String id) {
    final c = _counts[id] ?? 0;
    if (c <= 0) return false;
    _counts[id] = c - 1;
    notifyListeners();
    return true;
  }

  void reset() {
    _coins = 0;
    _counts.clear();
    notifyListeners();
  }
}