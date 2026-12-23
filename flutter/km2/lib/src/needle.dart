import 'dart:math';
import 'package:flutter/widgets.dart';
import 'tap.dart';
import 'theme.dart';

/// メニューの 1 項目。count は残りの件数（未読の数と同じ扱い）
class Km2NavItem {
  const Km2NavItem(this.label, {this.count = 0});
  final String label;
  final int count;
  String get say => count > 0 ? '$label、$count 件' : label;
}

const _curve = Cubic(.33, 0, .1, 1);
Duration _dur(BuildContext c) => MediaQuery.disableAnimationsOf(c) ? Duration.zero : const Duration(milliseconds: 200);

class _Needle extends StatelessWidget {
  const _Needle();
  @override
  Widget build(BuildContext context) => DecoratedBox(decoration: BoxDecoration(color: context.km2.brandStroke, borderRadius: BorderRadius.circular(1.5)), child: const SizedBox.expand());
}

/// 針のメニュー（縦）。いまの画面は、左の短い縦棒と太字だけで示す。最後の項目は下の端に置く
class Km2NeedleRail extends StatelessWidget {
  const Km2NeedleRail({super.key, required this.title, required this.items, required this.index, required this.onChanged});
  final String title;
  final List<Km2NavItem> items;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, n = items.length;
    final row = max(context.touch ? 44.0 : 36.0, 20 * s + 16), top = max(56.0, 20 * s + 24);
    return FocusTraversalGroup(child: Container(
      width: 168 * (s > 1.3 ? 1.5 : 1),
      decoration: BoxDecoration(color: c.subtle, border: Border(right: BorderSide(color: c.line))),
      child: LayoutBuilder(builder: (context, box) {
        final h = max(box.maxHeight, top + row * n + 24);
        double y(int i) => i == n - 1 ? h - 8 - row : top + i * row;
        return SingleChildScrollView(child: SizedBox(height: h, child: Semantics(container: true, explicitChildNodes: true, label: '画面の移動', child: Stack(children: [
          Positioned(left: 16, top: 0, right: 8, height: top, child: Align(alignment: Alignment.centerLeft, child: T(title, 14, color: c.ink2))),
          AnimatedPositioned(duration: _dur(context), curve: _curve, left: 4, width: 3, top: y(index) + (row - 18 * s) / 2, height: 18 * s, child: const _Needle()),
          for (var i = 0; i < n; i++)
            Positioned(left: 4, right: 4, top: y(i), height: row, child: Km2Tap(
              label: items[i].say, selected: i == index, onTap: () => onChanged(i),
              builder: (_, hover, pressed) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), color: hover || pressed ? c.ink.withValues(alpha: pressed ? .08 : .04) : null),
                child: Row(children: [
                  Expanded(child: T(items[i].label, 14, bold: i == index)),
                  if (items[i].count > 0) T('${items[i].count}', 12, color: c.ink2),
                ]),
              ),
            )),
        ]))));
      }),
    ));
  }
}

/// 針のメニュー（横、スマホの下）。1 段に入らないときは折り返す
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
      double wide(int i) => km2Width(context, items[i].label, 14, bold: true);
      final need = [for (var i = 0; i < n; i++) wide(i)].reduce(max) + (items.any((i) => i.count > 0) ? 22 * s : 8);
      final per = min(n, max(1, w ~/ need)), rows = (n / per).ceil(), cw = w / per, h = max(52.0, 20 * s + 28);
      return FocusTraversalGroup(child: Container(
        height: h * rows + 1, decoration: BoxDecoration(color: c.subtle, border: Border(top: BorderSide(color: c.line))),
        child: Semantics(container: true, explicitChildNodes: true, label: '画面の移動', child: Stack(clipBehavior: Clip.none, children: [
          AnimatedPositioned(duration: _dur(context), curve: _curve, left: (index % per) * cw + (cw - 28 * s) / 2, width: 28 * s, top: (index ~/ per) * h + 4, height: 3, child: const _Needle()),
          for (var i = 0; i < n; i++)
            Positioned(left: (i % per) * cw, width: cw, top: (i ~/ per) * h, height: h, child: Km2Tap(
              label: items[i].say, selected: i == index, onTap: () => onChanged(i),
              builder: (_, hover, pressed) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                T(items[i].label, 14, bold: i == index),
                if (items[i].count > 0) ...[SizedBox(width: 4 * s), T('${items[i].count}', 12, color: c.ink2)],
              ]),
            )),
        ])),
      ));
    });
  }
}
