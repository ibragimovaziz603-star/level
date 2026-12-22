import 'package:flutter/material.dart';

class PixelSkin {
  final int id;
  final String name;
  final String kind;
  final Color body;
  final Color shade;
  final Color accent;
  final bool isHuman;
  final double bellyScale;

  const PixelSkin(
    this.id,
    this.name,
    this.kind,
    this.body,
    this.shade,
    this.accent, {
    this.isHuman = false,
    this.bellyScale = 1.0,
  });
}

const List<PixelSkin> kPixelSkins = [
  PixelSkin(10, 'Fezot', 'fezot', Color(0xFFF3F4F6), Color(0xFF1F2937), Color(0xFFEF4444), isHuman: true, bellyScale: 1.25),
  PixelSkin(11, 'Teacher Azam', 'teacher_azam', Color(0xFF2563EB), Color(0xFF1E293B), Color(0xFF38BDF8), isHuman: true),
  PixelSkin(12, 'Ilxom (IXA)', 'ilxom', Color(0xFF27272A), Color(0xFF18181B), Color(0xFFF472B6), isHuman: true),
  // Sherzot: qora fon → kulrang (ko'rinishi uchun)
  PixelSkin(13, 'Sherzot (UPG)', 'sherzod', Color(0xFF64748B), Color(0xFF334155), Color(0xFFF8FAFC), isHuman: true, bellyScale: 1.45),
  PixelSkin(14, 'Aslamboy', 'aslamboy', Color(0xFFF8FAFC), Color(0xFF64748B), Color(0xFF94A3B8), isHuman: true),
  PixelSkin(15, 'Donald Trump', 'trump', Color(0xFF1E3A8A), Color(0xFF172554), Color(0xFFDC2626), isHuman: true),
  PixelSkin(16, 'Elon Musk', 'musk', Color(0xFF18181B), Color(0xFF09090B), Color(0xFF38BDF8), isHuman: true),
  PixelSkin(17, 'Tony Stark', 'stark', Color(0xFF18181B), Color(0xFF09090B), Color(0xFF38BDF8), isHuman: true),
];