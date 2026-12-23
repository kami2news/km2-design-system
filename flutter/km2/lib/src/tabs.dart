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

/// 入る数だけ並べ、残りは「ほか」に入れる。いま開いている画面は、いつも見える側に置く
({List<int> shown, List<int> rest}) km2SplitTabs(int n, int index, int slots) {
  if (n <= slots) return (shown: [for (var i = 0; i < n; i++) i], rest: const []);
  final k = max(1, slots - 1), shown = [for (var i = 0; i < k; i++) i];
  if (index >= k) shown[k - 1] = index;
  return (shown: shown, rest: [for (var i = 0; i < n; i++) if (!shown.contains(i)) i]);
}

/// スマホの下のメニューは 5 つまで。6 つ以上なら 4 つと「ほか」
const km2PhoneTabs = 5;

Widget _label(BuildContext context, Km2TabItem i, bool on, [Km2Glyph? glyph]) => Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
  T(i.label, 14, bold: on, color: on ? context.km2.ink : context.km2.onField),
  if (i.count > 0) Padding(padding: EdgeInsets.only(left: 5 * context.textScale), child: T('${i.count}', 12, color: on ? context.km2.ink : context.km2.onField)),
  if (glyph != null) Padding(padding: EdgeInsets.only(left: 4 * context.textScale), child: Km2Icon(glyph, color: context.km2.onField)),
]);

double _need(BuildContext context, Km2TabItem i) => km2Width(context, i.label, 14, bold: true) + (i.count > 0 ? 5 * context.textScale + km2Width(context, '${i.count}', 12) : 0);
Km2TabItem _others(List<Km2TabItem> items, List<int> rest) => Km2TabItem('ほか', count: rest.fold(0, (a, i) => a + items[i].count));

/// 上のメニュー（PC）。色の面に見出しが並び、選んだものだけが下の作業面と同じ色でつながる。
/// 幅に入らない見出しは「ほか」に入れ、押すと onMore に渡す
class Km2TopTabs extends StatelessWidget {
  const Km2TopTabs({super.key, required this.title, required this.items, required this.index, required this.onChanged, this.action, this.open = false, this.onMore});
  final String title;
  final List<Km2TabItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  final Widget? action;

  /// 「ほか」の一覧が開いているか
  final bool open;
  final ValueChanged<List<int>>? onMore;

  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, h = max(context.touch ? 44.0 : 38.0, 20 * s + 14);
    return ColoredBox(color: c.field, child: Padding(padding: const EdgeInsets.only(left: 16, right: 16), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      SizedBox(height: h, child: Center(child: T(title, 14, bold: true, color: c.onField))),
      const SizedBox(width: 24),
      Expanded(child: SizedBox(height: h + 12, child: LayoutBuilder(builder: (context, box) {
        final each = [for (final i in items) _need(context, i) + 32];
        var split = km2SplitTabs(items.length, index, items.length);
        double wide() => split.shown.fold(0.0, (a, i) => a + each[i]) + (split.rest.isEmpty ? 0 : _need(context, _others(items, split.rest)) + 50 * s);
        for (var n = items.length; wide() > box.maxWidth && n > 2; n--) { split = km2SplitTabs(items.length, index, n - 1); }
        final shown = split.shown, rest = split.rest;
        double x(int k) => shown.take(k).fold(0.0, (a, i) => a + each[i]);
        final at = shown.indexOf(index);
        return FocusTraversalGroup(child: Semantics(container: true, explicitChildNodes: true, label: '画面の移動', child: Stack(children: [
          AnimatedPositioned(duration: _dur(context), curve: _curve, left: x(at), width: each[index], bottom: 0, height: h, child: DecoratedBox(decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(top: Km2Radius.tab)))),
          for (final (k, i) in shown.indexed)
            Positioned(left: x(k), width: each[i], bottom: 0, height: h, child: Km2Tap(
              label: items[i].say, selected: i == index, onTap: () => onChanged(i), radius: 6, ring: i == index ? c.ink : c.onField,
              builder: (_, hover, pressed) => DecoratedBox(decoration: BoxDecoration(borderRadius: const BorderRadius.vertical(top: Km2Radius.tab), color: i != index && (hover || pressed) ? c.onField.withValues(alpha: .1) : null), child: Center(child: _label(context, items[i], i == index))),
            )),
          if (rest.isNotEmpty) Positioned(left: x(shown.length), width: _need(context, _others(items, rest)) + 50 * s, bottom: 0, height: h, child: Km2Tap(
            label: _others(items, rest).say, expanded: open, onTap: () => onMore?.call(rest), radius: 6, ring: c.onField,
            builder: (_, hover, pressed) => DecoratedBox(decoration: BoxDecoration(borderRadius: const BorderRadius.vertical(top: Km2Radius.tab), color: hover || pressed ? c.onField.withValues(alpha: .1) : null), child: Center(child: _label(context, _others(items, rest), false, open ? Km2Glyph.up : Km2Glyph.down))),
          )),
        ])));
      }))),
      if (action != null) SizedBox(height: h + 6, child: Center(child: action)),
    ])));
  }
}

