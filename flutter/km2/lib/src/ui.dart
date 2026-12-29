import 'package:flutter/widgets.dart';
import 'core.dart';
import 'field.dart';
import 'icons.dart';
import 'look.dart';
import 'model.dart';
import 'tap.dart';

/// 直せる値を、その場で直せる形にする。候補が 8 つまでなら全部並べ、多いものと 1 行に収まらない順の値は − と ＋ にする
class Km2Control<S> extends StatelessWidget {
  const Km2Control(this.core, this.at, this.id, this.v, {super.key, this.small = false, this.bold = false, this.fill = false, this.room, this.autofocus = false, this.height, this.pad, this.who = ''});
  final Km2Core<S> core;
  final Km2Ctx<S> at;
  final String id;
  final Km2Value<S> v;
  final bool small, bold, fill, autofocus;
  final double? room, height, pad;

  /// 何の値か（読み上げで「あんパンの数」と言うため）
  final String who;
  String get _say => who.isEmpty ? v.k : '$whoの${v.k}';
  @override
  Widget build(BuildContext context) {
    final k = context.km2, key = '$id|${v.k}';
    if (v.ro) return T(v.v, b: true);
    if (v.read != null) {
      final e = core.err?.key == key ? core.err : null;
      return Km2Field(label: _say, value: e?.text ?? v.raw, error: e?.why, number: v.number, bold: true, autofocus: autofocus, width: v.number ? 8 * k.fs * k.s : (room == null ? 15 * k.fs * k.s : room!.clamp(0, 15 * k.fs * k.s)), height: height,
        onChanged: (t) => core.typing(at, key, v, t), onDone: (t) => core.wrote(at, id, v, t));
    }
    final i = v.opts.indexWhere((o) => o.t == v.v);
    if (room == null) return LayoutBuilder(builder: (context, b) => _pick(context, k, key, i, b.maxWidth));
    return _pick(context, k, key, i, room!);
  }

  Widget _pick(BuildContext context, Km2Look k, String key, int i, double room) {
    final cell = v.opts.fold(0.0, (a, o) { final w = k.measure(o.short ?? o.t, 1, b: true) + 8; return w > a ? w : a; });
    if (v.seq && (small || v.opts.length > 8 || cell * v.opts.length > room)) {
      final step = Km2Stepper(label: _say, value: v.v.isEmpty ? 'いろいろ' : v.v, onLess: i > 0 ? () => core.put(at, id, v, i - 1) : null, onMore: i >= 0 && i < v.opts.length - 1 ? () => core.put(at, id, v, i + 1) : null, open: core.open == key, onOpen: small ? null : () { core.open = core.open == key ? null : key; core.redraw(); }, width: small ? 2.6 * k.fs * k.s : null, bold: !small || bold, room: room);
      if (core.open != key) return UnconstrainedBox(alignment: Alignment.centerLeft, constrainedAxis: Axis.vertical, child: step);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [step, const SizedBox(height: 6), _chips(k, key, room)]);
    }
    return _chips(k, key, room);
  }

  Widget _chips(Km2Look k, String key, double room) => Km2Chips(label: _say, fill: fill, room: room, height: height, pad: pad, many: v.many,
      items: [for (final o in v.opts) Km2Chip(o.short ?? o.t, say: o.short == null ? null : o.t, on: v.many ? o.on : o.t == v.v, n: o.n, off: v.many && !o.on && o.n == 0)],
      see: core.pv == null || !core.pv!.key.startsWith('$key#') ? null : int.parse(core.pv!.key.substring(key.length + 1)),
      onSee: (n) => n == null ? core.preview(null) : core.preview('$key#$n', v.opts[n].set), onPick: (n) => core.put(at, id, v, n));
}

