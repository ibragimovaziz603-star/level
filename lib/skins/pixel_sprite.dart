import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class PixelSprite {
  final String kind;
  final int cols;
  final int rows;
  final int legTop;
  final int legSrcTop;
  final int legSplit;
  final int armTop;
  final int armCover;
  final int armLeftEnd;
  final int armRightStart;
  final List<int> palette;
  final List<String> data;

  ui.Image? image;

  PixelSprite({
    required this.kind,
    required this.cols,
    required this.rows,
    required this.legTop,
    required this.legSrcTop,
    required this.legSplit,
    required this.armTop,
    required this.armCover,
    required this.armLeftEnd,
    required this.armRightStart,
    required this.palette,
    required this.data,
  });

  double get heroH => 76;
  double get heroW => heroH * cols / rows;

  Future<void> load() async {
    if (image != null) return;

    final bytes = Uint8List(cols * rows * 4);
    const abc = '0123456789abcdefghijklmnopqrstuvwxyz';

    for (int r = 0; r < rows; r++) {
      if (r >= data.length) break;
      final line = data[r];

      for (int c = 0; c < cols; c++) {
        if (c >= line.length) continue;

        final ch = line[c];
        if (ch == '.' || ch == ' ') continue;

        final idx = abc.indexOf(ch);
        if (idx < 0 || idx >= palette.length) continue;

        final col = palette[idx];
        final o = (r * cols + c) * 4;
        bytes[o] = (col >> 16) & 0xFF;
        bytes[o + 1] = (col >> 8) & 0xFF;
        bytes[o + 2] = col & 0xFF;
        bytes[o + 3] = 0xFF;
      }
    }

    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      bytes,
      cols,
      rows,
      ui.PixelFormat.rgba8888,
      (ui.Image im) => done.complete(im),
    );
    image = await done.future;
  }

  void paint(
    Canvas canvas,
    Size size, {
    required double walkPhase,
    required bool facingRight,
    double opacity = 1.0,
    double clock = 0,
    double phone = 0,
    bool airborne = false,
  }) {
    final img = image;
    if (img == null) return;

    final op = opacity.clamp(0.0, 1.0);
    final s = size.height / rows;
    final x0 = (size.width - cols * s) / 2;
    final walking = walkPhase > 0.01 && !airborne;

    double bob;
    double liftA = 0, liftB = 0, pA = 0, pB = 0, armLy = 0, armRy = 0;
    if (airborne) {
      bob = -0.6;
      liftA = 3.0;
      liftB = 3.0;
      pA = 1.0;
      pB = -1.0;
      armLy = -1.6;
      armRy = -1.6;
    } else if (walking) {
      final th = walkPhase * pi * 2 * 0.5;
      final sn = sin(th);
      final cs = cos(th);
      bob = -sn.abs() * 1.1;
      liftA = max(0.0, -sn) * 3.2;
      liftB = max(0.0, sn) * 3.2;
      pA = cs * 1.7;
      pB = -cs * 1.7;
      armLy = cs * 1.3;
      armRy = -cs * 1.3;
    } else {
      bob = sin(clock * 2.2) * 0.45;
    }

    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none
      ..color = Color.fromRGBO(255, 255, 255, op);

    void part(int c0, int r0, int c1, int r1, double dx, double dy) {
      canvas.drawImageRect(
        img,
        Rect.fromLTRB(
          c0.toDouble(),
          r0.toDouble(),
          c1.toDouble(),
          r1.toDouble(),
        ),
        Rect.fromLTWH(
          x0 + (c0 + dx) * s,
          (r0 + dy) * s,
          (c1 - c0) * s,
          (r1 - r0) * s,
        ),
        paint,
      );
    }

    void leg(int c0, int c1, double lift, double p) {
      const n = 7;
      const bh = 5;
      final total = (rows - legSrcTop).toDouble();
      final k = (total - lift) / total;
      for (int i = 0; i < n; i++) {
        final f = pow((i + 0.5) / n, 1.5).toDouble();
        final srcT = legSrcTop + i * bh;
        canvas.drawImageRect(
          img,
          Rect.fromLTRB(
            c0.toDouble(),
            srcT.toDouble(),
            c1.toDouble(),
            (srcT + bh).toDouble(),
          ),
          Rect.fromLTWH(
            x0 + (c0 + p * f) * s,
            (legSrcTop + i * bh * k) * s,
            (c1 - c0) * s,
            bh * k * s + (i < n - 1 ? 0.7 : 0.0),
          ),
          paint,
        );
      }
    }

    leg(0, legSplit, liftA, pA);
    leg(legSplit, cols, liftB, pB);

    part(0, armTop, armLeftEnd, legTop, 0, bob + armLy);
    part(armRightStart, armTop, cols, legTop, 0, bob + armRy);
    part(armLeftEnd, armCover, armRightStart, legTop, 0, bob);
    part(0, 0, cols, armCover, 0, bob);
  }
}