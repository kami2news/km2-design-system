import 'dart:math';
import 'package:flutter/widgets.dart';

/// KM2 の色。アプリごとの 1 色を、深くくすんだ色で使う。明るい色（パステル）は使わない。
/// field は帯、accent は主な操作と選んでいるもの、tint は薄い面。線は灰色で、黒い枠は使わない
class Km2Colors {
  const Km2Colors({required this.dark, required this.field, required this.accent, required this.onAccent, required this.deep, required this.onDeep, required this.tint, required this.tintEdge, required this.pale, required this.surface, required this.sunken, required this.block, required this.ink, required this.ink2, required this.edge, required this.line, required this.hair, required this.danger});
  final bool dark;
  final Color field, accent, onAccent, deep, onDeep, tint, tintEdge, pale, surface, sunken, block, ink, ink2, danger;

  /// 線は 3 段。edge は押せるものの枠と大きな区切り（地とのコントラスト 3 以上）、line は列の区切り、hair は行の線
  final Color edge, line, hair;

  /// 帯の上の文字は、いつも白
  Color get onField => white;
  static const black = Color(0xFF161616), white = Color(0xFFFFFFFF);

  static Km2Colors light(Km2Hue hue, [Km2Strength strength = Km2Strength.soft]) {
    final f = hue.color(strength);
    return Km2Colors(dark: false, field: f, accent: f, onAccent: white, deep: f, onDeep: white, tint: hue.at(.87, .034), tintEdge: hue.at(.62, .065), pale: hue.at(.945, .02),
      surface: white, sunken: const Color(0xFFEDEDED), block: const Color(0xFF424242), ink: black, ink2: const Color(0xFF595959), edge: const Color(0xFF858585), line: const Color(0xFFC6C6C6), hair: const Color(0xFFE4E4E4), danger: const Color(0xFFB3121F));
  }

  /// ダークでは明暗を入れ替える。操作と「濃いめ」は、暗い地で目立つ明るい色にする
  static Km2Colors night(Km2Hue hue, [Km2Strength strength = Km2Strength.soft]) {
    final a = hue.at(.72, strength.chroma);
    return Km2Colors(dark: true, field: hue.color(strength), accent: a, onAccent: black, deep: a, onDeep: black, tint: hue.at(.42, .05), tintEdge: hue.at(.62, .065), pale: hue.at(.30, .03),
      surface: const Color(0xFF1C1C1C), sunken: const Color(0xFF303030), block: const Color(0xFFF0F0F0), ink: const Color(0xFFF5F5F5), ink2: const Color(0xFFB8B8B8), edge: const Color(0xFF8A8A8A), line: const Color(0xFF555555), hair: const Color(0xFF343434), danger: const Color(0xFFFF8F8F));
  }

  /// 白の代わりに少し暗い面を使うとき（まぶしさを抑える設定など）
  Km2Colors onSurface(Color surface, {Color? sunken, Color? edge, Color? line, Color? hair}) => Km2Colors(dark: dark, field: field, accent: accent, onAccent: onAccent, deep: deep, onDeep: onDeep, tint: tint, tintEdge: tintEdge, pale: pale,
    surface: surface, sunken: sunken ?? this.sunken, block: block, ink: ink, ink2: ink2, edge: edge ?? this.edge, line: line ?? this.line, hair: hair ?? this.hair, danger: danger);

  /// 塗り方ごとの、面・文字・枠の色
  ({Color face, Color text, Color? border}) paint(Km2Fill f) => switch (f) {
    Km2Fill.field => (face: tint, text: ink, border: tintEdge),
    Km2Fill.outline => (face: surface, text: ink, border: edge),
    Km2Fill.ink => (face: block, text: surface, border: null),
    Km2Fill.deep => (face: deep, text: onDeep, border: null),
    Km2Fill.pale => (face: pale, text: ink, border: tintEdge),
  };
}

