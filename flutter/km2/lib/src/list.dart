import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'core.dart';
import 'icons.dart';
import 'look.dart';
import 'model.dart';
import 'tap.dart';
import 'ui.dart';

/// 並べるもの 1 つを、どこに何を出すか
class Km2Cell {
  const Km2Cell(this.t, {this.b, this.d, this.e, this.m, this.c, this.no, this.unread = false, this.off = false, this.live = false, this.pic, this.edit});

  /// t 見出し、b そえる言葉、d 中身のはじめ、e 右の端、m 印、c 数、no 左の番号
  final String t;
  final String? b, d, e, m, c, no;

  /// unread まだ見ていない、off 終わったもの、live いまのもの
  final bool unread, off, live;
  final Widget? pic;

  /// その場で直す値の名前
  final String? edit;
}

/// 見せ方。row 行、tile 絵、card 札
enum Km2ListLook { row, tile, card }

/// 押すとどうなるか。open 奥の画面を開く、edit 手元で直す、add 足す、act すぐ行う（はじめのすること）
class Km2On {
  const Km2On.open(String this.screen) : kind = 0;
  const Km2On.edit() : kind = 1, screen = null;
  const Km2On.add() : kind = 2, screen = null;
  const Km2On.act() : kind = 3, screen = null;
  final int kind;
  final String? screen;
}

/// 絞る言葉（名前、選んだ言葉の入れ場所、候補、当てはまるか）
class Km2Sift<S, X> {
  const Km2Sift(this.k, {required this.at, required this.opts, required this.match});
  final String k;
  final Set<String> Function(S s) at;
  final List<String> opts;
  final bool Function(X x, String t) match;
}

/// 型「並べる」: 同じ種類のものを、たくさん並べる。行・絵・札の 3 つの見せ方がある。
/// 列の幅は、いちばん長い言葉に合わせて型が決めるので、アプリは幅を考えなくてよい
class Km2List<S, X> extends Km2Screen<S> {
  Km2List({super.id, required super.name, super.icon, super.badge, super.hint, super.pane, super.unit, super.many, required this.of, required this.idOf, required this.show, this.look = Km2ListLook.row, this.on = const Km2On.edit(), this.group, this.tone, this.add, this.vals, this.acts, this.call, this.sifts = const [], this.top, this.rows, this.none, this.tail, this.ratio = 1, this.tile = 172, this.pic = 44, this.exists});
  final List<X> Function(S s, String? i) of;
  final String Function(X x) idOf;
  final Km2Cell Function(X x, S s) show;
  final Km2ListLook look;
  final Km2On on;

  /// 見出しごとに分ける
  final String Function(X x)? group;

  /// 見出しの線の色（札）
  final Color Function(String g)? tone;
  final Km2Act<S> Function(X x, S s)? add;
  final List<Km2Value<S>> Function(X x, S s)? vals;
  final List<Km2Act<S>> Function(X x, S s)? acts;

  /// 呼び名（探す・読み上げ・記録で使う）。なければ見出し
  final String Function(X x)? call;
  final List<Km2Sift<S, X>> sifts;

  /// いまの状態と、次に押す所。l は絞ったあとの並び
  final Km2Now<S> Function(S s, List<X> l, String? i)? top;
  final List<Km2Row> Function(S s, String? i)? rows;
  final Km2Empty<S>? Function(S s, String? i)? none;
  final bool Function(S s, String? i)? exists;

  /// 並びの下に置く「続きを読む」。読み終わったら null を返す
  final Km2Act<S>? Function(S s)? tail;

  /// 絵の縦横の比と、いちばん狭い幅。pic は行に出す絵の大きさ
  final double ratio, tile, pic;