/// できることのボタンの並び
class Km2Acts<S> extends StatelessWidget {
  const Km2Acts(this.core, this.at, this.id, this.acts, {super.key, this.go = true, this.fill = true, this.before, this.height, this.after});
  final Km2Core<S> core;
  final Km2Ctx<S> at;
  final String id;
  final List<Km2Act<S>> acts;
  final bool go, fill;
  final double? height;
  final Km2Button? before, after;
  @override
  Widget build(BuildContext context) {
    final k = context.km2;
    final l = [for (final (i, a) in acts.indexed) (k.measure(a.name, 1, b: true).round() + 40, Km2Button(a.name, fill: fill, go: go && i == 0 && !a.sub, height: height ?? (fill ? k.go : null), onTap: () => core.run(at, id, a),
        onSee: a.set == null || a.still || a.check != null || a.wait > 0 || a.send != null || a.wall != null || a.turn || k.touch ? null : (v) => v ? core.preview('a$id#$i', a.set) : core.preview(null)))];
    if (!fill) return Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [?before, for (final (_, b) in l) b, ?after]);
    double w(Km2Button b) => k.measure(b.label, 1, b: true) + 30 + (b.icon == null ? 0 : 26) + (b.count > 0 ? 30 * k.s : 0) + 8;
    return LayoutBuilder(builder: (context, b) {
      final all = [?before, for (final (_, x) in l) x, ?after];
      // 1 行に入らない（字を大きくしているとき）は、縦に並べる
      if (all.length > 1 && all.fold(0.0, (n, x) => n + w(x)) > b.maxWidth) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: 8, children: [for (final (_, x) in l) x, ?before, ?after]);
      return _row(l);
    });
  }

  Widget _row(List<(int, Km2Button)> l) {
    return Row(children: [if (before != null) Padding(padding: const EdgeInsets.only(right: 8), child: before), for (final (i, (w, b)) in l.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(flex: w, child: b)], if (after != null) Padding(padding: const EdgeInsets.only(left: 8), child: after)]);
  }
}

/// 確かめ・待ち・進みぐあい・失敗。押した場所にそのまま出す（別の窓は開かない）
class Km2Block<S> extends StatelessWidget {
  const Km2Block._(this.core, this.child, this.bad, this.bare);
  final Km2Core<S> core;
  final Widget child;
  final bool bad, bare;

