import 'fezot_sprite.dart';
import 'pixel_sprite.dart';
import 'teacher_azam_sprite.dart';
import 'aslamboy_sprite.dart';
import 'sherzot_sprite.dart';
import 'ilxom_sprite.dart';
import 'trump_sprite.dart';
import 'musk_sprite.dart';
import 'stark_sprite.dart';

export 'fezot_sprite.dart';
export 'pixel_sprite.dart';

/// Fezot'dan tashqari hamma skinlar (kind -> sprite)
final Map<String, PixelSprite> kSprites = {
  'teacher_azam': teacherAzamSprite,
  'aslamboy': aslamboySprite,
  'sherzod': sherzotSprite,   // ← kalit 'sherzod' (main.dart dagi kind bilan mos)
  'ilxom': ilxomSprite,
  'trump': trumpSprite,
  'musk': muskSprite,
  'stark': starkSprite,
};

/// main() ichida bir marta chaqiriladi
Future<void> loadAllSprites() async {
  await FezotSprite.load();
  for (final s in kSprites.values) {
    await s.load();
  }
}