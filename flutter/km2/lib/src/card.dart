import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'core.dart';
import 'icons.dart';
import 'list.dart';
import 'look.dart';
import 'model.dart';
import 'tap.dart';
import 'ui.dart';

/// 手元。触ったもののすぐ横に、直せる値とできることを出す。触ったものは隠さない。
/// スマホでは、画面の下に出す。絞る言葉も、スマホではここに出す
class Km2CardHost<S> extends StatefulWidget {
  const Km2CardHost({super.key, required this.core, required this.child});
  final Km2Core<S> core;
  final Widget child;
  @override
  State<Km2CardHost<S>> createState() => _Km2CardHostState<S>();
}

class _Km2CardHostState<S> extends State<Km2CardHost<S>> {
  final card = GlobalKey();
  final scope = FocusScopeNode(debugLabel: '手元', skipTraversal: false);
  Offset? pos, at;

  /// 置いたときの大きさ。大きくなっても、触ったものの側へは伸ばさない
  Size? base;
  bool above = false, before = false, moved = false;
  String? of;
  FocusNode? from;
  Km2Core<S> get core => widget.core;
  @override
  void dispose() { scope.dispose(); super.dispose(); }

  /// 触ったものの四角（この枠の中の座標）
  RenderBox? _of(String id) { final l = Km2Anchor.spots[core]?[id]?.where((c) => c.mounted).toList() ?? const []; if (l.isEmpty) return null; final b = l[math.min(core.nth, l.length - 1)].findRenderObject(); return b is RenderBox && b.hasSize && b.attached ? b : null; }
  Rect _rect(RenderBox me, RenderBox b) => me.globalToLocal(b.localToGlobal(Offset.zero)) & b.size;

