import 'package:flutter/widgets.dart';

/// KM2 の色。黒と、アプリごとの 1 色（field）だけで組む。
/// field は明るい色を広い面で使い、上の文字はいつも黒（onField）にする。操作は黒で示す
class Km2Colors {
  const Km2Colors({required this.dark, required this.field, required this.surface, required this.sunken, required this.ink, required this.ink2, required this.line, required this.hair, required this.danger});
  final bool dark;
  final Color field, surface, sunken, ink, ink2, line, hair, danger;
  Color get onField => black;
  static const black = Color(0xFF161616), white = Color(0xFFFFFFFF);

  static Km2Colors light(Color field) => Km2Colors(dark: false, field: field, surface: white, sunken: const Color(0xFFEBEBEB), ink: black, ink2: const Color(0xFF595959), line: const Color(0xFFBDBDBD), hair: const Color(0xFFE2E2E2), danger: const Color(0xFFC01425));
  static Km2Colors night(Color field) => Km2Colors(dark: true, field: field, surface: const Color(0xFF1C1C1C), sunken: const Color(0xFF303030), ink: const Color(0xFFF5F5F5), ink2: const Color(0xFFB8B8B8), line: const Color(0xFF5E5E5E), hair: const Color(0xFF343434), danger: const Color(0xFFFF8F8F));
}

/// アプリの色。どれも黒い文字で 7 以上のコントラストになる明るさにそろえてある
enum Km2Hue {
  yellow('黄', Color(0xFFFFCB00)), green('緑', Color(0xFF35BF6B)), sky('空', Color(0xFF4FB6F2)), red('朱', Color(0xFFFF7B4F));
  const Km2Hue(this.label, this.color);
  final String label;
  final Color color;
}

/// 色と、指で押す画面かどうかを下に渡す
class Km2Theme extends InheritedWidget {
  const Km2Theme({super.key, required this.colors, required this.touch, required super.child});
  final Km2Colors colors;
  final bool touch;
  static Km2Theme of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Km2Theme>()!;
  @override
  bool updateShouldNotify(Km2Theme o) => o.colors.field != colors.field || o.colors.dark != colors.dark || o.touch != touch;
}

extension Km2Context on BuildContext {
  Km2Colors get km2 => Km2Theme.of(this).colors;
  bool get touch => Km2Theme.of(this).touch;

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

/// 分類の塗り方。色相ではなく、色・黒・白抜きで分ける（色の見え方が違っても分かる）。
/// 黒は強いので、長い時間を占める分類には使わない
enum Km2Fill { field, ink, outline }

class Km2Category {
  const Km2Category(this.name, this.fill);
  final String name;
  final Km2Fill fill;
  static const study = Km2Category('授業', Km2Fill.field);
  static const work = Km2Category('バイト', Km2Fill.outline);
  static const other = Km2Category('そのほか', Km2Fill.ink);
}
