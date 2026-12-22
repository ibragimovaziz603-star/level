import 'dart:math';
import 'package:flutter/material.dart';
import '../models/pixel_skin.dart';
import '../skins/sprites.dart';

class HubBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFFFACC15).withAlpha(30);
    for (int i = 0; i < 40; i++) {
      final x = (i * 137.5) % size.width;
      final y = (i * 73.3) % size.height;
      canvas.drawRect(Rect.fromLTWH(x, y, 4, 4), p);
    }
    final p2 = Paint()..color = const Color(0xFF38BDF8).withAlpha(20);
    for (int i = 0; i < 20; i++) {
      final x = (i * 211.7) % size.width;
      final y = (i * 91.3) % size.height;
      canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), p2);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PixelDoorPainter extends CustomPainter {
  final double openProgress;

  PixelDoorPainter({this.openProgress = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final p = openProgress.clamp(0.0, 1.0);
    final u = size.width / 12.0;
    void px(double x, double y, double w, double h, Color c) => canvas.drawRect(
          Rect.fromLTWH(x * u, y * u, w * u, h * u),
          Paint()..color = c,
        );

    px(1, 0, 10, 16, const Color(0xFF3E1C14));
    px(2, 1, 8, 15, const Color(0xFF78350F));
    px(3, 2, 6, 14, const Color(0xFF0F172A));
    if (p > 0.05) {
      px(
        3.5,
        2.5,
        5,
        13,
        Color.lerp(const Color(0xFF1E293B), const Color(0xFFFEF08A), p * 0.45)!,
      );
    }

    final leafWidth = (6.0 * (1.0 - p * 0.78)).clamp(1.2, 6.0);
    px(3, 2, leafWidth, 14, const Color(0xFF16A34A));
    if (leafWidth > 2.2) {
      px(3.6, 3.2, leafWidth - 1.2, 4.2, const Color(0xFF22C55E));
      px(3.6, 8.8, leafWidth - 1.2, 5.2, const Color(0xFF15803D));
    }
    final knobX = (3.0 + leafWidth - 1.1).clamp(3.2, 8.2);
    px(knobX, 8, 0.9, 1.8, const Color(0xFFFACC15));
  }

  @override
  bool shouldRepaint(covariant PixelDoorPainter oldDelegate) =>
      oldDelegate.openProgress != openProgress;
}

class PixelCharacterPainter extends CustomPainter {
  final PixelSkin skin;
  final double walkPhase;
  final bool facingRight;
  final double scaleFactor;
  final double opacity;
  final double clock;
  final double phone;
  final bool airborne;

  PixelCharacterPainter({
    required this.skin,
    required this.walkPhase,
    required this.facingRight,
    this.scaleFactor = 1.0,
    this.opacity = 1.0,
    this.clock = 0,
    this.phone = 0,
    this.airborne = false,
  });

  void _px(
    Canvas canvas,
    double unit,
    double gx,
    double gy,
    double gw,
    double gh,
    Color color,
  ) {
    final baseAlpha = (color.a * 255.0).round().clamp(0, 255);
    final finalAlpha = (baseAlpha * opacity.clamp(0.0, 1.0)).round().clamp(0, 255);
    canvas.drawRect(
      Rect.fromLTWH(gx * unit, gy * unit, gw * unit, gh * unit),
      Paint()..color = color.withAlpha(finalAlpha),
    );
  }

  void _paintAnimal(
    Canvas canvas,
    double unit,
    double bob,
    double legShift,
    Color outline,
  ) {
    final tailSwing = cos(walkPhase * pi * 2) * 1.0;
    if (skin.kind == 'rat') {
      _px(canvas, unit, 0, 10 + tailSwing, 3, 1, skin.accent);
      _px(canvas, unit, 2, 9 + tailSwing, 2, 1, skin.accent);
    } else {
      _px(canvas, unit, 1, 6 + tailSwing, 2, 5, skin.shade);
      _px(canvas, unit, 2, 5 + tailSwing, 2, 2, skin.body);
    }

    if (skin.kind == 'cat' || skin.kind == 'lion') {
      _px(canvas, unit, 4, 2 + bob, 2, 2, outline);
      _px(canvas, unit, 10, 2 + bob, 2, 2, outline);
      _px(canvas, unit, 4, 3 + bob, 1, 1, skin.accent);
      _px(canvas, unit, 10, 3 + bob, 1, 1, skin.accent);
    } else if (skin.kind == 'rat') {
      _px(canvas, unit, 4, 2 + bob, 3, 3, outline);
      _px(canvas, unit, 10, 2 + bob, 3, 3, outline);
      _px(canvas, unit, 5, 3 + bob, 1, 1, skin.accent);
      _px(canvas, unit, 11, 3 + bob, 1, 1, skin.accent);
    } else if (skin.kind == 'goose') {
      _px(canvas, unit, 12, 5 + bob, 3, 2, skin.accent);
    }

    _px(canvas, unit, 3, 4 + bob, 10, 8, outline);
    _px(canvas, unit, 4, 5 + bob, 8, 6, skin.body);
    _px(canvas, unit, 4, 9 + bob, 8, 2, skin.shade);

    _px(canvas, unit, 5, 6 + bob, 2, 2, Colors.white);
    _px(canvas, unit, 9, 6 + bob, 2, 2, Colors.white);
    _px(canvas, unit, 6, 7 + bob, 1, 1, outline);
    _px(canvas, unit, 10, 7 + bob, 1, 1, outline);
    _px(canvas, unit, 8, 8 + bob, 1, 1, skin.accent);

    _px(canvas, unit, 4 + legShift, 12, 3, 3, outline);
    _px(canvas, unit, 5 + legShift, 12, 2, 2, skin.shade);
    _px(canvas, unit, 9 - legShift, 12, 3, 3, outline);
    _px(canvas, unit, 10 - legShift, 12, 2, 2, skin.shade);
  }

  void _paintFezotDetailed(
    Canvas canvas,
    double unit,
    double bob,
    double legShift,
    double armSwing,
    Color outline,
  ) {
    const hair = Color(0xFF121214);
    const skinBase = Color(0xFFE2AE81);
    const skinLight = Color(0xFFEFC499);
    const skinShade = Color(0xFFB97F58);
    const white = Color(0xFFF8FAFC);
    const whiteShade = Color(0xFFCBD5E1);
    const grey = Color(0xFF94A3B8);
    const red = Color(0xFFDC2626);
    const pants = Color(0xFF1B1C20);
    const pantsLight = Color(0xFF2B2D33);
    const letterCol = Color(0xFF1F2937);

    void r(double x, double y, double w, double h, Color c) =>
        _px(canvas, unit, x, y, w, h, c);

    void glyph(List<String> rows, double gx, double gy) {
      const c = 0.55;
      for (int y = 0; y < rows.length; y++) {
        for (int x = 0; x < rows[y].length; x++) {
          if (rows[y][x] == '1') r(gx + x * c, gy + y * c, c, c, letterCol);
        }
      }
    }

    final liftL = max(0.0, legShift) * 0.45;
    final liftR = max(0.0, -legShift) * 0.45;
    final lx = 3.9 + legShift * 0.6;
    final rx = 8.1 - legShift * 0.6;

    r(lx, 11.8, 4.0, 2.6 - liftL, outline);
    r(lx + 0.4, 12.0, 3.2, 2.2 - liftL, pants);
    r(lx + 0.4, 12.0, 0.8, 2.2 - liftL, pantsLight);
    r(lx - 0.4, 14.0 - liftL, 4.8, 1.7, outline);
    r(lx, 14.3 - liftL, 4.0, 1.1, white);
    r(lx, 15.0 - liftL, 4.0, 0.4, whiteShade);

    r(rx, 11.8, 4.0, 2.6 - liftR, outline);
    r(rx + 0.4, 12.0, 3.2, 2.2 - liftR, pants);
    r(rx + 0.4, 12.0, 0.8, 2.2 - liftR, pantsLight);
    r(rx - 0.4, 14.0 - liftR, 4.8, 1.7, outline);
    r(rx, 14.3 - liftR, 4.0, 1.1, white);
    r(rx, 15.0 - liftR, 4.0, 0.4, whiteShade);

    r(3.1, 7.4 + bob, 9.8, 4.6, outline);
    r(3.5, 7.7 + bob, 9.0, 3.9, white);
    r(3.5, 11.0 + bob, 9.0, 0.6, whiteShade);
    r(4.2, 7.4 + bob, 7.6, 1.0, whiteShade);

    r(6.9, 8.0 + bob, 0.4, 1.0, grey);
    r(8.7, 8.0 + bob, 0.4, 1.0, grey);

    if (facingRight) {
      glyph(['101', '101', '101', '111'], 3.8, 8.9 + bob);
      glyph(['111', '101', '111', '100'], 5.5, 8.9 + bob);
      glyph(['111', '100', '101', '111'], 7.2, 8.9 + bob);
    } else {
      r(4.2, 9.3 + bob, 3.6, 0.6, grey);
    }

    r(10.0, 8.0 + bob, 1.0, 0.5, grey);
    r(9.5, 8.5 + bob, 1.0, 0.5, grey);
    r(9.1, 9.0 + bob, 1.0, 0.5, grey);
    r(11.2, 8.0 + bob, 1.2, 0.5, red);
    r(10.7, 8.5 + bob, 1.2, 0.5, red);
    r(10.2, 9.0 + bob, 1.2, 0.5, red);

    final lay = -armSwing * 0.4;
    final ray = armSwing * 0.4;

    r(1.7, 7.9 + bob + lay, 1.8, 3.8, outline);
    r(2.0, 8.2 + bob + lay, 1.2, 2.4, white);
    r(2.0, 10.3 + bob + lay, 1.2, 0.4, whiteShade);
    r(2.0, 10.7 + bob + lay, 1.2, 0.9, skinBase);

    r(12.5, 7.9 + bob + ray, 1.8, 3.8, outline);
    r(12.8, 8.2 + bob + ray, 1.2, 2.4, white);
    r(12.8, 10.3 + bob + ray, 1.2, 0.4, whiteShade);
    r(12.8, 10.7 + bob + ray, 1.2, 0.9, skinBase);

    r(3.1, 4.0 + bob, 1.3, 2.2, outline);
    r(3.4, 4.3 + bob, 0.9, 1.6, skinBase);
    r(11.6, 4.0 + bob, 1.3, 2.2, outline);
    r(11.7, 4.3 + bob, 0.9, 1.6, skinBase);

    r(3.8, 0.4 + bob, 8.4, 7.0, outline);
    r(4.2, 2.6 + bob, 7.6, 4.4, skinBase);
    r(4.6, 3.0 + bob, 5.6, 2.0, skinLight);
    r(10.0, 3.6 + bob, 1.6, 3.2, skinShade);

    r(4.2, 0.8 + bob, 7.6, 2.2, hair);
    r(5.0, 0.4 + bob, 1.4, 0.6, hair);
    r(7.2, 0.2 + bob, 1.6, 0.8, hair);
    r(9.6, 0.4 + bob, 1.4, 0.6, hair);
    r(4.2, 2.8 + bob, 0.9, 1.9, hair);
    r(10.9, 2.8 + bob, 0.9, 1.9, hair);
    r(5.1, 2.8 + bob, 0.8, 0.5, hair);
    r(6.7, 2.8 + bob, 0.8, 0.5, hair);
    r(8.4, 2.8 + bob, 0.8, 0.5, hair);
    r(10.0, 2.8 + bob, 0.8, 0.5, hair);

    r(5.0, 3.6 + bob, 2.4, 0.6, hair);
    r(8.6, 3.6 + bob, 2.4, 0.6, hair);

    r(5.4, 4.4 + bob, 1.8, 1.2, white);
    r(8.8, 4.4 + bob, 1.8, 1.2, white);
    r(6.2, 4.5 + bob, 0.9, 1.0, hair);
    r(9.6, 4.5 + bob, 0.9, 1.0, hair);
    r(5.4, 5.6 + bob, 1.8, 0.3, skinShade);
    r(8.8, 5.6 + bob, 1.8, 0.3, skinShade);

    r(7.6, 5.3 + bob, 0.9, 1.0, skinShade);
    r(7.0, 6.4 + bob, 2.0, 0.4, const Color(0xFF7A3E3E));
    r(4.8, 6.6 + bob, 6.4, 0.4, skinShade);
  }

  void _paintHuman(
    Canvas canvas,
    double unit,
    double bob,
    double legShift,
    double armSwing,
    Color outline,
  ) {
    if (skin.kind == 'fezot') {
      _paintFezotDetailed(canvas, unit, bob, legShift, armSwing, outline);
      return;
    }

    const skinTone = Color(0xFFF3C69F);
    const blackHair = Color(0xFF18181B);
    const darkHair = Color(0xFF27272A);

    final extraW = (skin.bellyScale - 1.0) * 3.8;
    final torsoW = 6.4 + extraW;
    final torsoX = 8.0 - torsoW * 0.5;

    switch (skin.kind) {
      case 'teacher_azam':
        _px(canvas, unit, 4.2, 0.7 + bob, 7.6, 2.8, darkHair);
        _px(canvas, unit, 3.8, 1.5 + bob, 1.4, 3.2, darkHair);
        _px(canvas, unit, 10.8, 1.5 + bob, 1.4, 3.0, darkHair);
        break;
      case 'aslamboy':
        _px(canvas, unit, 4.6, 0.9 + bob, 6.8, 2.4, blackHair);
        _px(canvas, unit, 10.2, 1.4 + bob, 1.5, 2.2, blackHair);
        break;
      case 'sherzod':
        _px(canvas, unit, 5.0, 1.1 + bob, 6.0, 2.0, blackHair);
        _px(canvas, unit, 4.5, 2.2 + bob, 1.0, 2.0, const Color(0xFF52525B));
        break;
      case 'ilxom':
        _px(canvas, unit, 4.4, 2.4 + bob, 7.2, 1.6, blackHair);
        _px(canvas, unit, 4.6, 0.8 + bob, 6.8, 1.8, const Color(0xFFF472B6));
        _px(canvas, unit, 2.8, 2.2 + bob, 10.4, 1.0, const Color(0xFFEC4899));
        _px(canvas, unit, 10.6, 3.2 + bob, 0.8, 2.2, const Color(0xFFF472B6));
        break;
      case 'trump':
        _px(canvas, unit, 4.4, 0.6 + bob, 7.4, 2.4, const Color(0xFFFACC15));
        _px(canvas, unit, 4.2, 1.4 + bob, 1.2, 1.8, const Color(0xFFEAB308));
        _px(canvas, unit, 10.4, 1.2 + bob, 1.6, 1.6, const Color(0xFFFDE047));
        break;
      case 'musk':
        _px(canvas, unit, 4.6, 0.9 + bob, 6.8, 2.3, const Color(0xFF1E293B));
        _px(canvas, unit, 4.5, 1.8 + bob, 1.0, 2.0, const Color(0xFF1E293B));
        break;
      case 'stark':
        _px(canvas, unit, 4.2, 0.8 + bob, 7.6, 2.6, darkHair);
        _px(canvas, unit, 3.8, 1.6 + bob, 1.3, 2.8, darkHair);
        _px(canvas, unit, 10.9, 1.6 + bob, 1.3, 2.6, darkHair);
        break;
      case 'rick':
        _px(canvas, unit, 3.0, 0.5 + bob, 10.0, 2.8, const Color(0xFF38BDF8));
        _px(canvas, unit, 2.2, 1.5 + bob, 2.0, 2.0, const Color(0xFF7DD3FC));
        _px(canvas, unit, 11.8, 1.5 + bob, 2.0, 2.0, const Color(0xFF7DD3FC));
        break;
      case 'spiderman':
        _px(canvas, unit, 4.8, 1.4 + bob, 6.4, 5.2, const Color(0xFFDC2626));
        break;
    }

    if (skin.kind != 'spiderman') {
      _px(canvas, unit, 4.6, 2.2 + bob, 6.8, 4.6, outline);
      _px(
        canvas,
        unit,
        5.0,
        2.6 + bob,
        6.0,
        3.8,
        skin.kind == 'trump' ? const Color(0xFFFDBA74) : skinTone,
      );

      if (skin.kind == 'stark') {
        _px(canvas, unit, 5.4, 3.6 + bob, 2.4, 1.8, outline);
        _px(canvas, unit, 8.2, 3.6 + bob, 2.4, 1.8, outline);
        _px(canvas, unit, 5.8, 4.0 + bob, 1.5, 0.9, const Color(0xFF334155));
        _px(canvas, unit, 8.6, 4.0 + bob, 1.5, 0.9, const Color(0xFF334155));
      } else if (skin.kind == 'teacher_azam') {
        _px(canvas, unit, 5.5, 3.6 + bob, 2.2, 1.8, outline);
        _px(canvas, unit, 8.3, 3.6 + bob, 2.2, 1.8, outline);
        _px(canvas, unit, 5.9, 4.0 + bob, 1.4, 1.0, Colors.white);
        _px(canvas, unit, 8.7, 4.0 + bob, 1.4, 1.0, Colors.white);
        _px(canvas, unit, 6.5, 4.2 + bob, 0.8, 0.8, outline);
        _px(canvas, unit, 9.3, 4.2 + bob, 0.8, 0.8, outline);
      } else {
        _px(canvas, unit, 6.2, 4.0 + bob, 1.1, 1.2, outline);
        _px(canvas, unit, 9.1, 4.0 + bob, 1.1, 1.2, outline);
      }

      if (skin.kind == 'sherzod' ||
          skin.kind == 'teacher_azam' ||
          skin.kind == 'stark') {
        _px(canvas, unit, 5.4, 5.4 + bob, 5.6, 1.4, const Color(0xFF18181B));
        if (skin.kind == 'sherzod') {
          _px(canvas, unit, 6.6, 5.5 + bob, 1.8, 0.9, const Color(0xFFF87171));
        }
      } else if (skin.kind == 'aslamboy') {
        _px(canvas, unit, 7.0, 5.5 + bob, 2.0, 0.8, const Color(0xFFBE123C));
      } else {
        _px(canvas, unit, 7.3, 5.6 + bob, 1.5, 0.7, outline);
      }
    } else {
      _px(canvas, unit, 6.0, 3.8 + bob, 1.5, 1.4, Colors.white);
      _px(canvas, unit, 9.0, 3.8 + bob, 1.5, 1.4, Colors.white);
    }

    _px(canvas, unit, torsoX - 0.3, 7.0 + bob, torsoW + 0.6, 4.6, outline);
    _px(canvas, unit, torsoX, 7.3 + bob, torsoW, 4.0, skin.body);

    if (skin.kind == 'teacher_azam') {
      _px(
        canvas,
        unit,
        torsoX + 1.8,
        7.3 + bob,
        torsoW - 3.6,
        4.0,
        const Color(0xFF93C5FD),
      );
    } else if (skin.kind == 'aslamboy') {
      _px(
        canvas,
        unit,
        torsoX + torsoW - 2.4,
        8.2 + bob,
        1.4,
        1.4,
        const Color(0xFFCBD5E1),
      );
    } else if (skin.kind == 'trump') {
      _px(
        canvas,
        unit,
        torsoX + 2.0,
        7.3 + bob,
        torsoW - 4.0,
        4.0,
        Colors.white,
      );
      _px(
        canvas,
        unit,
        torsoX + torsoW * 0.42,
        7.4 + bob,
        1.2,
        3.4,
        const Color(0xFFDC2626),
      );
    } else if (skin.kind == 'stark') {
      _px(
        canvas,
        unit,
        torsoX + torsoW * 0.44,
        8.4 + bob,
        1.4,
        1.4,
        const Color(0xFF38BDF8),
      );
    } else if (skin.kind == 'ilxom') {
      _px(
        canvas,
        unit,
        torsoX + 1.2,
        10.4 + bob,
        torsoW - 2.4,
        0.9,
        const Color(0xFFF472B6),
      );
    }

    final leftArmY = 7.4 + bob - armSwing * 0.75;
    final rightArmY = 7.4 + bob + armSwing * 0.75;
    final armCol =
        (skin.kind == 'trump' || skin.kind == 'musk' || skin.kind == 'stark')
            ? skin.body
            : (skin.kind == 'teacher_azam'
                ? const Color(0xFF2563EB)
                : skinTone);

    _px(canvas, unit, torsoX - 1.6, leftArmY, 1.5, 3.4, armCol);
    _px(canvas, unit, torsoX - 1.6, leftArmY + 3.0, 1.5, 1.0, skinTone);
    _px(canvas, unit, torsoX + torsoW + 0.1, rightArmY, 1.5, 3.4, armCol);
    _px(canvas, unit, torsoX + torsoW + 0.1, rightArmY + 3.0, 1.5, 1.0, skinTone);

    final shoeColor =
        skin.kind == 'ilxom' ? const Color(0xFFF472B6) : const Color(0xFF18181B);
    final pantsColor = skin.kind == 'aslamboy'
        ? const Color(0xFF64748B)
        : (skin.kind == 'trump'
            ? const Color(0xFF1E3A8A)
            : const Color(0xFF18181B));

    _px(canvas, unit, 5.3 + legShift, 11.4, 2.0, 2.6, outline);
    _px(canvas, unit, 5.5 + legShift, 11.5, 1.6, 2.3, pantsColor);
    _px(canvas, unit, 5.3 + legShift, 13.7, 2.3, 1.3, shoeColor);

    _px(canvas, unit, 8.7 - legShift, 11.4, 2.0, 2.6, outline);
    _px(canvas, unit, 8.9 - legShift, 11.5, 1.6, 2.3, pantsColor);
    _px(canvas, unit, 8.7 - legShift, 13.7, 2.3, 1.3, shoeColor);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 16.0;
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.scale(scaleFactor, scaleFactor);
    canvas.translate(-size.width * 0.5, -size.height * 0.5);

    if (!facingRight) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    final isWalking = walkPhase > 0.01;
    final bob = isWalking ? sin(walkPhase * pi * 2) * 0.65 : 0.0;
    final legShift = isWalking ? sin(walkPhase * pi * 2) * 1.7 : 0.0;
    final armSwing = isWalking ? sin(walkPhase * pi * 2) * 1.5 : 0.0;
    const outline = Color(0xFF18181B);

    if (skin.kind == 'fezot' && FezotSprite.image != null) {
      FezotSprite.paint(
        canvas,
        size,
        walkPhase: walkPhase,
        facingRight: facingRight,
        opacity: opacity,
        clock: clock,
        phone: phone,
        airborne: airborne,
      );
    } else if (kSprites.containsKey(skin.kind) &&
        kSprites[skin.kind]!.image != null) {
      kSprites[skin.kind]!.paint(
        canvas,
        size,
        walkPhase: walkPhase,
        facingRight: facingRight,
        opacity: opacity,
        clock: clock,
        phone: phone,
        airborne: airborne,
      );
    } else if (skin.isHuman) {
      _paintHuman(canvas, unit, bob, legShift, armSwing, outline);
    } else {
      _paintAnimal(canvas, unit, bob, legShift, outline);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PixelCharacterPainter old) =>
      old.skin.id != skin.id ||
      old.walkPhase != walkPhase ||
      old.facingRight != facingRight ||
      old.scaleFactor != scaleFactor ||
      old.opacity != opacity ||
      old.clock != clock ||
      old.phone != phone ||
      old.airborne != airborne;
}