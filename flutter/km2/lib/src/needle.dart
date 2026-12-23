import 'dart:math';
import 'package:flutter/widgets.dart';
import 'tap.dart';
import 'theme.dart';

/// メニューの 1 項目。value は開かなくても分かる要点。urgent のものは狭い画面でも短い形で残す
class Km2NavItem {
  const Km2NavItem(this.label, {this.value, this.shortValue, this.urgent = false});
  final String label;
  final String? value, shortValue;
  final bool urgent;
}

const _slide = Duration(milliseconds: 200);
const _curve = Cubic(.33, 0, .1, 1);
Duration _dur(BuildContext c) => MediaQuery.disableAnimationsOf(c) ? Duration.zero : _slide;

String _say(Km2NavItem i, bool on) => on || i.value == null ? i.label : '${i.label}、${i.value}';

/// 針のメニュー（縦）。最後の項目は下の端に置く
class Km2NeedleRail extends StatelessWidget {
  const Km2NeedleRail({super.key, required this.title, required this.items, required this.index, required this.onChanged});
  final String title;
  final List<Km2NavItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  static const width = 208.0;

  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale;
    final row = max(context.touch ? 44.0 : 36.0, 20 * s + 16), pitch = row + (context.touch ? 4 : 8), top = 28 + 20 * s + 34;
    final n = items.length;
    return FocusTraversalGroup(child: Container(
      width: width * (s > 1.3 ? 1.5 : 1),
      decoration: BoxDecoration(color: c.subtle, border: Border(right: BorderSide(color: c.line))),
      child: LayoutBuilder(builder: (context, box) {
        final h = max(box.maxHeight, top + pitch * n + 24);
        double y(int i) => i == n - 1 ? h - 22 - row : top + i * pitch;
        return SingleChildScrollView(
          child: SizedBox(
            height: h,
            child: Semantics(container: true, explicitChildNodes: true, label: '画面の移動', child: Stack(children: [
              Positioned(left: 20, top: 28, right: 8, child: T(title, 14, bold: true)),
              Positioned.fill(child: CustomPaint(painter: _RailLine(c.strong, [for (var i = 0; i < n; i++) y(i) + row / 2], row))),
              AnimatedPositioned(duration: _dur(context), curve: _curve, left: 22, right: 8, top: y(index), height: row, child: Row(children: [
                Container(width: 5, decoration: BoxDecoration(color: c.brandStroke, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 9),
                Expanded(child: DecoratedBox(decoration: BoxDecoration(color: c.tint, borderRadius: BorderRadius.circular(4)), child: const SizedBox.expand())),
              ])),
              for (var i = 0; i < n; i++)
                Positioned(left: 36, right: 8, top: y(i), height: row, child: Km2Tap(
                  label: _say(items[i], i == index), selected: i == index, onTap: () => onChanged(i),
                  builder: (_, hover, pressed) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), color: i != index && (hover || pressed) ? Color.lerp(c.subtle, c.brandStroke, pressed ? .12 : .05) : null),
                    child: Row(children: [
                      T(items[i].label, 14, bold: i == index, color: i == index ? c.brandInk : c.ink),
                      const SizedBox(width: 8),
                      if (i != index && items[i].value != null)
                        Expanded(child: T(items[i].value!, 12, align: TextAlign.right, bold: items[i].urgent, color: items[i].urgent ? c.dangerInk : c.ink2)),
                    ]),
                  ),
                )),
            ])),
          ),
        );
      }),
    ));
  }
}

class _RailLine extends CustomPainter {
  const _RailLine(this.color, this.ys, this.row);
  final Color color;
  final List<double> ys;
  final double row;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    if (ys.length > 1) { canvas.drawRect(Rect.fromLTRB(24, ys.first - 16, 25, ys[ys.length - 2] + 16), p); }
    for (final y in ys) { canvas.drawRect(Rect.fromLTWH(24, y, 8, 1), p); }
  }
  @override
  bool shouldRepaint(_RailLine o) => o.color != color || o.ys.join() != ys.join();
}

/// 針のメニュー（横、スマホの下）。1 段に入らないときは 2 段に折り返す
class Km2NeedleBar extends StatelessWidget {
  const Km2NeedleBar({super.key, required this.items, required this.index, required this.onChanged});
  final List<Km2NavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale;
    return LayoutBuilder(builder: (context, box) {
      final n = items.length, w = box.maxWidth;
      final need = items.map((i) => km2Width(context, i.label, 14, bold: true)).reduce(max) + 10;
      final per = min(n, max(1, w ~/ need)), rows = (n / per).ceil(), cw = w / per;
      // 値は、全部が入るときだけ全部出す。入らないときは急ぎの短い値だけ残す
      final full = items.every((i) => i.value == null || km2Width(context, i.value!, 12, bold: i.urgent) + 6 <= cw);
      String? v(int i) {
        if (i == index) return null;
        if (full) return items[i].value;
        final q = items[i].urgent ? items[i].shortValue : null;
        return q != null && km2Width(context, q, 12, bold: true) + 6 <= cw ? q : null;
      }
      final any = items.any((i) => i.value != null) && (full || items.any((i) => i.urgent && i.shortValue != null));
      final h = max(any ? 28 + 34 * s : 52.0, 14 + 20 * s + 14);
      Rect cell(int i) => Rect.fromLTWH((i % per) * cw, (i ~/ per) * h, cw, h);
      return FocusTraversalGroup(child: Container(
        color: c.subtle, height: h * rows,
        child: Semantics(container: true, explicitChildNodes: true, label: '画面の移動', child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: _BarLine(c.strong, [for (var i = 0; i < n; i++) cell(i)], w))),
          AnimatedPositioned(duration: _dur(context), curve: _curve, left: cell(index).left + 3, top: cell(index).top - 2, width: cw - 6, height: h - 4, child: Column(children: [
            Container(height: 5, margin: const EdgeInsets.symmetric(horizontal: 5), decoration: BoxDecoration(color: c.brandStroke, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 6),
            Expanded(child: DecoratedBox(decoration: BoxDecoration(color: c.tint, borderRadius: BorderRadius.circular(4)), child: const SizedBox.expand())),
          ])),
          for (var i = 0; i < n; i++)
            Positioned.fromRect(rect: cell(i).deflate(3), child: Km2Tap(
              label: _say(items[i], i == index), selected: i == index, onTap: () => onChanged(i),
              builder: (_, hover, pressed) => Padding(padding: const EdgeInsets.only(top: 6), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                T(items[i].label, i == index ? 14 : 12, bold: i == index, color: i == index ? c.brandInk : c.ink),
                if (v(i) != null) T(v(i)!, 12, bold: items[i].urgent, color: items[i].urgent ? c.dangerInk : c.ink2),
              ])),
            )),
        ])),
      ));
    });
  }
}

class _BarLine extends CustomPainter {
  const _BarLine(this.color, this.cells, this.w);
  final Color color;
  final List<Rect> cells;
  final double w;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    for (final r in cells) {
      if (r.left == 0) canvas.drawRect(Rect.fromLTWH(0, r.top, w, 1), p);
      canvas.drawRect(Rect.fromLTWH(r.center.dx, r.top, 1, 7), p);
    }
  }
  @override
  bool shouldRepaint(_BarLine o) => o.color != color || o.cells.join() != cells.join();
}