  bool _ok(S s, X x, [Km2Sift<S, X>? but]) => sifts.every((f) => f == but || f.at(s).isEmpty || f.at(s).any((t) => f.match(x, t)));
  List<X> items(S s, String? i) => sifts.isEmpty ? of(s, i) : [for (final x in of(s, i)) if (_ok(s, x)) x];
  @override
  bool get split => look == Km2ListLook.row && on.kind == 0;
  @override
  Km2Now<S> now(S s, String? i) { final l = items(s, i); return top?.call(s, l, i) ?? Km2Now('${l.length} $unit'); }
  @override
  List<Km2Thing<S>> things(S s, String? i) => [for (final x in items(s, i)) Km2Thing(idOf(x), call?.call(x) ?? show(x, s).t, vals: vals?.call(x, s) ?? const [], acts: acts?.call(x, s) ?? const [], into: on.screen)];
  @override
  List<Km2Row> side(S s, String? i, {bool low = false, bool two = false}) => rows?.call(s, i) ?? const [];
  @override
  Km2Empty<S>? empty(S s, String? i) => none?.call(s, i);
  @override
  bool has(S s, String? i) => exists?.call(s, i) ?? true;
  @override
  Km2Act<S>? tap(S s, String? i, String k) { final x = of(s, i).where((x) => idOf(x) == k).firstOrNull; return x == null ? null : add?.call(x, s); }
  @override
  List<Km2Value<S>> sift(S s, String? i) => [for (final f in sifts) Km2Value.sift(f.k, [for (final t in f.opts) Km2Opt(t, (x) { final a = f.at(x); a.contains(t) ? a.remove(t) : a.add(t); }, n: of(s, i).where((x) => _ok(s, x, f) && f.match(x, t)).length, on: f.at(s).contains(t))])];

  List<(String?, List<X>)> _groups(List<X> l) {
    if (group == null) return [(null, l)];
    final m = <String, List<X>>{};
    for (final x in l) { (m[group!(x)] ??= []).add(x); }
    return [for (final e in m.entries) (e.key, e.value)];
  }

  // ---- 行の寸法。押した行を動かさずに残すため、計算で分かるようにしてある ----
  double _row(Km2Look k, bool thin, Km2Cell? c) {
    final t = thin ? math.max(k.low ? 64.0 : 68.0, 2 * k.line(1) + 12) : math.max(48.0, k.line(1) + 10), p = c?.pic == null ? 0.0 : (thin ? pic * .8 : pic), edit = c?.edit != null;
    if (edit) return thin ? 12 + math.max(p, k.line(1.125) + k.line(1)) + 8 + k.h + 12 + 1 : math.max(p, k.h) + 28 + 1;
    return math.max(t, p + 10) + 1;
  }
  double _head(Km2Look k, bool thin) => (thin ? (k.low ? 14 : 20) : 8) + k.line(1) + (thin && k.low ? 6 : 8) + 2;
  double _gap(Km2Look k, bool thin, int i) => i == 0 ? (thin ? 0 : 20) : (thin ? (k.low ? 4 : 6) : 24);
  @override
  List<String> order(S s, String? i) => [for (final (_, l) in _groups(items(s, i))) for (final x in l) idOf(x)];
  @override
  Map<String, (double, double)> spots(S s, String? i, Km2Look look, {required bool thin}) {
    if (this.look != Km2ListLook.row) return const {};
    final l = items(s, i), h = _row(look, thin, l.isEmpty ? null : show(l.first, s)), head = group == null ? 0.0 : _head(look, thin), out = {'': (0.0, head)};
    var y = 0.0;
    for (final (n, (_, xs)) in _groups(l).indexed) {
      y += _gap(look, thin, n) + head;
      for (final x in xs) { out[idOf(x)] = (y, h); y += h; }
    }
    return out;
  }

  @override
  List<Widget> draw(BuildContext context, Km2Core<S> core, S s, String? i, Km2Box box) {
    final l = items(s, i);
    return switch (look) { Km2ListLook.row => _rows(context, core, s, i, box, l), Km2ListLook.tile => _tiles(context, core, s, i, box, l), Km2ListLook.card => _cards(context, core, s, i, box, l) };
  }

  void _press(Km2Core<S> core, S s, String? i, X x, BuildContext context) {
    final key = idOf(x);
    if (core.screen.many && (core.many != null || HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed)) return core.mark(key, range: HardwareKeyboard.instance.isShiftPressed);
    switch (on.kind) {
      case 0: core.enter(on.screen!, key);
      case 1: core.sel == key ? core.pick(null) : core.pick(key);
      case 2: final a = add!(x, core.now); core.used = true; core.sel = null; core.open = null; core.change(a.set!, a.said ?? a.name, key: a.key);
      default: core.run(core.ctx, key, acts!(x, core.now).first);
    }
  }