  /// いま出すものがなければ null。bare は、手元の中など、すでに囲みがある所
  static Widget? of<S>(BuildContext context, Km2Core<S> core, Km2Ctx<S> at, String id, {bool bare = false}) {
    final k = context.km2, c = k.c, a = core.ask, j = core.jobAt(at, id);
    Widget title(String t, [Km2IconData? i]) => Row(children: [if (i != null) Padding(padding: const EdgeInsets.only(right: 8), child: Km2Icon(i, color: c.redText)), Expanded(child: Km2Phrase(t, b: true))]);
    Widget text(String t) => Km2Phrase(t, em: .9375, color: c.ink2);
    // 押す言葉が 1 行に入れば横に、入らなければ縦に並べる
    Widget row(List<Km2Button> l) => LayoutBuilder(builder: (context, b) => l.fold(8.0, (n, x) => n + k.measure(x.label, 1, b: true) + 44) <= b.maxWidth ? Row(spacing: 8, children: [Expanded(child: l.first), ...l.skip(1)]) : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: l));
    if (a != null && a.id == id && a.w.id == at.spot.id) {
      final q = a.a.check!, col = q.facts.fold(0.0, (n, f) { final w = k.measure(f.$1, .9375) + 1; return w > n ? w : n; });
      return Km2Block._(core, Semantics(label: '確かめ', container: true, explicitChildNodes: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: 8, children: [
        title(q.q),
        for (final (n, v) in q.facts) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: col.clamp(0, 8 * k.fs * k.s), child: T(n, em: .9375, color: c.ink2, lines: 2)), const SizedBox(width: 14), Expanded(child: T(v, em: .9375, b: true, lines: null))]),
        if (q.note.isNotEmpty) text(q.note),
        row([Km2Button(q.yes, go: !q.red, red: q.red, onTap: () => core.run(at, id, a.a, ok: 1)), Km2Button(q.no, height: k.go, autofocus: true, onTap: () { core.ask = null; core.redraw(); })]),
      ])), false, bare);
    }
    if (j == null) return null;
    return switch (j.st) {
      Km2JobState.count => Km2Block._(core, Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: 8, children: [
          Semantics(liveRegion: true, child: title('${j.left} 秒後に${j.a.soon ?? j.a.name}')), Km2Progress1(1 - j.left / j.a.wait), text('この間なら、やめて直せます。'),
          row([Km2Button(j.a.stop, go: true, autofocus: true, onTap: () { core.drop(j); core.redraw(); }), Km2Button('すぐ${j.a.short ?? j.a.name}', height: k.go, onTap: () => core.fire(j))]),
        ]), false, bare),
      Km2JobState.run => j.show ? Km2Block._(core, Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: 8, children: [title(j.a.doing ?? j.a.name), ..._prog(k, j.p)]), false, bare) : Km2Button(j.a.name, go: true, fill: true, onTap: null),
      Km2JobState.fail => Km2Block._(core, Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: 8, children: [
          Semantics(liveRegion: true, child: title(j.a.failed ?? 'まだ終わっていません', Km2Icons.warning)), text('${j.why}。${j.a.keep ?? '中身は、このまま残っています'}。'),
          row([Km2Button('もう一度${j.a.short ?? j.a.name}', go: true, onTap: () => core.again(j)), Km2Button('あとにする', height: k.go, onTap: () { core.drop(j); core.redraw(); })]),
        ]), true, bare),
    };
  }

  static List<Widget> _prog(Km2Look k, Km2Progress? p) => [Km2Progress1(p == null ? null : (p.step - .5) / p.of), if (p != null) T('${p.of} つのうち ${p.step} つ目。${p.text}\nあと ${p.left < 1 ? 1 : p.left.round()} 秒くらい', em: .9375, color: k.c.ink2, lines: null)];
  static List<Widget> progress(Km2Look k, Km2Progress? p) => _prog(k, p);
  @override
  Widget build(BuildContext context) {
    final c = context.km2.c;
    if (bare) return Padding(padding: const EdgeInsets.only(top: 2), child: child);
    return Container(width: double.infinity, decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(4)), child: Container(padding: const EdgeInsets.fromLTRB(14, 12, 14, 14), decoration: BoxDecoration(border: Border(left: BorderSide(color: bad ? c.red : c.acc, width: 4))), child: child));
  }
}

/// 進みぐあいの棒。割合が分からないときは、動く棒にする
class Km2Progress1 extends StatefulWidget {
  const Km2Progress1(this.v, {super.key});
  final double? v;
  @override
  State<Km2Progress1> createState() => _Km2Progress1State();
}

class _Km2Progress1State extends State<Km2Progress1> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  @override
  void didChangeDependencies() { super.didChangeDependencies(); _run(); }
  @override
  void didUpdateWidget(Km2Progress1 o) { super.didUpdateWidget(o); _run(); }
  void _run() => widget.v == null && !context.km2.calm ? a.repeat() : a.stop();
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final c = context.km2.c;
    return SizedBox(height: 6, width: double.infinity, child: AnimatedBuilder(animation: a, builder: (_, _) => CustomPaint(painter: _Bar(c.line, c.mid, widget.v == null ? a.value * 1.35 - .35 : 0, widget.v ?? .35))));
  }
}

class _Bar extends CustomPainter {
  const _Bar(this.back, this.front, this.from, this.len);
  final Color back, front;
  final double from, len;
  @override
  void paint(Canvas canvas, Size s) { canvas.clipRect(Offset.zero & s); canvas.drawRect(Offset.zero & s, Paint()..color = back); canvas.drawRect(Rect.fromLTWH(s.width * from, 0, s.width * len, s.height), Paint()..color = front); }
  @override
  bool shouldRepaint(_Bar o) => o.from != from || o.len != len || o.front != front;
}

/// 割合の棒
class Km2Bar extends StatelessWidget {
  const Km2Bar(this.v, {super.key, this.color});

  /// 0〜100
  final double v;
  final Color? color;
  @override
  Widget build(BuildContext context) { final c = context.km2.c; return SizedBox(height: 6, width: double.infinity, child: CustomPaint(painter: _Bar(c.line, color ?? c.mid, 0, v / 100))); }
}
