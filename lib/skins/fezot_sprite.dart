import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Fezot — rasmdagi (UPG xudi) personajning aynan o'zi, piksel ma'lumot sifatida kod ichida.
class FezotSprite {
  static const int cols = 55;
  static const int rows = 104;

  // O'yindagi bo'yi / eni (kenglik rasm nisbatidan hisoblanadi)
  static const double heroH = 76;
  static const double heroW = heroH * cols / rows;

  // Animatsiya uchun qismlar (rasm piksellarida)
  static const int legTop = 72; // tana pastki chegarasi
  static const int legSrcTop = 69; // oyoq qismi tana tagidan boshlanadi (tirqish bo'lmasin)
  static const int legSplit = 25;
  static const int armTop = 36;
  static const int armCover = 38;
  static const int armLeftEnd = 13;
  static const int armRightStart = 40;
  // UPG yozuvi (chapga qaraganda teskari bo'lmasligi uchun)
  static const int txtL = 13, txtT = 48, txtR = 27, txtB = 54;

  static ui.Image? image;

  static const List<int> _palette = [
    0xFF676969, 0xFFF2F1F1, 0xFF1A1819, 0xFFD5A181, 0xFF040403, 0xFFC9C6C7, 0xFF9A6B58, 0xFF818282, 0xFFFAC59D, 0xFF222020, 0xFFAAA8AA, 0xFF4D5756, 0xFFD7D5D5, 0xFFC27259, 0xFF0D0C0B, 0xFF765143, 0xFFF9BC93, 0xFF56372D, 0xFFA74B3C, 0xFFDC8B6D, 0xFF979697, 0xFFB8896E, 0xFFB9B7B8, 0xFF292828, 0xFFE6E4E4, 0xFFEFAB86, 0xFF3E4142, 0xFFD54E4B
  ];