  // 字の数から、列の幅のもとになる長さを出す（行ごとにずれないように、いちばん長いものに合わせる）
  static double _em(Iterable<String?> l) => l.fold(0.0, (a, t) => t == null ? a : math.max(a, t.runes.fold(0.0, (n, c) => n + (c < 256 ? .6 : 1))));

  List<Widget> _rows(BuildContext context, Km2Core<S> core, S s, String? i, Km2Box box, List<X> l) {
    final k = context.km2, thin = box.thin, cells = {for (final x in l) idOf(x): show(x, s)}, c = cells.values, em = k.fs * k.s;
    bool any(String? Function(Km2Cell c) f) => c.any((x) => (f(x) ?? '').isNotEmpty);
    final marks = many && box.current == null && !thin || many && k.low, cols = _Cols(
      name: math.min(20.0, math.max(5.0, _em(c.map((x) => x.t))) + 1.5) * em, no: any((x) => x.no) ? 2.2 * em : 0, mark: any((x) => x.m) || any((x) => x.c) ? (math.max(_em(c.map((x) => x.m)), _em(c.map((x) => x.c))) * .9 + 1.2) * em : 0,
      end: any((x) => x.e) ? (math.max(3.0, _em(c.map((x) => x.e))) + .4) * em * (c.any((x) => x.edit != null) ? 1.18 : 1) : 0, b: any((x) => x.b), d: any((x) => x.d), pic: c.any((x) => x.pic != null) ? pic : 0);
    final next = box.current == null ? null : core.nextId, pad = box.current != null || k.low && thin ? (k.low ? 16.0 : 20.0) : k.mx, h = _row(k, thin, c.firstOrNull), hh = _head(k, thin), gs = _groups(l);
    return [
      for (final (n, (g, xs)) in gs.indexed) SliverMainAxisGroup(slivers: [
        if (_gap(k, thin, n) > 0) SliverToBoxAdapter(child: SizedBox(height: _gap(k, thin, n))),
        if (g != null) SliverPersistentHeader(pinned: true, delegate: _Head(hh, g, pad, thin, k)),
        SliverFixedExtentList(itemExtent: h, delegate: SliverChildBuilderDelegate(childCount: xs.length, findChildIndexCallback: (key) { final j = xs.indexWhere((x) => idOf(x) == (key as ValueKey<String>).value); return j < 0 ? null : j; }, (context, j) {
          final x = xs[j], id = idOf(x);
          return _RowView<S>(key: ValueKey(id), core: core, id: id, cell: cells[id]!, cols: cols, thin: thin, pad: pad, marks: marks, current: box.current == id, next: box.current == id ? next : null, at: core.ctx, edit: cells[id]!.edit == null ? null : vals!(x, core.now).firstWhere((v) => v.k == cells[id]!.edit),
            onTap: box.current != null ? () { if (box.current != id) { core.enter(on.screen!, id); } else if (next != null && !core.hushed) { core.enter(on.screen!, next, next: true); } } : () => _press(core, s, i, x, context));
        })),
      ]),
      if (tail?.call(s) case final a? when i == null) SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(pad, 20, pad, 0), child: Align(alignment: Alignment.centerLeft, child: Builder(builder: (context) { final at = core.beside0 ?? core.ctx; return Km2Block.of(context, core, at, 'tail') ?? Km2Button(a.name, onTap: () => core.run(at, 'tail', a)); })))),
      SliverToBoxAdapter(child: SizedBox(height: box.current != null && core.flow ? box.h * .8 : 28)),
    ];
  }

  List<Widget> _tiles(BuildContext context, Km2Core<S> core, S s, String? i, Km2Box box, List<X> l) {
    final k = context.km2, w = box.w - k.mx * 2, gx = k.low ? 12.0 : 18.0, gy = k.low ? 16.0 : 22.0, min = k.low ? 132.0 : tile, cols = math.max(1, ((w + gx) / (min + gx)).floor()), tw = (w - gx * (cols - 1)) / cols, cells = [for (final x in l) show(x, s)];
    final h = tw / ratio + 9 + k.line(1, 1.45) * (k.low ? 1 : 1) + (cells.any((c) => c.b != null) ? k.line(.9375) : 0) + (cells.any((c) => c.d != null) ? k.line(.9375) * (k.low ? 2 : 1) : 0) + (cells.any((c) => c.m != null) ? k.line(.875) + 2 : 0);
    return [SliverPadding(padding: EdgeInsets.fromLTRB(k.mx, k.low ? 16 : 28, k.mx, 32), sliver: SliverGrid(gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisExtent: h, crossAxisSpacing: gx, mainAxisSpacing: gy), delegate: SliverChildBuilderDelegate(childCount: l.length, (context, j) {
      final x = l[j], id = idOf(x), c = cells[j], on = core.sel == id || (core.many ?? const []).contains(id);
      return Km2Anchor(core: core, id: id, child: Km2Tap(key: ValueKey(id), label: _say(c, call?.call(x)), selected: on ? true : null, out: 3, onTap: () => _press(core, s, i, x, context), builder: (_, hover, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: tw, height: tw / ratio, child: Stack(children: [
          Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(2), child: c.pic)),
          if (c.c != null) Positioned(right: 0, top: 0, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: k.c.card, borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(4))), child: T(c.c!, b: true, color: k.c.acc))),
          if (on || hover) Positioned.fill(child: CustomPaint(painter: Km2Ring(on ? k.c.acc : k.c.ln, 2, 3, width: on ? 3 : 2, dash: on && core.pv != null))),
        ])),
        const SizedBox(height: 9),
        T(c.t, b: true, lh: 1.45),
        if (c.b != null) T(c.b!, em: .9375, color: c.d == null ? k.c.ink2 : k.c.ink),
        if (c.d != null) T(c.d!, em: .9375, color: k.c.ink2, lines: k.low ? 2 : 1),
        if (c.m != null) Padding(padding: const EdgeInsets.only(top: 2), child: T(c.m!, em: .875, b: true, color: k.c.acc)),
      ])));
    })))];
  }

  List<Widget> _cards(BuildContext context, Km2Core<S> core, S s, String? i, Km2Box box, List<X> l) {
    final k = context.km2, gs = _groups(l);
    Widget card(X x, Color tone, double h) {
      final c = show(x, s), id = idOf(x), has = (c.c ?? '').isNotEmpty, on = core.sel == id, num = k.c.dark ? Color.lerp(tone, const Color(0xFFFFFFFF), .55)! : tone;
      return SizedBox(height: h, child: Km2Tap(key: ValueKey(id), label: _say(c, call?.call(x)), onTap: () => _press(core, s, i, x, context), builder: (_, hover, pressed) => Container(
        padding: EdgeInsets.fromLTRB(k.low ? 10 : 16, k.low ? 8 : 4, has ? (k.low ? 28 : 52) : (k.low ? 6 : 16), k.low ? 6 : 4), decoration: BoxDecoration(color: has || pressed ? Color.alphaBlend(tone.withValues(alpha: pressed ? .24 : .07), k.c.card) : k.c.card, border: Border.all(color: has || hover || on ? tone : k.c.line), borderRadius: BorderRadius.circular(4)),
        child: Stack(clipBehavior: Clip.none, children: [
          Align(alignment: k.low ? Alignment.topLeft : Alignment.centerLeft, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [T(c.t, em: k.low ? .875 : 1.125, b: true, lh: k.low ? 1.35 : 1.4, lines: 2), if (c.b != null) T(c.b!, em: k.low ? .8125 : .9375, color: k.c.ink2)])),
          if (has) Positioned(right: k.low ? -22 : -36, top: 0, bottom: k.low ? null : 0, child: Align(alignment: k.low ? Alignment.topRight : Alignment.centerRight, child: Text(c.c!, style: k.text(k.low ? 1.125 : 1.5, b: true, color: num, lh: 1.2)))),
        ]))));
    }
    final hh = k.low ? 8 + k.line(1) + 4 + 2 : _head(k, false);
    Widget head(String g, Color tone) => Container(height: hh, padding: EdgeInsets.only(bottom: k.low ? 4 : 8), alignment: Alignment.bottomLeft, decoration: BoxDecoration(border: Border(bottom: BorderSide(color: tone, width: 2))), child: Semantics(header: true, child: T(g, b: true)));
    if (k.low) {
      // 名前が 2 行になる札があるときだけ、その段を高くする
      final w = box.w - 32, cols = math.max(1, ((w + 6) / (108 * k.s + 6)).floor()), cw = (w - 6 * (cols - 1)) / cols, one = math.max(64.0, 16 + k.line(.875, 1.35) + k.line(.8125)), two = math.max(64.0, 16 + 2 * k.line(.875, 1.35) + k.line(.8125));
      bool long(X x) { final c = show(x, s); return k.measure(c.t, .875, b: true) > cw - ((c.c ?? '').isEmpty ? 18 : 40); }
      return [SliverPadding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), sliver: SliverList.list(children: [for (final (g, xs) in gs) Padding(padding: const EdgeInsets.only(bottom: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (g != null) ...[head(g, tone?.call(g) ?? k.c.acc), const SizedBox(height: 8)],
        for (var r = 0; r < xs.length; r += cols) Padding(padding: EdgeInsets.only(top: r == 0 ? 0 : 6), child: Row(spacing: 6, children: [for (final x in xs.skip(r).take(cols)) SizedBox(width: cw, child: card(x, tone?.call(g ?? '') ?? k.c.acc, xs.skip(r).take(cols).any(long) ? two : one))])),
      ]))]))];
    }
    final rows = gs.fold(0, (n, g) => math.max(n, g.$2.length)), room = math.min(640.0, box.h - 20 - 24 - hh - 12), cw = (box.w - k.mx * 2 - 20 * (gs.length - 1)) / gs.length - 34, tall = l.any((x) { final c = show(x, s); return k.measure(c.t, 1.125, b: true) > cw - ((c.c ?? '').isEmpty ? 0 : 36); }), h = math.max(math.max(60.0, (tall ? 2 : 1) * k.line(1.125, 1.4) + k.line(.9375) + 12), (room - 8 * (rows - 1)) / rows);
    return [SliverPadding(padding: EdgeInsets.fromLTRB(k.mx, 20, k.mx, 24), sliver: SliverToBoxAdapter(child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 20, children: [for (final (g, xs) in gs) Expanded(child: Semantics(container: true, explicitChildNodes: true, child: FocusTraversalGroup(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (g != null) ...[head(g, tone?.call(g) ?? k.c.acc), const SizedBox(height: 12)], for (final (n, x) in xs.indexed) Padding(padding: EdgeInsets.only(top: n == 0 ? 0 : 8), child: card(x, tone?.call(g ?? '') ?? k.c.acc, h))]))))])))];
  }
}

