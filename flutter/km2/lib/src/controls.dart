import 'package:flutter/widgets.dart';
import 'tap.dart';
import 'theme.dart';

/// 済みの印
class Km2Check extends StatelessWidget {
  const Km2Check(this.on, {super.key});
  final bool on;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(14 * context.textScale), painter: _Check(on, context.km2));
}

class _Check extends CustomPainter {
  const _Check(this.on, this.c);
  final bool on;
  final Km2Colors c;
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius((Offset.zero & s).deflate(.5), Km2Radius.mark);
    if (!on) { canvas.drawRRect(r, Paint()..color = c.ink..style = PaintingStyle.stroke..strokeWidth = 1); return; }
    canvas.drawRRect(r, Paint()..color = c.ink);
    canvas.drawPath(Path()..addPolygon([Offset(s.width * .24, s.height * .52), Offset(s.width * .43, s.height * .7), Offset(s.width * .77, s.height * .32)], false),
      Paint()..color = c.surface..style = PaintingStyle.stroke..strokeWidth = s.width / 8);
  }
  @override
  bool shouldRepaint(_Check o) => o.on != on || o.c != c;
}

/// つながった切り替え。1 つだけ選ぶ
class Km2Segments extends StatelessWidget {
  const Km2Segments({super.key, required this.labels, required this.index, required this.onChanged, this.marks});
  final List<String> labels;

  /// 名前の前に置く見本（分類の塗り・アプリの印など）
  final List<Widget>? marks;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale;
    final need = labels.fold(0.0, (a, l) => a + km2Width(context, l, 14, bold: true) + 26 + (marks == null ? 0 : 26 * s));
    final stack = need > box.maxWidth;
    Widget cell(int i) => Km2Tap(
      label: labels[i], selected: i == index, onTap: () => onChanged(i),
      builder: (_, hover, pressed) => Container(
        constraints: BoxConstraints(minHeight: context.touch ? 44 : 32, minWidth: context.touch ? 44 : 32), padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4 * s),
        color: i == index ? c.ink : (hover || pressed ? c.sunken : c.surface),
        child: Align(alignment: stack ? Alignment.centerLeft : Alignment.center, widthFactor: 1, heightFactor: 1, child: Row(mainAxisSize: MainAxisSize.min, children: [if (marks != null) Padding(padding: EdgeInsets.only(right: 6 * s), child: marks![i]), Flexible(child: T(labels[i], 14, color: i == index ? c.surface : c.ink))])),
      ),
    );
    final line = BorderSide(color: c.ink);
    final cells = [for (var i = 0; i < labels.length; i++) Container(decoration: BoxDecoration(border: i == 0 ? null : (stack ? Border(top: line) : Border(left: line))), child: cell(i))];
    return Container(
      // 枠は中身の上に描く（下に描くと、四隅が中身の地で欠ける）
      decoration: const BoxDecoration(borderRadius: BorderRadius.all(Km2Radius.control)), clipBehavior: Clip.antiAlias, padding: const EdgeInsets.all(1),
      foregroundDecoration: BoxDecoration(border: Border.fromBorderSide(line), borderRadius: const BorderRadius.all(Km2Radius.control)),
      child: stack ? Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: cells) : Row(mainAxisSize: MainAxisSize.min, children: cells),
    );
  });
}

/// 量を、同じ縮尺の棒で見せる。枠が予算、色の面が使った額、枠からはみ出した分は黒
class Km2Bar extends StatelessWidget {
  const Km2Bar({super.key, required this.value, required this.limit, required this.max});
  final int value, limit, max;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(double.infinity, 16 * context.textScale), painter: _Bar(value / max, limit / max, context.km2));
}

class _Bar extends CustomPainter {
  const _Bar(this.v, this.l, this.c);
  final double v, l;
  final Km2Colors c;
  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height, w = s.width, full = v > l ? v : l;
    Rect r(double a, double b) => Rect.fromLTRB(a * w, 0, b * w, h);
    RRect round(double b) => RRect.fromRectAndRadius(r(0, b).deflate(.5), Km2Radius.item);
    canvas.save();
    canvas.clipRRect(round(full));
    canvas.drawRect(r(0, v < l ? v : l), Paint()..color = c.field);
    if (v > l) canvas.drawRect(r(l, v), Paint()..color = c.ink);
    if (v < l) canvas.drawRect(Rect.fromLTWH(v * w, 0, 1, h), Paint()..color = c.ink);
    canvas.restore();
    canvas.drawRRect(round(full), Paint()..color = c.ink..style = PaintingStyle.stroke..strokeWidth = 1);
  }
  @override
  bool shouldRepaint(_Bar o) => o.v != v || o.l != l || o.c.field != c.field || o.c.dark != c.dark;
}

/// 絞り込みや行き先の候補。数が変わるもの（フォルダーなど）に使う。決まった 5 つまでなら Km2Segments。
/// 選んだものは「いまの場所」なので、メニューと同じくアプリの色で示す
class Km2Chips extends StatelessWidget {
  const Km2Chips({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int? index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale;
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (var i = 0; i < labels.length; i++) Km2Tap(
        label: labels[i], selected: i == index, onTap: () => onChanged(i),
        builder: (_, hover, pressed) => Container(
          constraints: BoxConstraints(minHeight: context.touch ? 44 : 28, minWidth: context.touch ? 44 : 28), padding: EdgeInsets.symmetric(horizontal: 12, vertical: 3 * s),
          decoration: BoxDecoration(color: i == index ? c.field : (hover || pressed ? c.line : c.sunken), border: Border.all(color: i == index ? c.ink : (hover || pressed ? c.line : c.sunken)), borderRadius: const BorderRadius.all(Km2Radius.control)),
          child: Center(widthFactor: 1, heightFactor: 1, child: T(labels[i], 14, lines: 2, bold: i == index, color: i == index ? c.onField : c.ink)),
        ),
      ),
    ]);
  }
}

/// 分類の塗りの見本
class Km2Swatch extends StatelessWidget {
  const Km2Swatch(this.fill, {super.key});
  final Km2Fill fill;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, look = c.paint(fill);
    // 黒い面の上でも、白い面の上でも縁が見えるように、灰色で囲む
    return Container(width: 14 * context.textScale, height: 14 * context.textScale, decoration: BoxDecoration(color: look.face, borderRadius: const BorderRadius.all(Km2Radius.mark), border: Border.all(color: look.border ?? c.line)));
  }
}

/// 塗りと名前の対応。分類が 4 つ以上のとき、主役の画面のそばに置く
class Km2Legend extends StatelessWidget {
  const Km2Legend(this.categories, {super.key});
  final List<Km2Category> categories;
  @override
  Widget build(BuildContext context) => Semantics(container: true, label: '塗り分け: ${categories.map((x) => x.name).join('、')}', excludeSemantics: true, child: Wrap(spacing: 12, runSpacing: 4, children: [
    for (final x in categories) Row(mainAxisSize: MainAxisSize.min, children: [Km2Swatch(x.fill), const SizedBox(width: 5), T(x.name, 12)]),
  ]));
}
