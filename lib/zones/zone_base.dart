import '../game/devil_game.dart';

/// Barcha zonalar uchun asosiy klass
abstract class ZoneBase {
  final DevilPixelGame game;
  ZoneBase(this.game);

  /// Zonani yuklash (bloklar, eshik, tuzoqlar)
  void load();

  /// Har kadrda yangilash
  void update(double dt);

  /// Player o'lganda tiklash
  void reset();

  /// Eshikka kirish mumkinmi?
  bool get canFinish => true;

  /// Online/DB uchun state
  Map<String, dynamic> toJson() => {};
  void fromJson(Map<String, dynamic> json) {}
}