String _say(Km2Cell c, [String? call]) => [if (c.unread) 'まだ見ていない', call ?? c.t, if (call == null) ?c.b, ?c.m, if (c.c != null) '数 ${c.c}', ?c.e].where((t) => t.isNotEmpty).join('、');

class _Cols {
  const _Cols({required this.name, required this.no, required this.mark, required this.end, required this.b, required this.d, required this.pic});
  final double name, no, mark, end, pic;
  final bool b, d;
}

/// まとまりの見出し。送っても上に残る
class _Head extends SliverPersistentHeaderDelegate {
  const _Head(this.h, this.t, this.pad, this.thin, this.k);
  final double h, pad;
  final String t;
  final bool thin;
  final Km2Look k;
  @override
  double get minExtent => h;
  @override
  double get maxExtent => h;
  @override
  Widget build(BuildContext context, double shrink, bool over) => ColoredBox(color: k.c.bg, child: Padding(padding: EdgeInsets.symmetric(horizontal: pad), child: Container(alignment: Alignment.bottomLeft, padding: EdgeInsets.only(bottom: thin && k.low ? 6 : 8), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: k.c.ink, width: 2))), child: Semantics(header: true, child: T(t, b: true)))));
  @override
  bool shouldRebuild(_Head o) => o.t != t || o.h != h || o.k != k || o.pad != pad;
}