/// 下のメニュー（スマホ）。選んだものだけが上の作業面とつながる。
/// 文字を大きくして入らないときは折り返す。6 つ以上のときは 4 つと「ほか」にする
class Km2BottomTabs extends StatelessWidget {
  const Km2BottomTabs({super.key, required this.items, required this.index, required this.onChanged, this.open = false, this.onMore});
  final List<Km2TabItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  final bool open;
  final ValueChanged<List<int>>? onMore;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, w = box.maxWidth;
    ({List<Km2TabItem> all, List<double> need, List<int> shown, List<int> rest}) lay(int slots) {
      final (:shown, :rest) = km2SplitTabs(items.length, index, slots);
      final all = [for (final i in shown) items[i], if (rest.isNotEmpty) _others(items, rest)];
      return (all: all, need: [for (final (k, i) in all.indexed) _need(context, i) + (k == shown.length ? 18 * s : 0) + 12], shown: shown, rest: rest);
    }
    var a = lay(km2PhoneTabs);
    double sum() => a.need.fold(0.0, (x, y) => x + y);
    // 「ほか」があるときは、1 段に入るまで見出しを減らす。5 つまでのときは減らさずに折り返す
    for (var n = km2PhoneTabs - 1; a.rest.isNotEmpty && sum() > w && n > 2; n--) { a = lay(n); }
    final (:all, :need, :shown, :rest) = a;
    final n = all.length, at = shown.indexOf(index), big = need.reduce(max), one = sum() <= w;
    final per = one ? n : min(n, max(1, w ~/ big)), rows = (n / per).ceil(), h = max(52.0, 20 * s + 24);
    // 同じ幅で入るなら等分。入らないときは、文字の長さに合わせて分ける
    final cw = [for (final x in need) one && big > w / n ? x + (w - sum()) / n : w / per];
    double x(int k) { var v = 0.0; for (var i = k - k % per; i < k; i++) { v += cw[i]; } return v; }
    return FocusTraversalGroup(child: Container(height: h * rows, color: c.field, child: Semantics(container: true, explicitChildNodes: true, label: '画面の移動', child: Stack(children: [
      AnimatedPositioned(duration: _dur(context), curve: _curve, left: x(at), width: cw[at], top: (at ~/ per) * h, height: h - 8, child: DecoratedBox(decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(bottom: Km2Radius.tab)))),
      for (final (k, i) in all.indexed)
        Positioned(left: x(k), width: cw[k], top: (k ~/ per) * h, height: h, child: Km2Tap(
          label: i.say, selected: k == shown.length ? null : k == at, expanded: k == shown.length ? open : null, onTap: () => k == shown.length ? onMore?.call(rest) : onChanged(shown[k]), radius: 6, ring: k == at ? c.ink : c.onField,
          builder: (_, _, _) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Center(child: _label(context, i, k == at, k < shown.length ? null : (open ? Km2Glyph.down : Km2Glyph.up)))),
        )),
    ]))));
  });
}
