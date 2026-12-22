import 'package:flutter/material.dart';
import '../models/pixel_skin.dart';
import '../game/painters.dart';
import '../widgets/pixel_button.dart';
import '../widgets/skin_preview.dart';

class HubScreen extends StatelessWidget {
  final PixelSkin skin;
  final VoidCallback onBack;
  final VoidCallback onSkins;
  final VoidCallback onPlay;

  const HubScreen({
    super.key,
    required this.skin,
    required this.onBack,
    required this.onSkins,
    required this.onPlay,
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
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: HubBgPainter())),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    pixelButton(
                      label: 'KIRISH',
                      icon: Icons.arrow_back,
                      color: const Color(0xFF475569),
                      onTap: onBack,
                    ),
                    const Text(
                      'PERSONAJ LOBI',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: Color(0xFFFACC15),
                        fontFamily: 'monospace',
                        shadows: [
                          Shadow(
                            color: Color(0xFF000000),
                            offset: Offset(2, 2),
                            blurRadius: 0,
                          ),
                        ],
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
                                      BoxShadow(
                                        color: Color(0xFF000000),
                                        offset: Offset(8, 8),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                                  child: SkinPreview(skin: skin),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 6,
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
                                skin.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: Color(0xFFFACC15),
                                  fontFamily: 'monospace',
                                  letterSpacing: 1.2,
                                  shadows: [
                                    Shadow(
                                      color: Color(0xFF000000),
                                      offset: Offset(2, 2),
                                      blurRadius: 0,
                                    ),
                                  ],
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
                            pixelButton(
                              label: 'SKINS (${kPixelSkins.length})',
                              icon: Icons.palette,
                              color: const Color(0xFF7C3AED),
                              onTap: onSkins,
                            ),
                            const SizedBox(height: 18),
                            pixelButton(
                              label: 'IGRA',
                              icon: Icons.play_arrow,
                              color: const Color(0xFFDC2626),
                              onTap: onPlay,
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
  }
}