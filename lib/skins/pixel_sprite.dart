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
    const abc =
        '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';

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

    image = await decodeSharp(bytes, cols, rows);
  }

  /// Rasm shu marta kattalashtirib saqlanadi (manba koordinatalari ham).
  static const int up = 2;

  /// Scale2x: zinapoyasimon chetlarni tekislab, xiralashtirmasdan
  /// ikki barobar tiniqroq rasm yasaydi.
  static Future<ui.Image> decodeSharp(Uint8List src, int w, int h) {
    final s = src.buffer.asUint32List();
    final d = Uint32List(w * h * 4);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final p = s[y * w + x];
        final a = y > 0 ? s[(y - 1) * w + x] : p; // tepa
        final b = x < w - 1 ? s[y * w + x + 1] : p; // o'ng
        final c = x > 0 ? s[y * w + x - 1] : p; // chap
        final e = y < h - 1 ? s[(y + 1) * w + x] : p; // past
        final o = y * 2 * w * 2 + x * 2;
        d[o] = (c == a && c != e && a != b) ? a : p;
        d[o + 1] = (a == b && a != c && b != e) ? b : p;
        d[o + w * 2] = (e == c && e != b && c != a) ? c : p;
        d[o + w * 2 + 1] = (b == e && b != a && e != c) ? e : p;
      }
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      d.buffer.asUint8List(),
      w * up,
      h * up,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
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

    final k = rows / 105; // katta spritelarda qadam ham mos kattalashadi
    bob *= k;
    liftA *= k;
    liftB *= k;
    pA *= k;
    pB *= k;
    armLy *= k;
    armRy *= k;

    final paint = Paint()
      ..isAntiAlias = false
      // kichik chizilganda (o'yin ichida) silliq kichraytiriladi
      ..filterQuality = size.height < rows ? FilterQuality.medium : FilterQuality.none
      ..color = Color.fromRGBO(255, 255, 255, op);

    void part(int c0, int r0, int c1, int r1, double dx, double dy) {
      if (c1 <= c0 || r1 <= r0) return;
      canvas.drawImageRect(
        img,
        Rect.fromLTRB(
          c0 * up.toDouble(),
          r0 * up.toDouble(),
          c1 * up.toDouble(),
          r1 * up.toDouble(),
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
      final bh = (rows - legSrcTop) / n;
      final total = (rows - legSrcTop).toDouble();
      final squash = (total - lift) / total;
      for (int i = 0; i < n; i++) {
        final f = pow((i + 0.5) / n, 1.5).toDouble();
        final srcT = legSrcTop + i * bh;
        canvas.drawImageRect(
          img,
          Rect.fromLTRB(
            c0 * up.toDouble(),
            srcT * up,
            c1 * up.toDouble(),
            (srcT + bh) * up,
          ),
          Rect.fromLTWH(
            x0 + (c0 + p * f) * s,
            (legSrcTop + i * bh * squash) * s,
            (c1 - c0) * s,
            bh * squash * s + (i < n - 1 ? 0.7 : 0.0),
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