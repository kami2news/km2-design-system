import 'dart:math';
import 'package:flutter/widgets.dart';

/// KM2 の色。黒と、アプリごとの 1 色（field）だけで組む。
/// field は明るい色を広い面で使い、上の文字はいつも黒（onField）にする。操作は黒で示す。
/// deep と pale は同じ色相の濃いめと薄め。分類が 4 つ以上のときの塗り分けにだけ使う
class Km2Colors {
  const Km2Colors({required this.dark, required this.field, required this.deep, required this.pale, required this.surface, required this.sunken, required this.ink, required this.ink2, required this.line, required this.hair, required this.danger});
  final bool dark;
  final Color field, deep, pale, surface, sunken, ink, ink2, line, hair, danger;
  Color get onField => black;

  /// 黒で塗る予定の面。文字の黒より少し弱める
  Color get block => dark ? const Color(0xFFF0F0F0) : const Color(0xFF424242);
  static const black = Color(0xFF161616), white = Color(0xFFFFFFFF);

  static Km2Colors light(Km2Hue hue, [Km2Strength strength = Km2Strength.soft]) => Km2Colors(dark: false, field: hue.color(strength), deep: hue.deep, pale: hue.pale, surface: white, sunken: const Color(0xFFEBEBEB), ink: black, ink2: const Color(0xFF595959), line: const Color(0xFFBDBDBD), hair: const Color(0xFFE2E2E2), danger: const Color(0xFFC01425));
  static Km2Colors night(Km2Hue hue, [Km2Strength strength = Km2Strength.soft]) => Km2Colors(dark: true, field: hue.color(strength), deep: hue.deep, pale: hue.night, surface: const Color(0xFF1C1C1C), sunken: const Color(0xFF303030), ink: const Color(0xFFF5F5F5), ink2: const Color(0xFFB8B8B8), line: const Color(0xFF5E5E5E), hair: const Color(0xFF343434), danger: const Color(0xFFFF8F8F));

  /// 塗り方ごとの、面・文字・枠の色
  ({Color face, Color text, Color? border}) paint(Km2Fill f) => switch (f) {
    Km2Fill.field => (face: field, text: onField, border: null),
    Km2Fill.outline => (face: surface, text: ink, border: ink),
    Km2Fill.ink => (face: block, text: surface, border: null),
    Km2Fill.deep => (face: deep, text: white, border: null),
    Km2Fill.pale => (face: pale, text: ink, border: null),
  };
}

/// アプリの色。色相だけを選び、明るさと鮮やかさは決まりでそろえる（OKLCH）。
/// どの色・どの強さでも、黒い文字とのコントラストは 7 以上になる
enum Km2Hue {
  green('緑', .79, 155, 1), sky('空', .80, 235, 1), yellow('黄', .85, 92, 1.2), persimmon('柿', .79, 58, 1.1);
  const Km2Hue(this.label, this.lightness, this.hue, this.gain);
  final String label;
  final double lightness, hue;

  /// 黄や柿は、鮮やかさを同じだけ下げるとベージュに見えるので、少し残す
  final double gain;
  Color color([Km2Strength s = Km2Strength.soft]) => km2Oklch(lightness, s.chroma * gain, hue);

  /// 濃いめ（文字は白）・薄め（文字は黒）・ダークでの薄め（文字は白）
  Color get deep => km2Oklch(.45, .075 * gain, hue);
  Color get pale => km2Oklch(.925, .042 * gain, hue);
  Color get night => km2Oklch(.35, .045 * gain, hue);
}

/// 角の丸み。大きい部品ほど大きくする
abstract final class Km2Radius {
  static const tab = Radius.circular(8), control = Radius.circular(6), item = Radius.circular(4), mark = Radius.circular(3);
}

/// 色の強さ（鮮やかさ）。標準は弱
enum Km2Strength {
  soft('弱', .065), strong('強', .09);
  const Km2Strength(this.label, this.chroma);
  final String label;
  final double chroma;
}