  static const List<String> _data = [
    '....................4444444444a........................',
    '................444444444444444222c....................',
    '...............24444222222222224444....................',
    '.............e42222222222222299992244m.................',
    '...........1ae422222222222222999922444n................',
    '..........q2e222222292222222222222nnn444...............',
    '.........e442222222992922229299n2nnnnn424..............',
    '.........e42222229999n92222999nnnn99nn9242.............',
    '........44n22222229999nn9992nn29nnn2229242.............',
    '........44n92222222229999n922nn999n2299949.............',
    '........4en999299222222999n929n229922292244............',
    '.......42299999992222222e22222222922e242244............',
    '......4422292299222ppd22fee2922222eeef42244............',
    '......44922222222e2pp8epjn9292992jfeggne244............',
    '......44222222222ejgggg88jjjl222hjfpg882444............',
    '......4422222222n2jggg888888888888888882444............',
    '......4422222222nnjggg888888888888888gg3e44............',
    '......44222222299np8888ggg888888888888gpe4.............',
    '......4422299nn996g888ee4gg888888888942pe4.............',
    '......4422299nnn9jggg82eeeee98888pnee29ne4.............',
    '......2422299nnngggggheee44eejgggje4h88ge4.............',
    '.......444449nnngggggpppg9dddjgggdd444gpe4.............',
    '.......4e222ennnggggggfh2444jjgggdde4eppe4.............',
    '......449ggp22nngggg8gf114448gg88d1e4488e4.............',
    '......44giigpeengggg8888g4488ggggd8g48882e2............',
    '......44gjdijge6ggggg88ggppgggggg8dgg888gee............',
    '......44pjjipp33ggggg8ggggggggggggdg888ggee............',
    '......44djdiig33ppggggg88g888dggggii8ggggee............',
    '......44dgpijp33ppggg88ggggggdfdd2higgg88ee............',
    '.......b44ppppl33pg8gggggggg3llll6l3gg888ee............',
    '.......1ee9ppnd333p88ggggg3l3l883g33lggg3ee............',
    '.........44444nd333gggggg33lhiiiiinllggg6ee............',
    '........c44nk44d3l33333gg33g38gpppf83gg44m.............',
    '.......240aaa44666lll338833ggg3ffggg333442.............',
    '.......240c1k2e44666l3lpp333g33333336leee4n............',
    '......5e451111a4e2666ll33ll3333333336644542............',
    '......44ammo1111m4e466666ff6l3f3f66f44411444...........',
    '......4455o11111110m444iffff66fffh4e45o1oo44...........',
    '......4454441111111144024f222222224411115c44...........',
    '......44mq4emm5111111mm44d44444444am111c4e42...........',
    '......eeemmmaaeen555111c5bdddddd4c111mae2544n..........',
    '.....44nn1111117m999e0c1o1166jdeo11a22k15cd44..........',
    '.....44cc11111111129205c112nn22ae2aa051110644e.........',
    '....45511c111111111cam777ae41oooe4aac111bbb03e2........',
    '...24m1111c11111111111115544m55maen1110bbbbo844........',
    '...eeo11111c1111111111111o4411111en11bbbb1111e4........',
    '...eeo1111151oo111111111114411111en10bbb11rr1e4........',
    '..e4c1111115coo11111111111441111144000bo171111ne9......',
    '..e4c11111115c111111111111441o111440001rik11115ee......',
    '.2e411111111aa11c1n5nn1onc4e1o11144b111r5711111ee......',
    '.2e4111111115a1n91229nnnqm4er111144117k11e1c111e4......',
    '.2e4111111114ean2192nnon7h44i1111a4k77111eec111e4......',
    '.4711111111147a1nnq0n11qnn44o1111oe77111oe05111144.....',
    'q4511111111544111e111111n144111117e71111oeec111o44.....',
    '44c11111c11m44111111111111e211111a4111111ee55c1144.....',
    '44c11111c5544m11111111111102111111011111oe0amc1144.....',
    '44c1111115m44m111111rrr111nq11111101111ooeeam11144.....',
    '44c11111ccm44mm1111rrr11111k11111111111ooeeac111e40....',
    '44c1111111144am11rrrr111111k11111111111ooe2c1111oe4....',
    '44c1111111144amorrrr111111111111111111oooeec111ooee....',
    '44cc111111144aarrii1110115111111111111oo5e45o111m4e....',
    '4ecc111111cc44iribooo0bbq55555ccccccc0o55e45cc1c5ee....',
    '.445c111111c44iicooobbbb11111c11111110055e47c0c55ee....',
    '.445cckkkkka44icco7qqqbb11111c1111111100744777k55ee....',
    '.44kmak11om44maccbbbqqq111111c11111111q0724mookk444....',
    '..4em5o1e14444a5qqbbn11111111c11111111o0744444ma447....',
    '..4emkc7e444447qqqbbc11111111c11111111caa444444m44.....',
    '..44eee2j88gg44bqqqq5cco11111c11111occc443pppdee44.....',
    '...e4ppp888ggp44n9q555cc1111o5ooooo55ck4epp888dp44.....',
    '...449gg8888d344525ammmmaaaaaammmmmaaak42pi8888g44.....',
    '...e49g88888i4e055cooooooooom1111ooccm54eef88ggd44.....',
    '...a422888ggi42000nccnnnnnnono1nnnc2222e44p8jd444......',
    '.....44jjddgg44444444444444444444444444444p8dd44.......',
    '.....924444449nn9922222299929e22222999224444e47........',
    '.......444442299nnnnnnnnnnn2n29n9n999nn2444444.........',
    '..........4222nnnnnnnnnnn2229222nnnnnnnn44.............',
    '.........24492nnnnnnnn9924444222nnnnnnnn44.............',
    '.........2449nnnnnnnnnnnn44422nnnnnnnnnn44.............',
    '.........2429nnnnnnnnnn9944422nnnnnnnnnn44.............',
    '.........2429nnnnnnnnnn9244422nnnnnnnnnn44.............',
    '.........2429nnnnnnnnnn24e4422nnnnnnnnnn44.............',
    '.........242nnnnnnnnnnn24.4422nnnnnnnnnn44.............',
    '.........4299nnnnnnnnnn24.4422nnnnnnnnnn44.............',
    '........44999nnnnnnnnnn44.4422nnnnnnnnnn44.............',
    '........4499nnnnnnnnn9944.44222nnnnnnnn244.............',
    '........449nn99999999944..44222nnnn9nnn444.............',
    '........449nnn9999nn9944...4422nnnnnnnn444.............',
    '........449nnnnnnnnnn244...4429nnnnnnnn444.............',
    '........4499nnnnnnn99244...4422nnn9nnnn444.............',
    '........4422222222n9944....4429n922222244e.............',
    '.......44929nnnnn229n44....e422229nnnnnnne4............',
    '.......4499nnnnnnn22944...444222nnnnnnnnn44............',
    '.......4492444449nnnne4...ee229nnn444444244............',
    '.......442444444ennn994...ee929nnn444444444............',
    '.......2444oo11ee49994e...e42222444o111o442............',
    '.......24ee55k1k444444e....e4444ee270c00e44n...........',
    '......4444c515mk1ce444.....e4224oooc7ao5a4444e.........',
    '.....1e4111110011aaa4e.....eeammc111775111144e2........',
    '....44111111111c11mm4e.....eekm55mo151111111cee........',
    '....e4e111111115m1574e.....eekkkkaomc1111111c4e........',
    '....e4e5mm55555mm7km4e.....ee55caaaa555mmammaee........',
    '....e4e51111111154444e.....e44444451111111115ee........',
    '....444444444444e4444c.....o4444444ee4442224444........',
    '......e444444444e2................444444444444.........',
  ];

