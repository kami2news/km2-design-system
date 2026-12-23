import 'package:flutter/widgets.dart';

/// KM2 の色。紺（brand）は「いまの位置と次の一歩」だけに使う。
class Km2Colors {
  const Km2Colors({
    required this.dark, required this.surface, required this.subtle, required this.sunken,
    required this.ink, required this.ink2, required this.line, required this.hair, required this.strong,
    required this.brand, required this.on, required this.tint, required this.brandInk, required this.brandStroke,
    required this.danger, required this.dangerInk, required this.warn, required this.mix,
  });
  final bool dark;
  final Color surface, subtle, sunken, ink, ink2, line, hair, strong;
  final Color brand, on, tint, brandInk, brandStroke, danger, dangerInk, warn;

  /// 分類の色を地に混ぜる割合
  final double mix;

  static const light = Km2Colors(
    dark: false, surface: Color(0xFFFFFFFF), subtle: Color(0xFFFAFAFA), sunken: Color(0xFFF0F0F0),
    ink: Color(0xFF242424), ink2: Color(0xFF616161), line: Color(0xFFD1D1D1), hair: Color(0xFFECECEC), strong: Color(0xFF616161),
    brand: Color(0xFF10218B), on: Color(0xFFFFFFFF), tint: Color(0xFFECEFFC), brandInk: Color(0xFF10218B), brandStroke: Color(0xFF10218B),
    danger: Color(0xFFB10E1C), dangerInk: Color(0xFFB10E1C), warn: Color(0xFFBC4B09), mix: .14,
  );
  static const night = Km2Colors(
    dark: true, surface: Color(0xFF292929), subtle: Color(0xFF1F1F1F), sunken: Color(0xFF1C1C1C),
    ink: Color(0xFFFFFFFF), ink2: Color(0xFFADADAD), line: Color(0xFF666666), hair: Color(0xFF3A3A3A), strong: Color(0xFFD6D6D6),
    brand: Color(0xFF3A4FD1), on: Color(0xFFFFFFFF), tint: Color(0xFF333543), brandInk: Color(0xFF99A6FF), brandStroke: Color(0xFF7A8CF5),
    danger: Color(0xFFC50F1F), dangerInk: Color(0xFFE37D80), warn: Color(0xFFFAA06B), mix: .20,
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

/// 文字は 12・14・16・20・28・56。太さは 400 と 700 だけ
TextStyle km2Text(double size, Color color, {bool bold = false}) {
  const lh = {12: 18, 14: 20, 16: 24, 20: 28, 28: 36, 56: 64};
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

enum Km2Pattern { solid, vertical, horizontal, cross, grid }

/// 分類。色だけに頼らず、模様でも分ける
class Km2Category {
  const Km2Category(this.name, this.color, this.pattern);
  final String name;
  final Color color;
  final Km2Pattern pattern;
  static const study = Km2Category('授業', Color(0xFF038387), Km2Pattern.vertical);
  static const work = Km2Category('バイト', Color(0xFFF7630C), Km2Pattern.cross);
  static const other = Km2Category('そのほか', Color(0xFF5C2E91), Km2Pattern.grid);
  static const food = Km2Category('食費', Color(0xFFEAA300), Km2Pattern.solid);
  static const daily = Km2Category('日用品', Color(0xFF038387), Km2Pattern.vertical);
  static const social = Km2Category('交際', Color(0xFF5C2E91), Km2Pattern.grid);
  static const traffic = Km2Category('交通', Color(0xFF0F6CBD), Km2Pattern.horizontal);
  Color fill(Km2Colors c) => Color.lerp(c.surface, color, c.mix)!;
}

class Km2PatternPainter extends CustomPainter {
  const Km2PatternPainter(this.pattern, this.color, {this.unit = 2, this.border = false});
  final Km2Pattern pattern;
  final Color color;
  final double unit;
  final bool border;
  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.save();
    canvas.clipRect(r);
    final f = Paint()..color = color;
    switch (pattern) {
      case Km2Pattern.solid:
        canvas.drawRect(r, f);
      case Km2Pattern.vertical:
        for (var x = 0.0; x < s.width; x += unit * 2) { canvas.drawRect(Rect.fromLTWH(x, 0, unit, s.height), f); }
      case Km2Pattern.horizontal:
        for (var y = 0.0; y < s.height; y += unit * 2) { canvas.drawRect(Rect.fromLTWH(0, y, s.width, unit), f); }
      case Km2Pattern.grid:
        final g = Paint()..color = color..strokeWidth = unit * .5;
        for (var x = 0.0; x <= s.width; x += unit * 2) { canvas.drawLine(Offset(x, 0), Offset(x, s.height), g); }
        for (var y = 0.0; y <= s.height; y += unit * 2) { canvas.drawLine(Offset(0, y), Offset(s.width, y), g); }
      case Km2Pattern.cross:
        final g = Paint()..color = color..strokeWidth = 1.4;
        for (var d = -s.height; d < s.width + s.height; d += 5.6) {
          canvas.drawLine(Offset(d, 0), Offset(d + s.height, s.height), g);
          canvas.drawLine(Offset(d + s.height, 0), Offset(d, s.height), g);
        }
    }
    canvas.restore();
    if (border) { canvas.drawRect(r.deflate(.5), Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1); }
  }
  @override
  bool shouldRepaint(Km2PatternPainter o) => o.pattern != pattern || o.color != color || o.unit != unit;
}