/// 見た目の明るさ（0〜1）・鮮やかさ・色相（度）から色を作る
Color km2Oklch(double l, double c, double h) {
  final a = c * cos(h * pi / 180), b = c * sin(h * pi / 180);
  final x = pow(l + .3963377774 * a + .2158037573 * b, 3), y = pow(l - .1055613458 * a - .0638541728 * b, 3), z = pow(l - .0894841775 * a - 1.291485548 * b, 3);
  int out(double v) => ((v <= .0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - .055).clamp(0.0, 1.0) * 255).round();
  return Color.fromARGB(255, out(4.0767416621 * x - 3.3077115913 * y + .2309699292 * z), out(-1.2684380046 * x + 2.6097574011 * y - .3413193965 * z), out(-.0041960863 * x - .7034186147 * y + 1.707614701 * z));
}

/// 色と、指で押す画面かどうかを下に渡す
class Km2Theme extends InheritedWidget {
  const Km2Theme({super.key, required this.colors, required this.touch, this.phone = false, this.focus = false, required super.child});
  final Km2Colors colors;
  final bool touch;

  /// せまい画面（メニューが下に来る）かどうか
  final bool phone;

  /// 1 つの仕事に集中する画面（メニューを隠している）かどうか
  final bool focus;
  static Km2Theme of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Km2Theme>()!;
  @override
  bool updateShouldNotify(Km2Theme o) => o.colors.field != colors.field || o.colors.dark != colors.dark || o.touch != touch || o.phone != phone || o.focus != focus;
}

extension Km2Context on BuildContext {
  Km2Colors get km2 => Km2Theme.of(this).colors;
  bool get touch => Km2Theme.of(this).touch;
  bool get phone => Km2Theme.of(this).phone;

  /// Km2PageBar が色の面の上に来るかどうか（スマホと、集中する画面）
  bool get band => phone || Km2Theme.of(this).focus;

  /// 文字の拡大率（1〜2）。寸法を文字に合わせて広げるのに使う
  double get textScale => (MediaQuery.textScalerOf(this).scale(14) / 14).clamp(1.0, 2.0);
}

/// 文字は 12・14・20 の 3 つ。太さは 400 と 700 だけ
TextStyle km2Text(double size, Color color, {bool bold = false}) {
  const lh = {12: 17, 14: 20, 20: 28};
  return TextStyle(
    package: 'km2', fontFamily: 'KM2Gothic',
    fontFamilyFallback: const ['Hiragino Sans', 'Yu Gothic UI', 'Noto Sans JP'],
    fontSize: size, height: lh[size.toInt()]! / size, leadingDistribution: TextLeadingDistribution.even,
    fontWeight: bold ? FontWeight.w700 : FontWeight.w400, color: color, decoration: TextDecoration.none,
  );
}

/// 1 行の文字の幅（拡大率こみ）
double km2Width(BuildContext c, String s, double size, {bool bold = false}) {
  final p = TextPainter(
    text: TextSpan(text: s, style: km2Text(size, const Color(0xFF000000), bold: bold)),
    textDirection: TextDirection.ltr, textScaler: MediaQuery.textScalerOf(c), maxLines: 1,
  )..layout();
  final w = p.width;
  p.dispose();
  return w.ceilToDouble();
}

/// 1 行の文字
class T extends StatelessWidget {
  const T(this.s, this.size, {super.key, this.color, this.bold = false, this.lines = 1, this.align});
  final String s;
  final double size;
  final Color? color;
  final bool bold;
  final int? lines;
  final TextAlign? align;
  @override
  Widget build(BuildContext context) => Text(s, maxLines: lines, softWrap: lines != 1, textAlign: align,
      overflow: lines == null ? null : TextOverflow.ellipsis, style: km2Text(size, color ?? context.km2.ink, bold: bold));
}

/// 分類の塗り方。色相ではなく、明るさの違う 5 段で分ける（色の見え方が違っても、白黒で印刷しても分かる）。
/// 上から順に使う。3 つまでは色・白抜き・黒で足り、4 つめと 5 つめに濃いめと薄めを足す。6 つ以上には分けない。
/// 黒と濃いめは強いので、長い時間を占める分類には使わない
enum Km2Fill { field, outline, ink, deep, pale }

class Km2Category {
  const Km2Category(this.name, this.fill);
  final String name;
  final Km2Fill fill;
}