  static Future<void> load() async {
    if (image != null) return;
    final bytes = Uint8List(cols * rows * 4);
    const abc = '0123456789abcdefghijklmnopqrstuvwxyz';
    for (int r = 0; r < rows; r++) {
      final line = _data[r];
      for (int c = 0; c < cols; c++) {
        final ch = line[c];
        if (ch == '.') continue;
        final col = _palette[abc.indexOf(ch)];
        final o = (r * cols + c) * 4;
        bytes[o] = (col >> 16) & 0xFF;
        bytes[o + 1] = (col >> 8) & 0xFF;
        bytes[o + 2] = col & 0xFF;
        bytes[o + 3] = 0xFF;
      }
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(bytes, cols, rows, ui.PixelFormat.rgba8888, (ui.Image im) => done.complete(im));
    image = await done.future;
  }

  /// Fezotni [size] ichiga (bo'yiga moslab, o'rtada) chizadi.
  /// walkPhase > 0 bo'lsa yuradi, [airborne] bo'lsa sakrash holatida,
  /// aks holda nafas oladi va ko'z qisadi. [phone] 0..1 — telefon ko'rish animatsiyasi.
  static void paint(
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
      // sakrash: oyoqlar tizzadan bukilgan, qo'llar yuqoriga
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
      bob = -sn.abs() * 1.1; // qadam o'rtasida tana ko'tariladi
      liftA = max(0.0, -sn) * 3.2; // oyoq ko'tarilganda tizza bukiladi
      liftB = max(0.0, sn) * 3.2;
      pA = cs * 1.7; // oyoq oldinga-orqaga
      pB = -cs * 1.7;
      armLy = cs * 1.3; // qo'llar oyoqqa teskari tebranadi
      armRy = -cs * 1.3;
    } else {
      bob = sin(clock * 2.2) * 0.45; // nafas olish
    }

    // XIRALIKNI TUZATISH: FilterQuality.none
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none
      ..color = Color.fromRGBO(255, 255, 255, op);

    void part(int c0, int r0, int c1, int r1, double dx, double dy) {
      canvas.drawImageRect(
        img,
        Rect.fromLTRB(c0.toDouble(), r0.toDouble(), c1.toDouble(), r1.toDouble()),
        Rect.fromLTWH(x0 + (c0 + dx) * s, (r0 + dy) * s, (c1 - c0) * s, (r1 - r0) * s),
        paint,
      );
    }

    void cell(double c, double r, double w, double h, Color col) {
      canvas.drawRect(
        Rect.fromLTWH(x0 + c * s, (r + bob) * s, w * s, h * s),
        Paint()
          ..isAntiAlias = false
          ..color = col.withValues(alpha: col.a * op),
      );
    }

    // 1) oyoqlar: gorizontal bo'laklarga bo'linib, pastga qarab siljiydi (tizza bukilgandek)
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
          Rect.fromLTRB(c0.toDouble(), srcT.toDouble(), c1.toDouble(), (srcT + bh).toDouble()),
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

    // 2) qo'llar, tana o'rtasi, bosh
    part(0, armTop, armLeftEnd, legTop, 0, bob + armLy);
    part(armRightStart, armTop, cols, legTop, 0, bob + armRy);
    part(armLeftEnd, armCover, armRightStart, legTop, 0, bob);
    part(0, 0, cols, armCover, 0, bob);

    // 3) ko'z qisish (turgan paytda)
    if (!walking && !airborne && (clock % 3.6) > 3.45) {
      const skinC = Color(0xFFF9BC93);
      const dark = Color(0xFF1A1819);
      cell(23, 21, 5, 4, skinC);
      cell(24, 24, 4, 1, dark);
      cell(34, 21, 5, 4, skinC);
      cell(35, 24, 3, 1, dark);
    }

    // 4) telefon ko'rish
    if (phone > 0.01 && !walking && !airborne) {
      final e = phone * phone * (3 - 2 * phone);
      final py = 56.0 + (1 - e) * 9;
      cell(8, py, 7, 10, const Color(0xFF18181C));
      final glow = 0.5 + 0.5 * sin(clock * 6);
      cell(9, py + 1, 5, 8, Color.lerp(const Color(0xFF7DD3FC), const Color(0xFFE0F2FE), glow)!);
      for (int i = 0; i < 3; i++) {
        final y = py + 1.4 + ((clock * 3 + i * 2.6) % 7.0);
        if (y <= py + 7.9) cell(9.6, y, 3.8, 0.9, Colors.white);
      }
      // barmoqlar telefonni ushlab turadi
      part(3, 66, 14, 73, 0, bob + armLy);
    }

    // 5) chapga qaraganda UPG yozuvi teskari bo'lib qolmasin
    if (!facingRight) {
      final dst = Rect.fromLTWH(
        x0 + txtL * s,
        (txtT + bob) * s,
        (txtR - txtL) * s,
        (txtB - txtT) * s,
      );
      canvas.save();
      canvas.translate(dst.center.dx, dst.center.dy);
      canvas.scale(-1, 1);
      canvas.drawImageRect(
        img,
        Rect.fromLTRB(txtL.toDouble(), txtT.toDouble(), txtR.toDouble(), txtB.toDouble()),
        Rect.fromCenter(center: Offset.zero, width: dst.width, height: dst.height),
        paint,
      );
      canvas.restore();
    }
  }
}