/// アプリの色。色相だけを選び、明るさと鮮やかさは決まりでそろえる（OKLCH）。
/// どの色・どの強さでも、白い文字とのコントラストは 5.5 以上になる
enum Km2Hue {
  green('緑', .44, 155, 1), blue('青', .44, 235, 1), mustard('からし', .50, 92, 1.2), brown('茶', .44, 58, 1.1);
  const Km2Hue(this.label, this.lightness, this.hue, this.gain);
  final String label;
  final double lightness, hue;

  /// からしと茶は、鮮やかさを同じだけ下げると灰色に見えるので、少し残す
  final double gain;
  Color color([Km2Strength s = Km2Strength.soft]) => km2Oklch(lightness, s.chroma * gain, hue);
  Color at(double lightness, double chroma) => km2Oklch(lightness, chroma * gain, hue);
}

/// 角の丸み。角は立てて、当たりをわずかに取るだけにする。大きい部品ほど少し大きい
abstract final class Km2Radius {
  static const tab = Radius.circular(3), control = Radius.circular(2), item = Radius.circular(1), mark = Radius.circular(1);
}

/// 色の強さ（鮮やかさ）。標準は弱
enum Km2Strength {
  soft('弱', .06), strong('強', .085);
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

/// 本人が選んだ色（カレンダーの色など）を、KM2 の明るさと鮮やかさに寄せたもの。
/// 分類の数や色をアプリが決められないときだけ使う。色相は変えず、もとの明るさの違いも少し残す
class Km2Tone {
  const Km2Tone._(this.face, this.edge, this.solid);

  /// 薄い面・その枠・見本や記号に使う濃い色
  final Color face, edge, solid;

  factory Km2Tone.of(Color c, {bool dark = false}) {
    final (l, ch, h) = km2ToOklch(c);
    final d = (l - .55) * .35, k = ch < .03 ? 0.0 : (ch / .15).clamp(.7, 1.1);
    return dark
        ? Km2Tone._(km2Oklch(.40 + d * .4, .05 * k, h), km2Oklch(.62 + d * .4, .085 * k, h), km2Oklch(.72 + d * .5, .095 * k, h))
        : Km2Tone._(km2Oklch(.86 + d * .25, .027 * k, h), km2Oklch(.60 + d * .5, .075 * k, h), km2Oklch(.47 + d, .085 * k, h));
  }
}

/// 色から、見た目の明るさ・鮮やかさ・色相（度）を求める
(double, double, double) km2ToOklch(Color c) {
  double lin(double v) => v <= .04045 ? v / 12.92 : pow((v + .055) / 1.055, 2.4).toDouble();
  final r = lin(c.r), g = lin(c.g), b = lin(c.b);
  final l = pow(.4122214708 * r + .5363325363 * g + .0514459929 * b, 1 / 3), m = pow(.2119034982 * r + .6806995451 * g + .1073969566 * b, 1 / 3), s = pow(.0883024619 * r + .2817188376 * g + .6299787005 * b, 1 / 3);
  final a = 1.9779984951 * l - 2.428592205 * m + .4505937099 * s, bb = .0259040371 * l + .7827717662 * m - .808675766 * s;
  return (.2104542553 * l + .793617785 * m - .0040720468 * s, sqrt(a * a + bb * bb), atan2(bb, a) * 180 / pi);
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
  bool updateShouldNotify(Km2Theme o) => o.colors.field != colors.field || o.colors.dark != colors.dark || o.colors.surface != colors.surface || o.touch != touch || o.phone != phone || o.focus != focus;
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

/// 書体の名前。Material の ThemeData などに渡すとき
const km2Family = 'packages/km2/KM2Gothic';
const km2Fallback = ['Hiragino Sans', 'Yu Gothic UI', 'Noto Sans JP'];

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
/// 上から順に使う。色（薄い面と枠）・白抜き・黒で足り、4 つめと 5 つめに濃いめと薄めを足す。6 つ以上には分けない。
/// 黒と濃いめは強いので、長い時間を占める分類には使わない
enum Km2Fill { field, outline, ink, deep, pale }

class Km2Category {
  const Km2Category(this.name, this.fill);
  final String name;
  final Km2Fill fill;
}