class _RowView<S> extends StatelessWidget {
  const _RowView({super.key, required this.core, required this.id, required this.cell, required this.cols, required this.thin, required this.pad, required this.marks, required this.current, required this.next, required this.onTap, required this.at, this.edit});
  final Km2Core<S> core;
  final Km2Ctx<S> at;
  final String id;
  final Km2Cell cell;
  final _Cols cols;
  final bool thin, marks, current;
  final double pad;
  final String? next;
  final VoidCallback onTap;
  final Km2Value<S>? edit;
  @override
  Widget build(BuildContext context) {
    final k = context.km2, c = k.c, picked = (core.many ?? const []).contains(id), on = picked || core.sel == id, left = marks ? 34.0 * k.s.clamp(1, 1.4) : 0.0, lap = math.min(pad, thin ? 22.0 : 12.0);
    final ink = cell.live ? c.acc : (cell.off ? c.ink2 : c.ink), strong = cell.unread || cell.live, plain = !cols.d && !strong;
    final mark = cell.c != null && cell.c!.isNotEmpty ? Km2Count(cell.c!) : (cell.m == null || cell.m!.isEmpty ? null : T(cell.m!, em: .875, b: true, color: c.acc));
    final pic = cols.pic == 0 ? null : SizedBox(width: thin ? cols.pic * .8 : cols.pic, height: thin ? cols.pic * .8 : cols.pic, child: ClipRRect(borderRadius: BorderRadius.circular(2), child: cell.pic));
    final no = cols.no == 0 ? null : SizedBox(width: cols.no, child: T(cell.no ?? '', align: TextAlign.right, color: cell.live ? c.acc : c.ink2, b: cell.live));
    final end = cols.end == 0 ? null : (edit == null ? T(cell.e ?? '', color: c.ink2, align: TextAlign.right) : T(cell.e ?? '', em: 1.125, b: true, align: TextAlign.right));
    final body = thin
        ? Row(children: [if (pic != null) Padding(padding: const EdgeInsets.only(right: 12), child: pic), if (no != null) Padding(padding: const EdgeInsets.only(right: 12), child: no), Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: T(cell.t, b: true, color: ink, strike: cell.off)), const SizedBox(width: 12), if (next != null) Row(children: [T('次へ', em: .875, b: true, color: c.acc), Km2Icon(Km2Icons.chevronDown, size: 16, color: c.acc)]) else ?end]),
            if (cols.b) Row(children: [Expanded(child: T(cell.b ?? '', color: cell.unread ? c.ink : c.ink2, b: cell.unread, strike: cell.off)), if (mark != null) Padding(padding: const EdgeInsets.only(left: 12), child: mark)]),
          ]))])
        : LayoutBuilder(builder: (context, b) {
            final gap = 14.0, fixed = (pic == null ? 0 : cols.pic + gap) + (no == null ? 0 : cols.no + gap) + (cols.mark == 0 ? 0 : cols.mark + gap) + (end == null ? 0 : cols.end + gap), rest = math.max(0.0, b.maxWidth - fixed);
            final name = cols.b || cols.d ? math.min(cols.name, rest * .45) : rest, after = math.max(0.0, rest - (cols.b || cols.d ? name + gap : 0)), bw = cols.d ? math.min(k.measure(cell.b ?? '', 1, b: cell.unread) + 1, after) : after, dw = after - bw - gap;
            return Row(children: [
              if (pic != null) Padding(padding: EdgeInsets.only(right: gap), child: pic), if (no != null) Padding(padding: EdgeInsets.only(right: gap), child: no),
              SizedBox(width: name, child: T(cell.t, b: strong || plain, color: ink, strike: cell.off)),
              if (cols.b || cols.d) SizedBox(width: gap), if (cols.b) SizedBox(width: bw, child: T(cell.b ?? '', b: cell.unread, color: cell.unread || cols.d ? ink : c.ink2, strike: cell.off)), if (cols.d) ...[SizedBox(width: math.min(gap, math.max(0, after - bw))), SizedBox(width: math.max(0, dw), child: dw < 24 ? null : T(cell.d ?? '', em: .9375, color: c.ink2))],
              if (cols.mark > 0) Padding(padding: EdgeInsets.only(left: gap), child: SizedBox(width: cols.mark, child: Align(alignment: Alignment.centerLeft, child: mark))), if (end != null) Padding(padding: EdgeInsets.only(left: gap), child: SizedBox(width: cols.end, child: end)),
            ]);
          });
    final line = Positioned(left: lap, right: lap, bottom: 0, child: SizedBox(height: 1, child: ColoredBox(color: c.line)));
    if (edit != null) return Padding(padding: EdgeInsets.symmetric(horizontal: pad - lap), child: Stack(children: [line, Positioned.fill(child: Padding(padding: EdgeInsets.symmetric(horizontal: lap), child: thin ? Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [Expanded(child: body), Km2Control(core, at, id, edit!, who: cell.t, small: true, bold: true, room: 220)])) : Row(spacing: 12, children: [Expanded(child: body), Km2Control(core, at, id, edit!, who: cell.t, small: true, bold: true, room: 220)])))]));
    return Padding(padding: EdgeInsets.symmetric(horizontal: pad - lap), child: Stack(clipBehavior: Clip.none, children: [
      line,
      Positioned.fill(child: Km2Anchor(core: core, id: id, child: Km2Tap(
        label: '${_say(cell)}${next == null ? '' : '、もう一度押すと次へ'}', current: current ? true : null, selected: on ? true : null, out: -1, onTap: onTap, onPress: k.touch && core.screen.many && core.many == null ? () => core.mark(id) : null,
        builder: (_, hover, pressed) => Container(
          decoration: BoxDecoration(color: on || current ? c.tint : (hover || pressed ? c.side : null), border: current ? Border(left: BorderSide(color: c.acc, width: 3)) : null),
          padding: EdgeInsets.fromLTRB(lap + left - (current ? 3 : 0), 0, lap, 1), child: body)))),
      if (cell.unread) Positioned(left: lap - (thin ? 13 : 16), top: 0, bottom: 0, child: Align(alignment: thin ? const Alignment(0, -.38) : Alignment.center, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: c.acc, shape: BoxShape.circle)))),
      if (marks) Positioned(left: lap - 12, top: 0, bottom: 1, width: 44, child: Km2Tap(label: '${cell.t}を選ぶ', toggled: picked, out: -6, onTap: () => core.mark(id, range: HardwareKeyboard.instance.isShiftPressed), builder: (_, hover, _) => Center(child: Container(width: 20, height: 20, decoration: BoxDecoration(color: picked ? c.acc : c.card, border: Border.all(color: picked || hover ? c.acc : c.ln), borderRadius: BorderRadius.circular(3)), child: picked ? Km2Icon(Km2Icons.check, size: 16, color: c.on) : null)))),
    ]));
  }
}

/// 触れるものの置き場所を、手元が知るための印
class Km2Anchor extends StatefulWidget {
  const Km2Anchor({super.key, required this.core, required this.id, required this.child});
  final Km2Core core;
  final String id;
  final Widget child;
  static final Map<Km2Core, Map<String, List<BuildContext>>> spots = {};
  @override
  State<Km2Anchor> createState() => _Km2AnchorState();
}

class _Km2AnchorState extends State<Km2Anchor> {
  String? at;
  void _put() { at = widget.id; ((Km2Anchor.spots[widget.core] ??= {})[at!] ??= []).add(context); }
  void _off() => Km2Anchor.spots[widget.core]?[at]?.remove(context);
  @override
  void initState() { super.initState(); _put(); }
  @override
  void didUpdateWidget(Km2Anchor o) { super.didUpdateWidget(o); if (o.id != widget.id) { _off(); _put(); } }
  @override
  void dispose() { _off(); super.dispose(); }
  @override
  Widget build(BuildContext context) => widget.child;
}
