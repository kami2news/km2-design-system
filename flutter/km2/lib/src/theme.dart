import 'package:flutter/widgets.dart';

/// KM2 の色。紺（brand）は「いまの位置と次の一歩」だけに使う。
class Km2Colors {
  const Km2Colors({
    required this.dark, required this.surface, required this.subtle, required this.sunken,
    required this.ink, required this.ink2, required this.line, required this.hair, required this.strong,
    required this.brand, required this.on, required this.tint, required this.brandInk, required this.brandStroke,
    required this.danger, required this.dangerInk,
  });
  final bool dark;
  final Color surface, subtle, sunken, ink, ink2, line, hair, strong;
  final Color brand, on, tint, brandInk, brandStroke, danger, dangerInk;

  static const light = Km2Colors(
    dark: false, surface: Color(0xFFFFFFFF), subtle: Color(0xFFFAFAFA), sunken: Color(0xFFF0F0F0),
    ink: Color(0xFF242424), ink2: Color(0xFF616161), line: Color(0xFFD1D1D1), hair: Color(0xFFECECEC), strong: Color(0xFF616161),
    brand: Color(0xFF10218B), on: Color(0xFFFFFFFF), tint: Color(0xFFECEFFC), brandInk: Color(0xFF10218B), brandStroke: Color(0xFF10218B),
    danger: Color(0xFFB10E1C), dangerInk: Color(0xFFB10E1C),
  );
  static const night = Km2Colors(
    dark: true, surface: Color(0xFF292929), subtle: Color(0xFF1F1F1F), sunken: Color(0xFF1C1C1C),
    ink: Color(0xFFFFFFFF), ink2: Color(0xFFADADAD), line: Color(0xFF666666), hair: Color(0xFF3A3A3A), strong: Color(0xFFD6D6D6),
    brand: Color(0xFF3A4FD1), on: Color(0xFFFFFFFF), tint: Color(0xFF333543), brandInk: Color(0xFF99A6FF), brandStroke: Color(0xFF7A8CF5),
    danger: Color(0xFFC50F1F), dangerInk: Color(0xFFE37D80),
  );
}

/// 色と、指で押す画面かどうかを下に渡す
class Km2Theme extends InheritedWidget {
  const Km2Theme({super.key, required this.colors, required this.touch, required super.child});
  final Km2Colors colors;
  final bool touch;
  static Km2Theme of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Km2Theme>()!;
  @override
  bool updateShouldNotify(Km2Theme o) => o.colors != colors || o.touch != touch;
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

/// 予定の分類。色は面ごと塗る（白い文字で 4.5 以上のコントラスト）
class Km2Category {
  const Km2Category(this.name, this.color);
  final String name;
  final Color color;
  static const study = Km2Category('授業', Color(0xFF2A5F96));
  static const work = Km2Category('バイト', Color(0xFF356B4C));
  static const other = Km2Category('そのほか', Color(0xFF6B5876));
}
