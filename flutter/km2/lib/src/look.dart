import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 色。紺（acc）で塗るのは「次に押す所」だけ。選んでいるもの・数・いまの行き先は、線と淡い色（tint）で示す
@immutable
class Km2Colors {
  const Km2Colors({required this.bg, required this.side, required this.card, required this.soft, required this.line, required this.ln, required this.ink, required this.ink2, required this.acc, required this.on, required this.tint, required this.mid, required this.red, required this.redText, required this.ok, this.dark = false});
  final Color bg, side, card, soft, line, ln, ink, ink2, acc, on, tint, mid, red, redText, ok;
  final bool dark;
  static const light = Km2Colors(bg: Color(0xFFFFFFFF), side: Color(0xFFFAFAFB), card: Color(0xFFFFFFFF), soft: Color(0xFFF3F4F6), line: Color(0xFFE2E4E8), ln: Color(0xFF868B95), ink: Color(0xFF1F2126), ink2: Color(0xFF5A5E66), acc: Color(0xFF10218B), on: Color(0xFFFFFFFF), tint: Color(0xFFE9EDFB), mid: Color(0xFF7782BE), red: Color(0xFFA8121E), redText: Color(0xFFA8121E), ok: Color(0xFF1B7A43));
  static const night = Km2Colors(bg: Color(0xFF1C1D20), side: Color(0xFF212226), card: Color(0xFF26282C), soft: Color(0xFF2C2E33), line: Color(0xFF393C43), ln: Color(0xFF858A94), ink: Color(0xFFF1F2F4), ink2: Color(0xFFB0B4BC), acc: Color(0xFFB7C0FF), on: Color(0xFF12163A), tint: Color(0xFF2B3157), mid: Color(0xFF7F8BD0), red: Color(0xFFB3202B), redText: Color(0xFFFFA3A3), ok: Color(0xFF7FD6A2), dark: true);
}

/// いまの画面で使う、色と寸法。幅は文字の拡大を割り引いて数える（大きい字では、早めにスマホの形へ移る）
@immutable
class Km2Look {
  const Km2Look({required this.c, required this.w, required this.height, this.s = 1, this.touch = false, this.big = false, this.calm = false});
  final Km2Colors c;
  final double w, height;

  /// 端末の文字の拡大
  final double s;
  final bool touch, big;

  /// 動きを減らす設定
  final bool calm;
  bool get low => w / s <= 900;
  bool get wide => w / s >= 1160;
  bool get tight => w / s <= 1180;

  /// 本文の大きさ。ほかの字は、これの何倍かで決める
  double get fs => low ? (big ? 19 : 16) : (big ? 18 : 15);

  /// 押すものの高さ
  double get h { final x = touch ? (big ? 48.0 : 44.0) : (big ? 40.0 : 34.0), t = fs * 1.5 * s + 8; return x > t ? x : t; }

  /// 次に押す所の高さ
  double get go { final x = low ? 48.0 : 44.0, t = fs * 1.5 * s + 14; return x > t ? x : t; }
  double get sideW => (big ? 380 : (tight ? 300 : 320)) * s;
  double get listW => (big ? 400 : 360) * s;

  /// 主役の左右の余白。どの型も同じにして、左端を 1 本にそろえる
  double get mx => low ? 16 : 28;
  double get sx => low ? 16 : 20;
  double get bar { final x = low ? 60.0 : 48.0, t = low ? 20 + 32 * s : fs * 1.5 * s + 16; return x > t ? x : t; }

  /// 文字 1 行の高さ（拡大を含む）。描くときに画素へ丸められるので、切り上げる
  double line(double em, [double lh = 1.5]) => (fs * em * lh * s).ceilToDouble();
  TextStyle text(double em, {bool b = false, Color? color, double lh = 1.5, bool palt = false}) => TextStyle(
        fontFamily: 'KM2Sans', package: 'km2', fontSize: fs * em, height: lh, leadingDistribution: TextLeadingDistribution.even, color: color ?? c.ink, fontWeight: b ? FontWeight.w600 : FontWeight.w400, decoration: TextDecoration.none, letterSpacing: 0,
        fontFeatures: [const FontFeature.tabularFigures(), if (palt) const FontFeature('palt')]);

  /// 字の幅を測る（列の幅や、1 行に収まるかを決めるため）
  double measure(String t, double em, {bool b = false}) => _widths.putIfAbsent((t, fs * em * s, b), () {
        final p = TextPainter(text: TextSpan(text: t, style: text(em, b: b)), textDirection: TextDirection.ltr, textScaler: TextScaler.linear(s), maxLines: 1)..layout();
        final w = p.width;
        p.dispose();
        if (_widths.length > 4000) _widths.clear();
        return w;
      });
  static final Map<(String, double, bool), double> _widths = {};
  @override
  bool operator ==(Object o) => o is Km2Look && o.c == c && o.w == w && o.height == height && o.s == s && o.touch == touch && o.big == big && o.calm == calm;
  @override
  int get hashCode => Object.hash(c, w, height, s, touch, big, calm);
}

class Km2Scope extends InheritedWidget {
  const Km2Scope({super.key, required this.look, required super.child});
  final Km2Look look;
  @override
  bool updateShouldNotify(Km2Scope o) => o.look != look;
}

