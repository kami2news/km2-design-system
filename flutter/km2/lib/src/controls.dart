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
    final r = RRect.fromRectAndRadius((Offset.zero & s).deflate(.5), const Radius.circular(2));
    if (!on) { canvas.drawRRect(r, Paint()..color = c.strong..style = PaintingStyle.stroke..strokeWidth = 1); return; }
    canvas.drawRRect(r, Paint()..color = c.brand);
    canvas.drawPath(Path()..addPolygon([Offset(s.width * .24, s.height * .52), Offset(s.width * .43, s.height * .7), Offset(s.width * .77, s.height * .32)], false),
      Paint()..color = c.on..style = PaintingStyle.stroke..strokeWidth = s.width / 9);
  }
  @override
  bool shouldRepaint(_Check o) => o.on != on || o.c != c;
}

/// つながった切り替え。1 つだけ選ぶ
class Km2Segments extends StatelessWidget {
  const Km2Segments({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale;
    final need = labels.fold(0.0, (a, l) => a + km2Width(context, l, 14, bold: true) + 26);
    final stack = need > box.maxWidth;
    Widget cell(int i) => Km2Tap(
      label: labels[i], selected: i == index, onTap: () => onChanged(i),
      builder: (_, hover, pressed) => Container(
        constraints: BoxConstraints(minHeight: context.touch ? 44 : 32), padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4 * s),
        color: i == index ? c.brand : (hover || pressed ? c.sunken : c.surface),
        child: Align(alignment: stack ? Alignment.centerLeft : Alignment.center, widthFactor: 1, heightFactor: 1, child: T(labels[i], 14, color: i == index ? c.on : c.ink)),
      ),
    );
    final line = BorderSide(color: c.line);
    final cells = [for (var i = 0; i < labels.length; i++) Container(decoration: BoxDecoration(border: i == 0 ? null : (stack ? Border(top: line) : Border(left: line))), child: cell(i))];
    return Container(
      decoration: BoxDecoration(border: Border.fromBorderSide(line), borderRadius: BorderRadius.circular(4)), clipBehavior: Clip.antiAlias,
      child: stack ? Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: cells) : Row(mainAxisSize: MainAxisSize.min, children: cells),
    );
  });
}

/// 量を、同じ縮尺の棒で見せる。上限を超えた分だけ赤くする
class Km2Bar extends StatelessWidget {
  const Km2Bar({super.key, required this.value, required this.limit, required this.max});
  final int value, limit, max;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(double.infinity, 12 * context.textScale), painter: _Bar(value / max, limit / max, context.km2));
}

class _Bar extends CustomPainter {
  const _Bar(this.v, this.l, this.c);
  final double v, l;
  final Km2Colors c;
  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height, w = s.width;
    void bar(double a, double b, Color col) => canvas.drawRect(Rect.fromLTRB(a * w, 0, b * w, h), Paint()..color = col);
    bar(0, l, c.sunken);
    bar(0, v < l ? v : l, c.brand);
    if (v > l) { bar(l, v, c.danger); canvas.drawRect(Rect.fromLTWH(l * w - 1, -3, 2, h + 6), Paint()..color = c.ink); }
  }
  @override
  bool shouldRepaint(_Bar o) => o.v != v || o.l != l || o.c != c;
}