  /// 横に長い行は、字のある所だけを「隠さない所」とする
  List<Rect> _letters(RenderBox me, RenderObject o) {
    final out = <Rect>[];
    void walk(RenderObject x) {
      if (x is RenderParagraph && x.hasSize) { final p = me.globalToLocal(x.localToGlobal(Offset.zero)); for (final b in x.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: x.text.toPlainText().length))) { out.add(b.toRect().shift(p)); } }
      x.visitChildren(walk);
    }
    walk(o);
    return out;
  }

  void _place() {
    if (!mounted || core.sel == null) return;
    final me = context.findRenderObject()! as RenderBox, b = card.currentContext?.findRenderObject() as RenderBox?, a = _of(core.sel!), k = context.km2;
    if (b == null || a == null || !b.hasSize) return;
    final r = _rect(me, a), size = Size(b.size.width, math.max(b.size.height, _need(k, core.thing(core.ctx, core.now, core.sel!)))), area = Offset.zero & me.size, wide = r.width > size.width * 1.4, left = core.pane == Km2Pane.open ? k.sideW + (core.two ? k.listW : 0) : 0.0, px = at?.dx ?? r.left + size.width / 2 + 24;
    final others = <Rect>[for (final e in (Km2Anchor.spots[core] ?? {}).entries) if (e.key != core.sel) if (_of(e.key) case final o?) if (_rect(me, o) case final q when q.overlaps(area)) if (q.width > size.width * 1.4) ..._letters(me, o) else q];
    double over(Rect p, Rect q) { final w = math.min(p.right, q.right) - math.max(p.left, q.left), h = math.min(p.bottom, q.bottom) - math.max(p.top, q.top); return w > 0 && h > 0 ? w * h / math.max(1, q.width * q.height) : 0; }
    Offset? best;
    var cost = double.infinity;
    final each = 1400 / math.max(6, others.length);
    void one(double x0, double y0) {
      final double x = x0.clamp(8.0, math.max(8.0, area.width - size.width - 8)).toDouble(), y = y0.clamp(8.0, math.max(8.0, area.height - size.height - 8)).toDouble();
      final p = Offset(x, y) & size, gx = math.max(0.0, math.max(p.left - r.right, r.left - p.right)), gy = math.max(0.0, math.max(p.top - r.bottom, r.top - p.bottom)), gap = math.sqrt(gx * gx + gy * gy);
      var n = over(p, r) > 0 ? 1e5 : 0.0;
      for (final o in others) { final f = over(p, o); if (f > 0) n += each * (f + .15); }
      n += gap * 3 + (gap - 12).abs() + (wide ? math.max(0, (p.center.dx - px).abs() - size.width / 2 + 40) * .5 : 0) + (r.left >= left && x < left ? 500 : 0);
      if (n < cost) { cost = n; best = p.topLeft; }
    }
    for (final x in [r.right + 12, r.left - size.width - 12, r.left, r.right - size.width, if (wide) px - size.width / 2]) { for (final y in [r.top, r.bottom - size.height, r.bottom + 12, r.top - size.height - 12]) { one(x, y); } }
    for (var x = 8.0; x < area.width - size.width; x += 36) { for (var y = 8.0; y < area.height - size.height; y += 30) { one(x, y); } }
    // どこに置いても隠れるなら、触ったものを上へ送って、下に場所を空ける
    if (cost >= 1e5 && !moved && core.main.hasClients && r.top > 16) { moved = true; final o = core.main.offset, to = math.min(core.main.position.maxScrollExtent, o + r.top - 8); if (to != o) { core.main.jumpTo(to); return SchedulerBinding.instance.addPostFrameCallback((_) => _place()); } }
    if (best != null) setState(() { pos = best; base = size; above = best!.dy + size.height <= r.top; before = best!.dx + size.width <= r.left; });
  }

  /// スマホでは、下から出した手元に、触ったものが隠れないところまで送る
  void _lift() {
    if (!mounted || core.sel == null || !core.main.hasClients) return;
    final me = context.findRenderObject()! as RenderBox, a = _of(core.sel!), b = card.currentContext?.findRenderObject() as RenderBox?;
    if (a == null || b == null) return;
    final r = _rect(me, a), end = me.size.height - b.size.height - 12, p = core.main.position;
    if (r.bottom > end) p.jumpTo((p.pixels + math.min(r.bottom - end, r.top - 8)).clamp(0, p.maxScrollExtent)); else if (r.top < 8) p.jumpTo((p.pixels + r.top - 8).clamp(0, p.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final k = context.km2, id = core.sel, sift = core.open == '*sift' && k.low, t = id == null ? null : core.thing(core.ctx, core.shown, id), now = id == null ? null : core.thing(core.ctx, core.now, id), show = t != null && now != null;
    if (id != of) {
      final was = of;
      of = id; pos = null; base = null; moved = false;
      if (id == null) { if (scope.hasFocus) from?.requestFocus(); from = null; }
      else if (was == null) {
        from = FocusManager.instance.primaryFocus;
        // キーボードで開いたときは、手元の中へ移る
        final keys = HardwareKeyboard.instance.logicalKeysPressed;
        if (keys.contains(LogicalKeyboardKey.enter) || keys.contains(LogicalKeyboardKey.space)) SchedulerBinding.instance.addPostFrameCallback((_) => SchedulerBinding.instance.addPostFrameCallback((_) { if (mounted) scope.traversalDescendants.where((n) => n.canRequestFocus).firstOrNull?.requestFocus(); }));
      }
      if (show && k.low) SchedulerBinding.instance.addPostFrameCallback((_) => _lift());
    }
    final open = show || sift;
    if (open && pos == null && !k.low) SchedulerBinding.instance.addPostFrameCallback((_) => _place());
    final body = !open ? null : FocusScope(node: scope, child: sift ? _sift(context, k) : _card(context, k, id!, t!, now!));
    // 主役の部品を作り直さないよう、開いていないときも同じ並びにしておく
    final main = Listener(key: const ValueKey('main'), onPointerDown: (e) => at = e.localPosition, child: NotificationListener<ScrollUpdateNotification>(onNotification: (n) { if (n.metrics.axis == Axis.vertical && core.sel != null && pos != null && !k.low && n.depth == 0) SchedulerBinding.instance.addPostFrameCallback((_) => _place()); return false; }, child: widget.child));
    if (k.low) return Column(children: [Expanded(key: const ValueKey('main'), child: main), if (body != null) Container(key: card, constraints: BoxConstraints(maxHeight: k.height * .62), decoration: BoxDecoration(color: k.c.card, border: Border(top: BorderSide(color: k.c.line)), boxShadow: [BoxShadow(color: Color(k.c.dark ? 0x99000000 : 0x2910183C), blurRadius: 20, offset: const Offset(0, -6))]), padding: const EdgeInsets.fromLTRB(16, 4, 16, 10), child: SingleChildScrollView(child: body))]);
    final w = open && show ? _width(k, now) : 0.0;
    return LayoutBuilder(builder: (context, b) => Stack(children: [
      Positioned.fill(key: const ValueKey('main'), child: main),
      if (body != null) Positioned(
        left: pos == null ? 0 : (before ? null : math.min(pos!.dx, math.max(8, b.maxWidth - w - 8))), right: pos != null && before ? b.maxWidth - pos!.dx - base!.width : null, top: pos == null ? 0 : (above ? null : pos!.dy), bottom: pos != null && above ? b.maxHeight - pos!.dy - base!.height : null,
        child: Opacity(opacity: pos == null ? 0 : 1, child: Container(key: card, width: w, constraints: BoxConstraints(maxHeight: b.maxHeight - 16), decoration: BoxDecoration(color: k.c.card, border: Border.all(color: k.c.line), borderRadius: BorderRadius.circular(4), boxShadow: [BoxShadow(color: Color(k.c.dark ? 0x99000000 : 0x3810183C), blurRadius: 28, offset: const Offset(0, 8)), if (!k.c.dark) const BoxShadow(color: Color(0x2410183C), blurRadius: 3, offset: Offset(0, 1))]), padding: const EdgeInsets.fromLTRB(16, 8, 16, 14), child: SingleChildScrollView(primary: false, child: body)))),
    ]));
  }

  // ---- 中身に合わせて幅を決める ----
  double _btn(Km2Look k, String t) => k.measure(t, .875, b: true) + 30;
  double _head0(Km2Look k, Km2Thing<S> t) => k.measure(t.name, 1.0625, b: true) + 14 + t.acts.fold(0.0, (n, a) => n + _btn(k, a.name) + 8) + (core.screen.many ? k.measure('ほかも選ぶ', .875, b: true) + 24 : 0) + math.max(36, k.touch ? 44 : 0);
  String _info(Km2Thing<S> t) => [for (final v in t.vals) if (v.ro) '${v.k} ${v.v}'].join('　');
  double _width(Km2Look k, Km2Thing<S> t) {
    final most = math.min(480.0 * k.s, k.w - 24) - 34, name = 4.8 * k.fs * k.s + 12;
    double ctl(Km2Value<S> v) => v.read != null ? (v.number ? 8 : 15) * k.fs * k.s : math.min(330 * k.s, v.opts.length > 8 ? 4.6 * k.fs * k.s + 2 * k.h + 2 : v.opts.fold(0.0, (n, o) => n + math.max(k.h, k.measure(o.short ?? o.t, 1, b: true) + 24)));
    final head = _head0(k, t), l = [for (final v in t.vals) if (!v.ro) name + ctl(v) + 1, head <= most ? head : 0.0, k.measure(_info(t), .875) + 1, if (t.acts.any((a) => a.check != null || a.wait > 0 || a.send != null)) 300.0 * k.s, 220.0 * k.s];
    return math.min(most, l.reduce(math.max)) + 34;
  }

  /// 確かめや、全部の候補を出したときの高さ。はじめから、その分の場所を見て置く
  double _need(Km2Look k, Km2Thing<S>? t) {
    if (t == null) return 0;
    var h = 0.0;
    for (final a in t.acts) { if (a.check case final q?) h = math.max(h, 24 + 44 + k.line(1) + q.facts.length * (k.line(.9375) + 8) + 2 * k.line(.9375) + 24 + k.go); }
    final v = t.vals.where((v) => !v.ro).toList(), most = v.where((v) => v.seq && v.opts.length > 8).fold(0.0, (n, v) => math.max(n, (v.opts.length / 6).ceil() * k.h + 6));
    return math.max(h, 24 + 44 + (_info(t).isEmpty ? 0 : k.line(.875) + 4) + v.length * (k.h + 8) + most);
  }

  Widget _top(Km2Look k, String name, List<Widget> more, VoidCallback off) => ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: Row(children: [Expanded(child: Semantics(header: true, child: T(name, em: 1.0625, b: true, lines: 2))), ...more, Transform.translate(offset: const Offset(8, 0), child: Km2IconButton(Km2Icons.dismiss, label: '閉じる', onTap: off))]));
  Widget _line(Km2Look k, String name, Widget child) => k.low && k.w / k.s < 330 ? Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ExcludeSemantics(child: T(name, em: .875, color: k.c.ink2)), child])) : Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [SizedBox(width: 4.8 * k.fs * k.s, child: ExcludeSemantics(child: T(name, em: .875, color: k.c.ink2, lines: 2))), const SizedBox(width: 12), Expanded(child: Align(alignment: Alignment.centerLeft, child: child))]));

  Widget _card(BuildContext context, Km2Look k, String id, Km2Thing<S> t, Km2Thing<S> now) {
    final at = core.ctx, block = Km2Block.of(context, core, at, id, bare: true), info = _info(t), trying = core.pv != null && core.pv!.key != 'in', up = _head0(k, now) <= (k.low ? k.w - 34 : math.min(480.0 * k.s, k.w - 24) - 33);
    final acts = block != null ? const <Widget>[] : [for (final (i, a) in now.acts.indexed) Padding(padding: EdgeInsets.only(right: up ? 8 : 0), child: Km2Button(a.name, em: up ? .875 : 1, height: up ? k.h - 4 : null, onTap: () => core.run(at, id, a), onSee: a.set == null || a.still || a.check != null || a.wait > 0 || a.send != null || a.wall != null || a.turn || k.touch ? null : (v) => v ? core.preview('a$id#$i', a.set) : core.preview(null)))];
    return Semantics(label: '手元', container: true, explicitChildNodes: true, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _top(k, t.name, [
        if (up) ...acts,
        if (trying) Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: CustomPaint(foregroundPainter: Km2Ring(k.c.acc, 3, 0, width: 1, dash: true), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 7), child: T('試し見', em: .8125, b: true, color: k.c.acc))))
        else if (at.screen.many && block == null) Km2Tap(label: 'ほかも選ぶ', onTap: () => core.mark(id), builder: (_, _, _) => Container(constraints: BoxConstraints(minHeight: k.touch ? 44 : 36), alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 8), child: T('ほかも選ぶ', em: .875, b: true, color: k.c.acc))),
      ], () => core.pick(null)),
      if (block != null) block else ...[
        if (info.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 4), child: T(info, em: .875, color: k.c.ink2, lines: null)),
        for (final (i, v) in now.vals.where((v) => !v.ro).indexed) _line(k, v.k, Km2Control(core, at, id, v, autofocus: i == 0 && v.read != null && !k.touch)),
        if (!up && acts.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 8, runSpacing: 8, children: acts)),
      ],
    ]));
  }

  Widget _sift(BuildContext context, Km2Look k) {
    final at = core.ctx, w = at.screen.now(core.now, core.arg);
    void off() { core.open = null; core.redraw(); }
    return Semantics(label: '絞る', container: true, explicitChildNodes: true, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _top(k, '絞る', [if (core.sifted > 0) Km2Button('絞りをやめる', em: .875, onTap: () => core.unsift(at))], off),
      T(at.screen.now(core.shown, core.arg).name, em: .875, color: k.c.ink2),
      for (final v in w.vals) if (v.turn) _line(k, v.k, Km2Control(core, at, '*', v, fill: true)),
      for (final v in at.screen.sift(core.now, core.arg)) _line(k, v.k, Km2Control(core, at, '~', v, fill: true)),
    ]));
  }
}