extension Km2Context on BuildContext {
  Km2Look get km2 => dependOnInheritedWidgetOfExactType<Km2Scope>()!.look;
}

/// 画面の広さと端末の設定から、色と寸法を決めて下へ渡す
class Km2Theme extends StatelessWidget {
  const Km2Theme({super.key, this.dark, this.big = false, this.touch, required this.child});

  /// null なら、端末の設定に合わせる
  final bool? dark, touch;
  final bool big;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final m = MediaQuery.of(context), night = dark ?? m.platformBrightness == Brightness.dark;
    final finger = touch ?? (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
    return LayoutBuilder(builder: (context, b) => Km2Scope(
      look: Km2Look(c: night ? Km2Colors.night : Km2Colors.light, w: b.maxWidth, height: b.maxHeight, s: m.textScaler.scale(16) / 16, touch: finger, big: big, calm: m.disableAnimations),
      child: child));
  }
}

/// 文字。大きさは本文の何倍か（em）で書く
class T extends StatelessWidget {
  const T(this.text, {super.key, this.em = 1, this.b = false, this.color, this.lines = 1, this.align, this.lh = 1.5, this.palt = false, this.strike = false});
  final String text;
  final double em, lh;
  final bool b, palt, strike;
  final Color? color;

  /// null なら何行でも
  final int? lines;
  final TextAlign? align;
  @override
  Widget build(BuildContext context) {
    final st = context.km2.text(em, b: b, color: color, lh: lh, palt: palt);
    return Text(text, style: strike ? st.copyWith(decoration: TextDecoration.lineThrough) : st, maxLines: lines, overflow: lines == null ? TextOverflow.clip : TextOverflow.ellipsis, textAlign: align, softWrap: lines != 1);
  }
}

/// 短い文。言葉のとちゅうで折り返さないよう、切れ目（、。とひらがなの終わり）で行を分ける
class Km2Phrase extends StatelessWidget {
  const Km2Phrase(this.text, {super.key, this.em = 1, this.b = false, this.color, this.lh = 1.5});
  final String text;
  final double em, lh;
  final bool b;
  final Color? color;
  static final _cut = RegExp(r'(?<=[、。）」？　])(?![、。）」？])|(?<=[はがをにでとものへやたてる])(?=[一-龠ァ-ヶ「（0-9A-Za-z])');

  /// 幅に収まるように分けた行
  static List<String> split(String t, double room, double Function(String t) width) {
    final out = <String>[];
    for (final p in t.split('\n')) {
      var line = '';
      for (final w in p.split(_cut)) { if (line.isNotEmpty && width(line + w.trimRight()) > room) { out.add(line); line = w; } else { line += w; } }
      out.add(line);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final k = context.km2;
    return LayoutBuilder(builder: (context, x) => Text(split(text, x.maxWidth, (t) => k.measure(t, em, b: b)).join('\n'), semanticsLabel: text, style: k.text(em, b: b, color: color, lh: lh)));
  }
}

/// 状態の言葉。数だけを大きくする（単位の前に空白を置く決まりなので、数を拾える）。変わった数は短く色づける
class Km2Big extends StatelessWidget {
  const Km2Big(this.text, {super.key, this.em = 1.8, this.place = ''});
  final String text, place;
  final double em;
  @override
  Widget build(BuildContext context) {
    final k = context.km2;
    return LayoutBuilder(builder: (context, b) {
      // 数と単位が 2 行に分かれないよう、入らないときは少し小さくする
      final w = k.measure(text, em, b: true) * 1.12;
      return _line(k, w <= b.maxWidth ? em : math.max(em * .62, em * b.maxWidth / w));
    });
  }

  Widget _line(Km2Look k, double em) {
    final plain = k.text(em, b: true, lh: 1.3, palt: true), parts = <InlineSpan>[];
    var at = 0;
    if (!(k.low && text.length > 16)) {
      for (final m in RegExp(r'(?<![0-9.,:])[0-9][0-9.,:]*(?= )').allMatches(text)) {
        if (m.start > at) parts.add(TextSpan(text: text.substring(at, m.start)));
        parts.add(WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: Km2Lit(m[0]!, key: ValueKey('$place${parts.length}'), style: k.text(em * 1.36, b: true, lh: 1))));
        at = m.end;
      }
    }
    if (at < text.length) parts.add(TextSpan(text: text.substring(at)));
    return Semantics(header: true, label: text, excludeSemantics: true, child: Text.rich(TextSpan(style: plain, children: parts)));
  }
}

/// 値が変わったときだけ、短く色づく字
class Km2Lit extends StatefulWidget {
  const Km2Lit(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;
  @override
  State<Km2Lit> createState() => _Km2LitState();
}

class _Km2LitState extends State<Km2Lit> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);
  @override
  void didUpdateWidget(Km2Lit o) { super.didUpdateWidget(o); if (o.text != widget.text && !context.km2.calm) a.forward(from: 0); }
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: a, builder: (context, child) => a.value == 1 ? child! : ColoredBox(color: context.km2.c.mid.withValues(alpha: .45 * (1 - a.value)), child: child), child: Text(widget.text, style: widget.style));
}
