import 'dart:math';
import 'package:flutter/widgets.dart';
import 'tap.dart';
import 'theme.dart';

/// メニューの 1 項目。count は残りの件数
class Km2TabItem {
  const Km2TabItem(this.label, {this.count = 0});
  final String label;
  final int count;
  String get say => count > 0 ? '$label、$count 件' : label;
}

const _curve = Cubic(.33, 0, .1, 1);
Duration _dur(BuildContext c) => MediaQuery.disableAnimationsOf(c) ? Duration.zero : const Duration(milliseconds: 160);

Widget _label(BuildContext context, Km2TabItem i, bool on) => Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
  T(i.label, 14, bold: on, color: on ? context.km2.ink : context.km2.onField),
  if (i.count > 0) Padding(padding: EdgeInsets.only(left: 5 * context.textScale), child: T('${i.count}', 12, color: on ? context.km2.ink : context.km2.onField)),
]);

/// 上のメニュー（PC）。色の面に見出しが並び、選んだものだけが下の作業面と同じ色でつながる
class Km2TopTabs extends StatelessWidget {
  const Km2TopTabs({super.key, required this.title, required this.items, required this.index, required this.onChanged, this.action});
  final String title;
  final List<Km2TabItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, h = max(context.touch ? 44.0 : 38.0, 20 * s + 14);
    final widths = [for (final i in items) km2Width(context, i.label, 14, bold: true) + (i.count > 0 ? 5 * s + km2Width(context, '${i.count}', 12) : 0) + 32];
    double x(int i) => widths.take(i).fold(0.0, (a, w) => a + w);
    return ColoredBox(color: c.field, child: Padding(padding: const EdgeInsets.only(left: 16, right: 16), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      SizedBox(height: h, child: Center(child: T(title, 14, bold: true, color: c.onField))),
      const SizedBox(width: 24),
      Expanded(child: Align(alignment: Alignment.bottomLeft, child: SizedBox(height: h + 12, width: x(items.length), child: FocusTraversalGroup(child: Semantics(container: true, explicitChildNodes: true, label: '画面の移動', child: Stack(children: [
        AnimatedPositioned(duration: _dur(context), curve: _curve, left: x(index), width: widths[index], bottom: 0, height: h, child: DecoratedBox(decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(top: Km2Radius.tab)))),
        for (var i = 0; i < items.length; i++)
          Positioned(left: x(i), width: widths[i], bottom: 0, height: h, child: Km2Tap(
            label: items[i].say, selected: i == index, onTap: () => onChanged(i), radius: 6, ring: i == index ? c.ink : c.onField,
            builder: (_, hover, pressed) => DecoratedBox(decoration: BoxDecoration(borderRadius: const BorderRadius.vertical(top: Km2Radius.tab), color: i != index && (hover || pressed) ? c.onField.withValues(alpha: .1) : null), child: Center(child: _label(context, items[i], i == index))),
          )),
      ])))))),
      if (action != null) SizedBox(height: h + 6, child: Center(child: action)),
    ])));
  }
}

/// 下のメニュー（スマホ）。選んだものだけが上の作業面とつながる。入らないときは折り返す
class Km2BottomTabs extends StatelessWidget {
  const Km2BottomTabs({super.key, required this.items, required this.index, required this.onChanged});
  final List<Km2TabItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, n = items.length, w = box.maxWidth;
    final need = [for (final i in items) km2Width(context, i.label, 14, bold: true) + (i.count > 0 ? 5 * s + km2Width(context, '${i.count}', 12) : 0)].reduce(max) + 8;
    final per = min(n, max(1, w ~/ need)), rows = (n / per).ceil(), cw = w / per, h = max(52.0, 20 * s + 24);
    return FocusTraversalGroup(child: Container(height: h * rows, color: c.field, child: Semantics(container: true, explicitChildNodes: true, label: '画面の移動', child: Stack(children: [
      AnimatedPositioned(duration: _dur(context), curve: _curve, left: (index % per) * cw, width: cw, top: (index ~/ per) * h, height: h - 8, child: DecoratedBox(decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(bottom: Km2Radius.tab)))),
      for (var i = 0; i < n; i++)
        Positioned(left: (i % per) * cw, width: cw, top: (i ~/ per) * h, height: h, child: Km2Tap(
          label: items[i].say, selected: i == index, onTap: () => onChanged(i), radius: 6, ring: i == index ? c.ink : c.onField,
          builder: (_, _, _) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Center(child: _label(context, items[i], i == index))),
        )),
    ]))));
  });
}
