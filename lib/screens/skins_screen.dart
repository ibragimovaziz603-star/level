import 'package:flutter/material.dart';
import '../models/pixel_skin.dart';
import '../widgets/pixel_button.dart';
import '../widgets/skin_preview.dart';

class SkinsScreen extends StatelessWidget {
  final PixelSkin skin;
  final VoidCallback onHome;
  final void Function(PixelSkin) onSelect;

  const SkinsScreen({
    super.key,
    required this.skin,
    required this.onHome,
    required this.onSelect,
  });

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
        padding: const EdgeInsets.all(14),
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
                      decoration: TextDecoration.none,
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

                  // Sherzot uchun oqroq fon (qora kiyim ko'rinishi uchun)
                  final isSherzot = s.kind == 'sherzod';
                  final bgColors = active
                      ? [const Color(0xFFFEF08A), const Color(0xFFFACC15)]
                      : isSherzot
                          ? [const Color(0xFFE2E8F0), const Color(0xFFCBD5E1)]
                          : [Colors.white, const Color(0xFFE2E8F0)];

                  return GestureDetector(
                    onTap: () {
                      if (active) {
                        // 2 marta bosilsa — Hub ga qaytish
                        onHome();
                      } else {
                        onSelect(s);
                      }
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: bgColors,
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
                                decoration: TextDecoration.none,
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
  }
}