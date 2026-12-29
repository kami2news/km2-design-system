import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'card.dart';
import 'core.dart';
import 'field.dart';
import 'icons.dart';
import 'look.dart';
import 'model.dart';
import 'tap.dart';
import 'ui.dart';

/// KM2 の外枠。帯（アプリの名前・行き先・戻す）と「いま」の面を持ち、主役は型が描く。
/// 広い画面では、一覧から開いても、左の面と一覧はそのまま残る
class Km2App<S> extends StatefulWidget {
  const Km2App(this.core, {super.key, this.touch});
  final Km2Core<S> core;

  /// 指で使う画面か。null なら端末から決める
  final bool? touch;
  @override
  State<Km2App<S>> createState() => _Km2AppState<S>();
}

class _Km2AppState<S> extends State<Km2App<S>> {
  final root = FocusNode(debugLabel: 'km2'), find = FocusNode(debugLabel: '探す');
  final area = GlobalKey();

  /// 帯の中の置き場所。キーで開いても、その操作の真下に出す
  final Map<String, GlobalKey> spots = {for (final k in ['*find', '*log', '*wall', '*more']) k: GlobalKey()};
  double _x(String? o) { final a = area.currentContext?.findRenderObject(), b = spots[o]?.currentContext?.findRenderObject(); return a is RenderBox && b is RenderBox && b.attached ? a.globalToLocal(b.localToGlobal(Offset.zero)).dx : 12; }
  Km2Core<S> get core => widget.core;
  @override
  void initState() { super.initState(); HardwareKeyboard.instance.addHandler(_keyed); core.addListener(_redraw); core.fields['pen'] ??= FocusNode(debugLabel: '書く所'); if (core.load != null && core.loading.isEmpty && core.used == false && core.pace == 1) WidgetsBinding.instance.addPostFrameCallback((_) => core.reload(first: true)); }
  @override
  void didUpdateWidget(Km2App<S> o) { super.didUpdateWidget(o); if (o.core != core) { o.core.removeListener(_redraw); core.addListener(_redraw); core.fields['pen'] ??= FocusNode(debugLabel: '書く所'); } }
  void _redraw() { if (mounted) setState(() {}); }
  @override
  void dispose() { HardwareKeyboard.instance.removeHandler(_keyed); core.removeListener(_redraw); root.dispose(); find.dispose(); super.dispose(); }

  // ---- キー ----
  bool _keyed(KeyEvent e) { if (e is KeyDownEvent) Km2Tap.keys = true; return false; }
  bool get _typing => FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>() != null || FocusManager.instance.primaryFocus?.context?.widget is EditableText;
  void _find() { core.open = '*find'; core.sel = null; core.redraw(); WidgetsBinding.instance.addPostFrameCallback((_) => find.requestFocus()); }

  /// 次に押す所。紺のボタンは 1 画面に 1 つなので、キーも 1 つで済む
  Km2Act<S>? get _go { final s = core.now, a = core.screen.now(s, core.arg).acts.firstOrNull; return core.many != null ? core.bunch(core.ctx, s).acts.firstOrNull : (a == null || a.sub ? null : a); }
  KeyEventResult _key(FocusNode n, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final h = HardwareKeyboard.instance, cmd = h.isControlPressed || h.isMetaPressed, key = e.logicalKey, typing = _typing;
    if (key == LogicalKeyboardKey.escape) {
      if (core.ask != null) { core.ask = null; core.redraw(); } else if (core.open != null) { core.open = null; core.pv = null; core.redraw(); } else if (core.sel != null) { core.pick(null); } else if (core.many != null) { core.many = null; core.redraw(); } else if (core.pane == Km2Pane.full && core.on) { core.pane = Km2Pane.line; } else if (core.path.isNotEmpty) { core.leave(); } else { return KeyEventResult.ignored; }
      return KeyEventResult.handled;
    }
    if (cmd && key == LogicalKeyboardKey.enter) {
      if (typing) { root.requestFocus(); }
      WidgetsBinding.instance.addPostFrameCallback((_) { final a = _go; if (a != null && core.ask == null && core.jobAt(core.ctx, '*') == null) core.run(core.ctx, core.many != null ? '+' : '*', a); });
      core.redraw();
      return KeyEventResult.handled;
    }
    if (cmd && key == LogicalKeyboardKey.keyK || !typing && !cmd && key == LogicalKeyboardKey.slash) { _find(); return KeyEventResult.handled; }
    if (typing) return KeyEventResult.ignored;
    if (cmd && key == LogicalKeyboardKey.keyZ) { h.isShiftPressed ? core.go(core.cur + 1) : core.undo(); return KeyEventResult.handled; }
    if (cmd && key == LogicalKeyboardKey.keyY) { core.go(core.cur + 1); return KeyEventResult.handled; }
    final d = switch (key) { LogicalKeyboardKey.arrowUp => TraversalDirection.up, LogicalKeyboardKey.arrowDown => TraversalDirection.down, LogicalKeyboardKey.arrowLeft => TraversalDirection.left, LogicalKeyboardKey.arrowRight => TraversalDirection.right, _ => null };
    if (d == null) return KeyEventResult.ignored;
    // 隣に残した一覧では、上下の矢印で次を開く
    if (core.two && core.beside.hasClients && (d == TraversalDirection.up || d == TraversalDirection.down) && _inList(FocusManager.instance.primaryFocus)) {
      final c = core.beside0!, l = c.screen.order(core.now, null), i = l.indexOf(core.arg ?? '') + (d == TraversalDirection.down ? 1 : -1);
      if (i >= 0 && i < l.length) core.enter(core.step!.screen, l[i]);
      return KeyEventResult.handled;
    }
    return FocusManager.instance.primaryFocus?.focusInDirection(d) ?? false ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  bool _inList(FocusNode? f) { var y = false; f?.context?.visitAncestorElements((e) { if (e.widget is _ListPane) { y = true; return false; } return true; }); return y; }

  @override
  Widget build(BuildContext context) => Km2Theme(dark: core.darkSet, big: core.big, touch: widget.touch, child: Builder(builder: (context) {
    final k = context.km2;
    core.look = k;
    return PopScope(canPop: core.path.isEmpty && core.open == null && core.sel == null, onPopInvokedWithResult: (did, _) { if (!did) { core.open != null || core.sel != null ? core.pick(null) : core.leave(); } },
      child: FocusScope(child: Focus(focusNode: root, autofocus: true, onKeyEvent: _key, child: DefaultTextStyle(style: k.text(1), child: Listener(onPointerDown: (_) => Km2Tap.keys = false, child: ColoredBox(color: k.c.bg, child: Semantics(label: core.spoken, liveRegion: core.spoken.isNotEmpty, container: true, explicitChildNodes: true, child: SafeArea(child: LayoutBuilder(builder: (context, b) => _frame(context, k, b.biggest))))))))));
  }));

  Widget _frame(BuildContext context, Km2Look k, Size size) {
    final w0 = core.loading['*'], full = core.on && core.pane == Km2Pane.full, band = _Band<S>(core: core, onFind: _find, spots: spots);
    final strips = Column(mainAxisSize: MainAxisSize.min, children: [..._strips(k)]);
    final body = k.low ? _phone(context, k, w0, full) : _desk(context, k, w0, full);
    final pop = _pop(k, size);
    return Stack(key: area, children: [
      Positioned.fill(child: Column(children: [if (!k.low && !full) ...[band, strips], Expanded(child: body), if (k.low && !full) ...[strips, band]])),
      if (pop != null) ...[
        Positioned.fill(child: ExcludeSemantics(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () { core.open = null; core.pv = null; core.redraw(); }))),
        k.low ? (core.open == '*find' ? Positioned(left: 0, right: 0, top: 0, child: pop) : Positioned(left: 12, right: 12, bottom: k.bar + 4, child: pop)) : Positioned(top: k.bar + 4, left: math.max(12, math.min(_x(core.open), size.width - (core.open == '*find' ? 520 : 360) - 24)), width: core.open == '*find' ? 520 : 360, child: pop),
      ],
      if (full) Positioned(right: 20, bottom: 20, child: Row(spacing: 8, children: [if (_go case final a?) Km2Button(a.name, go: true, onTap: () => core.run(core.ctx, '*', a)), Km2Button('もとの表示', icon: Km2Icons.collapse, height: 44, onTap: () => core.pane = Km2Pane.line)])),
    ]);
  }

  // ---- 帯のそばの 1 行 ----
  List<Widget> _strips(Km2Look k) {
    Widget strip(Km2IconData i, String t, [List<Widget> more = const []]) => Container(color: k.c.dark ? const Color(0xFF4A4E57) : k.c.ink, padding: EdgeInsets.symmetric(horizontal: k.low ? 16 : 24, vertical: 5), child: Semantics(liveRegion: true, child: Row(children: [Km2Icon(i, color: const Color(0xFFFFFFFF)), const SizedBox(width: 8), Expanded(child: T(t, em: .875, color: const Color(0xFFFFFFFF), lines: 2)), ...more])));
    Widget b(String t, VoidCallback f) => Padding(padding: const EdgeInsets.only(left: 8), child: Km2Tap(label: t, onTap: f, builder: (_, _, _) => Container(constraints: BoxConstraints(minHeight: k.touch ? 44 : 28), padding: const EdgeInsets.symmetric(horizontal: 10), alignment: Alignment.center, decoration: BoxDecoration(border: Border.all(color: const Color(0xFFFFFFFF)), borderRadius: BorderRadius.circular(4)), child: T(t, em: .875, b: true, color: const Color(0xFFFFFFFF)))));
    final away = core.jobs.where((j) => !core.isHere(j.w) && (j.st != Km2JobState.run || j.show)).toList(), j = away.where((j) => j.st == Km2JobState.fail).firstOrNull ?? away.firstOrNull;
    return [
      if (core.net == Km2Net.off) strip(Km2Icons.offline, 'つながっていません。${core.unsent > 0 ? '${core.unsent} 件は、つながったら送ります' : '変えたことは残ります'}') else if (core.sent > 0) strip(Km2Icons.check, 'つながりました。${core.sent} 件を送りました'),
      if (j != null) strip(j.st == Km2JobState.fail ? Km2Icons.warning : (j.st == Km2JobState.run ? Km2Icons.sync : Km2Icons.clock), '${switch (j.st) { Km2JobState.fail => j.a.failed ?? 'まだ終わっていません', Km2JobState.run => j.a.doing ?? j.a.name, Km2JobState.count => '${j.left} 秒後に${j.a.soon ?? j.a.name}' }}${away.length > 1 ? '、ほかに ${away.length - 1} 件' : ''}', [if (j.st == Km2JobState.count) b('やめる', () { core.drop(j); core.redraw(); }), b('見る', () => core.toJob(j))]),
    ];
  }

  // ---- 帯から開くもの ----
  Widget? _pop(Km2Look k, Size size) {
    final o = core.open;
    if (o == null || o[0] != '*' || o.contains('|') || o == '*sift') return null;
    Widget box(Widget child) => Container(constraints: BoxConstraints(maxHeight: math.min(420 * k.s, size.height * .7)), decoration: BoxDecoration(color: k.c.card, border: Border.all(color: k.c.line), borderRadius: BorderRadius.circular(4), boxShadow: [BoxShadow(color: Color(k.c.dark ? 0x99000000 : 0x3310183C), blurRadius: 20, offset: const Offset(0, 6))]), padding: const EdgeInsets.all(4), child: child);
    Widget item(String t, VoidCallback? f, {bool on = false, String? lead, Km2IconData? icon, String? tail, String? more, int n = 0}) => Km2Tap(label: [t, ?more, ?tail].join('、'), selected: on ? true : null, out: -2, onTap: f, builder: (_, hover, _) => Container(constraints: BoxConstraints(minHeight: k.touch ? 44 : 40), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: on || hover ? k.c.tint : null, borderRadius: BorderRadius.circular(3)), child: Row(children: [
      if (lead != null) SizedBox(width: 3.2 * k.fs * k.s, child: T(lead, em: .875, color: k.c.ink2)), if (icon != null) Padding(padding: const EdgeInsets.only(right: 14), child: Km2Icon(icon, color: k.c.ink2)),
      Expanded(flex: 3, child: T(t, b: on || more != null, color: f == null ? k.c.ink2 : k.c.ink)), if (more != null) Expanded(flex: 2, child: Padding(padding: const EdgeInsets.only(left: 12), child: T(more, em: .875, color: k.c.ink2))), if (n > 0) Km2Count(n), if (tail != null) Padding(padding: const EdgeInsets.only(left: 12), child: T(tail, em: .875, color: k.c.ink2))])));
    Widget note(String b, String t) => Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (b.isNotEmpty) Km2Phrase(b, em: .9375, b: true), Km2Phrase(t, em: .9375, color: k.c.ink2)]));
    switch (o) {
      case '*log':
        return box(ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [for (var i = core.past.length - 1; i >= core.floor; i--) item(i == 0 ? 'はじめ' : core.past[i].said, () => core.go(i), on: i == core.cur, lead: core.past[i].time), if (core.floor > 0) note('', 'これより前には戻せません。${core.past[core.floor].wall}')]));
      case '*wall':
        final e = core.here;
        return box(Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [note('これより前には戻せません', e.wall ?? ''), if (e.back case final b?) ...[Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Km2Button(b.name, onTap: () { core.open = null; core.run(core.ctx, '*', b); })), if (b.note != null) note('', b.note!)]]));
      case '*more':
        final d = _Band.dests(core), rest = d.where((x) => !_Band.shown(core, k).contains(x)).toList();
        return box(ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [for (final x in rest) item(x.name, () => core.visit(x.id), on: core.view == x.id, icon: x.icon, n: x.n), if (k.low) ...[Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 4), color: k.c.line), if (!_Band.fit(core, k).find) item('探す', _find, icon: Km2Icons.search), item('変えた記録', core.cur > 0 ? () { core.open = '*log'; core.redraw(); } : null, icon: Km2Icons.history), item('やり直す', core.canRedo ? () => core.go(core.cur + 1) : null, icon: Km2Icons.redo)]]));
      case '*find':
        final l = core.find(core.word), m = 8;
        return box(Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Km2Field(label: '探す', value: core.word, node: find, hint: '名前や値で探す', height: 44, icon: Km2Icon(Km2Icons.search, color: k.c.ink2), onChanged: (t) { core.word = t; core.redraw(); }, onEnter: (_) { if (l.isNotEmpty) l.first.go(); }),
          const SizedBox(height: 4),
          Flexible(child: ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [
            for (final (i, h) in l.take(m).indexed) item(h.n, h.go, on: i == 0, more: h.d.isEmpty ? null : h.d, tail: h.w),
            if (l.length > m) note('', 'ほかに ${l.length - m} 件。言葉を足すと絞れます'), if (core.word.isNotEmpty && l.isEmpty) note('「${core.word}」は見つかりません', '短くするか、ほかの言い方で探してください'), if (core.word.isEmpty) note('', '${core.screens.map((x) => x.name).join('・')}の中から探します'),
          ])),
        ]));
    }
    return null;
  }

  // ---- 広い画面 ----
  Widget _desk(BuildContext context, Km2Look k, ({bool show, String? why, bool first, Km2Progress? p})? w0, bool full) {
    if (!core.on) return SingleChildScrollView(controller: core.main, child: Km2Auto<S>(core));
    final two = core.beside0, at = two ?? core.ctx, line = core.pane == Km2Pane.line;
    Widget main() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (two != null) _Head<S>(core: core), Expanded(child: _slot(context, k, w0)), if (core.many == null && w0 == null) Km2PenBox<S>(core)]);
    if (full) return main();
    final list = two == null ? null : _ListPane(child: LayoutBuilder(builder: (context, b) {
      final s = core.shown, l = two.screen.order(s, null);
      if (l.isEmpty) return Padding(padding: const EdgeInsets.all(20), child: T('当てはまるものがありません', color: k.c.ink2, lines: null));
      return Semantics(label: 'もとの一覧', container: true, explicitChildNodes: true, child: CustomScrollView(controller: core.beside, slivers: two.screen.draw(context, core, s, null, Km2Box(b.maxWidth, b.maxHeight, thin: true, current: core.arg))));
    }));
    final rule = BorderSide(color: k.c.line);
    final right = Expanded(child: list == null ? main() : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Container(width: k.listW, decoration: BoxDecoration(border: Border(right: rule)), child: list), Expanded(child: main())]));
    final stage = line ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Container(decoration: BoxDecoration(color: k.c.side, border: Border(bottom: rule)), child: _Side<S>(core: core, at: at, form: _SideForm.line)), right])
        : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Container(width: k.sideW, decoration: BoxDecoration(color: k.c.side, border: Border(right: rule)), child: _Side<S>(core: core, at: at, form: _SideForm.panel)), right]);
    return Km2CardHost<S>(core: core, child: stage);
  }

  Widget _slot(BuildContext context, Km2Look k, ({bool show, String? why, bool first, Km2Progress? p})? w0) => LayoutBuilder(builder: (context, b) {
    final st = _state0(k, w0);
    if (st != null) return SingleChildScrollView(controller: core.main, child: ConstrainedBox(constraints: BoxConstraints(minHeight: b.maxHeight), child: Center(child: st)));
    final s = core.seen, two = core.two, rows = two ? core.screen.side(s, core.arg, two: true) : const <Km2Row>[];
    final v = CustomScrollView(controller: core.main, slivers: [...core.screen.draw(context, core, s, core.arg, Km2Box(b.maxWidth, b.maxHeight)), if (rows.isNotEmpty) SliverToBoxAdapter(child: Container(margin: EdgeInsets.fromLTRB(k.mx, 0, k.mx, 28), decoration: BoxDecoration(border: Border(top: BorderSide(color: k.c.line))), child: Km2Rows<S>(core, core.ctx, rows, pad: 0)))]);
    return IgnorePointer(ignoring: core.jobs.any((j) => j.st == Km2JobState.run && j.show && core.isHere(j.w)), child: Opacity(opacity: core.leaving ? .45 : 1, child: v));
  });

  /// 開いている途中・開けない・何もない。主役の場所に、理由と、次にできることを出す
  Widget? _state0(Km2Look k, ({bool show, String? why, bool first, Km2Progress? p})? w) {
    Widget box(String t, String text, List<Widget> acts, {Km2IconData? icon, List<Widget> more = const []}) => Container(width: 440 * k.s, padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
      Row(children: [if (icon != null) Padding(padding: const EdgeInsets.only(right: 10), child: Km2Icon(icon, color: k.c.redText)), Expanded(child: Semantics(header: true, child: T(t, em: 1.375, b: true, lines: null, lh: 1.4)))]), if (text.isNotEmpty) Km2Phrase(text, color: k.c.ink2), ...more, if (acts.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: acts)]));
    if (w != null) {
      if (w.why == null) return w.show ? box('開いています', '', const [], more: Km2Block.progress(k, w.p)) : const SizedBox();
      return box('開けませんでした', '${w.why}。${w.first ? '' : '前に開いたときの中身なら、見られます。'}', [Km2Button('もう一度開く', go: true, onTap: () => core.reload(first: w.first)), if (!w.first) Km2Button('前の中身を見る', height: k.go, onTap: () { core.loading.remove('*'); core.redraw(); })], icon: Km2Icons.warning);
    }
    if (core.gone(core.seen)) return box('この時は、まだありません', '', const []);
    if (core.screen.empty(core.seen, core.arg) case final e?) return box(e.title, e.text, [if (e.act case final a?) Km2Button(a.name, go: true, onTap: () => core.run(core.ctx, '*', a))]);
    if (core.sifted > 0 && core.screen.things(core.seen, core.arg).isEmpty) return box('当てはまるものがありません', '絞る言葉を減らすと、出てきます。', [Km2Button('絞りをやめる', go: true, onTap: () => core.unsift(core.ctx))]);
    return null;
  }

  // ---- スマホ: 状態 → 主役 → 内訳 の順に縦へ。次に押す所と帯は、親指の届く下に固定 ----
  Widget _phone(BuildContext context, Km2Look k, ({bool show, String? why, bool first, Km2Progress? p})? w0, bool full) {
    if (!core.on) return SingleChildScrollView(controller: core.main, child: Km2Auto<S>(core));
    final at = core.ctx, deep = core.path.isNotEmpty, st = _state0(k, w0), rule = BorderSide(color: k.c.line);
    final foot = core.sel != null || core.open == '*sift' ? null : _Side.foot(context, core, at, st != null);
    return Km2CardHost<S>(core: core, child: Column(children: [
      Expanded(child: LayoutBuilder(builder: (context, b) {
        final s = core.seen, rows = st != null ? const <Km2Row>[] : core.screen.side(s, core.arg, low: true), h = math.max(b.maxHeight * .6, b.maxHeight - 110 - (rows.isEmpty ? 0 : 104));
        return CustomScrollView(controller: core.main, slivers: [
          if (deep && !full) SliverPersistentHeader(pinned: true, delegate: _Back(core.path.length > 1 ? core.deep[core.path[core.path.length - 2].screen]!.name : core.screens.firstWhere((x) => x.id == core.view).name, core.screen.now(core.now, core.arg).name, k, core.leave, core.screen.solo ? () => core.pane = Km2Pane.full : null)),
          if (!full) SliverToBoxAdapter(child: Container(decoration: BoxDecoration(border: Border(bottom: rule)), padding: EdgeInsets.fromLTRB(16, deep ? 4 : 14, 16, 12), child: _Side.state(context, core, at))),
          if (st != null) SliverToBoxAdapter(child: ConstrainedBox(constraints: BoxConstraints(minHeight: b.maxHeight * .5), child: Center(child: st))) else ...core.screen.draw(context, core, s, core.arg, Km2Box(b.maxWidth, h, low: true, thin: true)),
          if (rows.isNotEmpty) SliverToBoxAdapter(child: Container(decoration: BoxDecoration(border: Border(top: rule)), child: Km2Rows<S>(core, at, rows, pad: 16))),
        ]);
      })),
      if (foot != null && !full) Container(decoration: BoxDecoration(color: k.c.bg, border: Border(top: rule)), padding: const EdgeInsets.fromLTRB(16, 10, 16, 10), constraints: BoxConstraints(maxHeight: k.height * .62), child: SingleChildScrollView(primary: false, child: foot)),
      if (st == null && core.many == null) Km2PenBox<S>(core),
    ]));
  }
}

class _ListPane extends StatelessWidget {
  const _ListPane({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}

/// スマホの、戻る先と題名。いつも上に残る
class _Back extends SliverPersistentHeaderDelegate {
  const _Back(this.to, this.title, this.k, this.onTap, this.onSolo);
  final String to, title;
  final Km2Look k;
  final VoidCallback onTap;
  final VoidCallback? onSolo;
  @override
  double get minExtent => math.max(48, k.line(1) + 16);
  @override
  double get maxExtent => minExtent;
  @override
  Widget build(BuildContext context, double shrink, bool over) => Container(height: maxExtent, decoration: BoxDecoration(color: k.c.bg, border: over ? Border(bottom: BorderSide(color: k.c.line)) : null), padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [Km2BackTo(to, onTap: onTap), const SizedBox(width: 12), Expanded(child: over ? ExcludeSemantics(child: T(title, b: true)) : const SizedBox()), if (onSolo != null) Km2IconButton(Km2Icons.expand, label: '主役だけにする', onTap: onSolo)]));
  @override
  bool shouldRebuild(_Back o) => o.to != to || o.title != title || o.k != k;
}

/// 戻る所。矢印だけにせず、戻る先の名前を書く
class Km2BackTo extends StatelessWidget {
  const Km2BackTo(this.to, {super.key, required this.onTap});
  final String to;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) { final k = context.km2; return Km2Tap(label: '$toに戻る', onTap: onTap, out: -1, builder: (_, hover, _) => Container(height: k.touch ? 44 : 36 * k.s, padding: const EdgeInsets.only(left: 6, right: 10), decoration: BoxDecoration(color: hover ? k.c.tint : null, borderRadius: BorderRadius.circular(4)), child: Row(mainAxisSize: MainAxisSize.min, children: [Km2Icon(Km2Icons.arrowLeft, color: k.c.acc), const SizedBox(width: 6), T(to, b: true, color: k.c.acc)]))); }
}

/// 帯。何を触っても変わらない。行き先は主役の左端からはじまる
class _Band<S> extends StatelessWidget {
  const _Band({required this.core, required this.onFind, required this.spots});
  final Km2Core<S> core;
  final VoidCallback onFind;
  final Map<String, GlobalKey> spots;
  static List<({String id, String name, Km2IconData icon, int n})> dests<S>(Km2Core<S> core) => [for (final x in core.screens) (id: x.id, name: x.name, icon: x.icon, n: x.badge?.call(core.now) ?? 0), if (core.list) (id: 'list', name: '一覧', icon: Km2Icons.list, n: 0), (id: 'set', name: '設定', icon: Km2Icons.settings, n: 0)];
  // スマホの帯に並ぶ幅。入る数だけ出し、残りは「ほか」へ。字がとても大きいときは「探す」も「ほか」へ移す
  static double _tab(Km2Look k, String t) => math.max(k.w / k.s <= 360 ? 56.0 : 64.0, k.measure(t, .75, b: true) + 13) + 2;
  static double _tool(Km2Look k, String t) => math.max(k.w / k.s <= 360 ? 46.0 : 52.0, k.measure(t, .75) + 9);
  static ({int n, bool find}) fit<S>(Km2Core<S> core, Km2Look k) {
    final d = dests(core).where((x) => x.id != 'set').toList(), most = math.min(3, d.length);
    for (final find in [true, false]) {
      final room = k.w - 16 - _tab(k, 'ほか') - _tool(k, '戻す') - (find ? _tool(k, '探す') : 0);
      var n = 0, w = 0.0;
      while (n < most && w + _tab(k, d[n].name) <= room) { w += _tab(k, d[n].name); n++; }
      if (n >= 1 && (n >= 2 || !find || most < 2) || !find) return (n: n, find: find);
    }
    return (n: 0, find: false);
  }

  static List<({String id, String name, Km2IconData icon, int n})> shown<S>(Km2Core<S> core, Km2Look k) { final d = dests(core); return k.low ? d.where((x) => x.id != 'set').take(fit(core, k).n).toList() : d.take(6).toList(); }
  @override
  Widget build(BuildContext context) {
    final k = context.km2, c = k.c, all = dests(core), tabs = shown(core, k), rest = all.where((x) => !tabs.contains(x)).toList(), low = k.low;
    void pop(String o) { core.open = core.open == o ? null : o; core.pv = null; core.sel = null; core.redraw(); }
    Widget tab(String name, Km2IconData icon, int n, bool on, void Function(BuildContext) f, {bool? open, Key? key}) => Builder(key: key, builder: (x) => Km2Tap(label: n > 0 ? '$name、$n 件' : name, current: on ? true : null, expanded: open, out: -3, onTap: () => f(x), builder: (_, hover, _) {
      final ink = on ? (low ? c.acc : c.ink) : (hover ? c.ink : c.ink2);
      final inner = low ? Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [Column(mainAxisAlignment: MainAxisAlignment.center, children: [Km2Icon(icon, color: on ? c.acc : ink), SizedBox(height: 2 * k.s), T(name, em: .75, b: on, color: ink, lh: 1.33)]), if (n > 0) Positioned.fill(child: Align(alignment: Alignment.topCenter, child: Padding(padding: const EdgeInsets.only(top: 6), child: FractionalTranslation(translation: const Offset(.5, 0), child: Padding(padding: const EdgeInsets.only(left: 8), child: Km2Count(n, em: .6875))))))])
          : Row(mainAxisSize: MainAxisSize.min, children: [Km2Icon(icon, color: on ? c.acc : ink), const SizedBox(width: 8), T(name, b: on, color: ink), if (n > 0) Padding(padding: const EdgeInsets.only(left: 8), child: Km2Count(n))]);
      return Container(constraints: BoxConstraints(minWidth: low ? (k.w / k.s <= 360 ? 56 : 64) : 0), margin: EdgeInsets.only(right: low ? 2 : 0), padding: EdgeInsets.symmetric(horizontal: low ? 6 : 12),
        child: low ? Stack(alignment: Alignment.center, children: [inner, if (on) Positioned(left: 2, right: 2, top: 0, child: Container(height: 3, color: c.acc))]) : Stack(alignment: Alignment.center, children: [inner, if (on) Positioned(left: 0, right: 0, bottom: 0, child: Container(height: 3, color: c.acc))]));
    }));
    final nav = [for (final x in tabs) tab(x.name, x.icon, x.n, core.view == x.id, (_) => core.visit(x.id)), if (rest.isNotEmpty) tab('ほか', Km2Icons.more, rest.fold(0, (n, x) => n + x.n), rest.any((x) => x.id == core.view), (_) => pop('*more'), open: core.open == '*more', key: spots['*more'])];
    Widget tool(String t, Km2IconData i, void Function(BuildContext)? f, {String? say, bool? open, bool frame = false, double em = 1, double? width, Color? color, Key? key}) => Builder(key: key, builder: (x) => Km2Tap(label: say ?? t, expanded: open, out: -2, onTap: f == null ? null : () => f(x), builder: (_, hover, _) {
      final ink = f == null ? c.ink.withValues(alpha: .45) : (color ?? c.ink);
      if (low) return Container(constraints: BoxConstraints(minWidth: k.w / k.s <= 360 ? 46 : 52), padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Km2Icon(i, color: ink), SizedBox(height: 2 * k.s), T(t, em: .75, color: ink, lh: 1.33)]));
      return Container(constraints: BoxConstraints(minHeight: 36, minWidth: width ?? 0), padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: hover ? c.soft : null, border: frame ? Border.all(color: c.line) : null, borderRadius: BorderRadius.circular(4)), child: Row(mainAxisSize: MainAxisSize.min, children: [Km2Icon(i, color: ink), const SizedBox(width: 6), T(t, em: em, color: ink)]));
    }));
    final undo = tool('戻す', Km2Icons.undo, core.canUndo ? (_) => core.undo() : null, key: spots['*wall']);
    if (low) return Container(height: k.bar, decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))), padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...nav, const Spacer(), if (fit(core, k).find) tool('探す', Km2Icons.search, (_) => onFind(), open: core.open == '*find'), undo]));
    // 入りきらないときは、最後にしたこと → アプリの名前、の順に引っ込める
    double tw(String t, [double em = 1, bool b = true]) => k.measure(t, em, b: b);
    final navW = tabs.fold(0.0, (n, x) => n + tw(x.name) + 28 * k.s + 24 + (x.n > 0 ? 36 * k.s : 0)) + (rest.isEmpty ? 0 : tw('ほか') + 52 * k.s), said = core.here.said, said1 = math.min(tw(said, .875, false), (k.tight ? 12 : 22) * k.fs * .875 * k.s), fi = k.tight ? tw('探す') + 52 * k.s : 150.0 * k.s, tools = fi + tw('戻す') + tw('やり直す') + 2 * 52 * k.s + 40, lastW = core.cur > 0 ? said1 + 56 * k.s : 0;
    final free = k.w - navW - tools - 24, nameW = tw(core.name) + 28, showLast = core.cur > 0 && free >= lastW, showName = free - (showLast ? lastW : 0) >= nameW, nameBox = math.min(k.sideW + 4, free - (showLast ? lastW : 0));
    return Container(height: k.bar, decoration: BoxDecoration(color: c.bg, border: Border(bottom: BorderSide(color: c.line))), padding: const EdgeInsets.only(left: 12, right: 16), child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (showName) Container(width: nameBox, padding: const EdgeInsets.only(left: 8, right: 12), alignment: Alignment.centerLeft, child: T(core.name, b: true)),
      ...nav, const Spacer(),
      Center(child: tool('探す', Km2Icons.search, (_) => onFind(), open: core.open == '*find', frame: true, width: fi, color: c.ink2, key: spots['*find'])), const SizedBox(width: 8),
      if (showLast) Center(child: SizedBox(width: said1 + 52 * k.s, child: tool(said, Km2Icons.history, (_) => pop('*log'), say: '変えた記録', open: core.open == '*log', em: .875, color: c.ink2, key: spots['*log']))),
      Center(child: undo), Center(child: tool('やり直す', Km2Icons.redo, core.canRedo ? (_) => core.go(core.cur + 1) : null)),
    ]));
  }
}

enum _SideForm { panel, line }

/// 「いま」の面。どのアプリでも、いまの状態 → 次に押す所 → 内訳 の順
class _Side<S> extends StatelessWidget {
  const _Side({required this.core, required this.at, required this.form});
  final Km2Core<S> core;
  final Km2Ctx<S> at;
  final _SideForm form;

  static ({Km2Now<S> w, bool trying, String was}) _now<S>(Km2Core<S> core, Km2Ctx<S> at) {
    final s = at.base ? core.shown : core.seen, w = at.screen.now(s, at.arg), pv = core.pv != null && core.pv!.key != 'in', o = pv ? at.screen.now(core.now, at.arg) : w;
    return (w: w, trying: pv, was: o.name != w.name ? 'いまは ${o.name}' : (core.leaving && !at.base ? 'ここから出ます' : ''));
  }

  static Widget sub(BuildContext context, String t, {required bool trying, String was = ''}) {
    final k = context.km2;
    if (!trying) return t.isEmpty ? const SizedBox() : Padding(padding: const EdgeInsets.only(top: 4), child: Km2Phrase(t, em: .9375, color: k.c.ink2));
    return Padding(padding: const EdgeInsets.only(top: 4), child: SizedBox(height: k.line(.9375), child: Row(children: [CustomPaint(foregroundPainter: Km2Ring(k.c.acc, 3, -.5, width: 1, dash: true), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 7), child: T('試し見', em: .8125, b: true, color: k.c.acc))), const SizedBox(width: 8), Expanded(child: T(was, em: .9375, color: k.c.ink2))])));
  }

  /// 状態の言葉
  static Widget state<S>(BuildContext context, Km2Core<S> core, Km2Ctx<S> at) {
    final k = context.km2;
    if (core.many != null && !at.base) return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Km2Big('${core.many!.length} ${at.screen.unit}を選んでいます', em: k.low ? 1.5 : 1.8), sub(context, '押すと足せます。もう一度押すと外れます', trying: false)]);
    if (core.loading['*'] != null) return Km2Big(core.name, em: k.low ? 1.5 : 1.8);
    if (at.screen.empty(core.seen, at.arg) != null || core.gone(core.seen)) return Km2Big(at.arg == null ? at.screen.name : at.screen.now(core.now, at.arg).name, em: k.low ? 1.5 : 1.8);
    final n = _now(core, at);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (at.arg == null) Km2Big(n.w.name, em: k.low ? 1.5 : 1.8, place: core.spot.view) else Semantics(header: true, child: T(n.w.name, em: k.low ? 1.5 : 1.8, b: true, lh: 1.3, palt: true, lines: null)),
      sub(context, n.w.sub, trying: n.trying, was: n.was),
      if (!n.trying && at.screen.hint != null && !core.used) Padding(padding: const EdgeInsets.only(top: 2), child: Km2Phrase(at.screen.hint!, em: .9375)),
    ]);
  }

  /// 次に押す所
  static Widget? foot<S>(BuildContext context, Km2Core<S> core, Km2Ctx<S> at, bool blank) {
    final k = context.km2;
    if (core.loading['*'] != null) return null;
    if (core.many != null && !at.base) {
      final b = core.bunch(at, core.now);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [for (final v in b.vals) _val(k, Km2Control(core, at, '+', v, fill: true), v.k), Km2Acts(core, at, '+', b.acts, after: Km2Button('選び終える', height: k.go, onTap: () { core.many = null; core.redraw(); }))]);
    }
    final block = Km2Block.of(context, core, at, '*');
    if (block != null) return block;
    if (blank) return null;
    final w = at.screen.now(at.base ? core.shown : core.seen, at.arg), now = at.screen.now(core.now, at.arg), sift = k.low && at.screen.sift(core.now, at.arg).isNotEmpty, n = core.sifted, pen = at.screen.pen(core.now, at.arg) != null;
    final vals = [for (final v in now.vals) if (!(k.low && (sift && v.turn || pen || v.rare))) v], late = k.low && pen ? now.vals.where((v) => !v.rare || true).toList() : const [];
    final before = sift ? Km2Button('絞る', icon: Km2Icons.filter, count: n, height: k.go, onTap: () { core.open = '*sift'; core.redraw(); }) : null;
    final acts = w.acts.isEmpty && before == null && late.isEmpty ? null : (k.low && pen ? Row(spacing: 8, children: [for (final v in late) Expanded(child: Km2Button(v.k, height: 44, fill: true, trailing: Km2Icons.chevronDown, expanded: core.open == '*|${v.k}', onTap: () { core.open = core.open == '*|${v.k}' ? null : '*|${v.k}'; core.redraw(); })), for (final a in now.acts) Expanded(child: Km2Button(a.name, height: 44, fill: true, go: !a.sub && !core.writing, onTap: () => core.run(at, '*', a)))]) : Km2Acts(core, at, '*', now.acts, go: !at.base && !core.writing, before: before));
    final opened = k.low && pen ? now.vals.where((v) => core.open == '*|${v.k}').firstOrNull : null, sum = w.sum;
    // スマホでは、金額と押す所を横に並べる（入るときだけ）
    final beside = sum != null && k.low && acts != null && k.measure(sum.$2, 1.25, b: true) + 16 + now.acts.fold(0.0, (n, a) => n + k.measure(a.name, 1, b: true) + 48) + (before == null ? 0 : k.measure('絞る', 1, b: true) + 64) <= k.w - 32;
    if (vals.isEmpty && acts == null && sum == null) return null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: k.low ? 10 : 12, children: [
      for (final v in vals) _val(k, Km2Control(core, at, '*', v, fill: true), v.k),
      if (opened != null) _val(k, Km2Control(core, at, '*', opened, fill: true), opened.k),
      if (sum != null && !beside) Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [Expanded(child: T(sum.$1, color: k.c.ink2)), Km2Lit(sum.$2, style: k.text(1.5, b: true, lh: 1.3))]),
      if (acts != null) beside ? Row(children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [T(sum.$1, em: .8125, color: k.c.ink2, lh: 1.2), Km2Lit(sum.$2, style: k.text(1.25, b: true, lh: 1.3))]), const SizedBox(width: 16), Expanded(child: acts)]) : acts,
    ]);
  }

  static Widget _val(Km2Look k, Widget v, String name) => k.low ? Row(children: [ConstrainedBox(constraints: BoxConstraints(maxWidth: 6 * k.fs * k.s), child: ExcludeSemantics(child: T(name, em: .875, color: k.c.ink2, lines: 2))), const SizedBox(width: 12), Expanded(child: v)])
      : Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: 6, children: [ExcludeSemantics(child: T(name, em: .875, color: k.c.ink2)), v]);

  @override
  Widget build(BuildContext context) {
    final k = context.km2, s = at.base ? core.shown : core.seen, blank = core.loading['*'] != null || !at.base && (at.screen.empty(s, at.arg) != null || core.gone(s)), many = core.many != null && !at.base;
    final fold = Km2IconButton(form == _SideForm.line ? Km2Icons.chevronRight : Km2Icons.chevronLeft, size: 32, label: '「いま」の面を${form == _SideForm.line ? 'ひらく' : 'たたむ'}', onTap: () => core.pane = form == _SideForm.line ? Km2Pane.open : Km2Pane.line);
    final deep = core.path.isNotEmpty && !at.base, back = deep ? Km2BackTo(core.path.length > 1 ? core.deep[core.path[core.path.length - 2].screen]!.name : core.screens.firstWhere((x) => x.id == core.view).name, onTap: core.leave) : null;
    if (form == _SideForm.line) {
      final n = blank ? null : _now(core, at), acts = blank ? const <Km2Act>[] : at.screen.now(core.now, at.arg).acts;
      return Semantics(label: 'いま', container: true, explicitChildNodes: true, child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 56), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Row(spacing: 8, children: [
        fold, ?back,
        Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [Flexible(child: Semantics(header: true, child: T(n?.w.name ?? at.screen.name, em: 1.25, b: true, palt: true))), const SizedBox(width: 16), if (n != null) Flexible(child: T(n.trying ? '試し見　${n.was}' : n.w.sub, em: .9375, color: k.c.ink2))])),
        if (Km2Block.of(context, core, at, '*') case final b?) SizedBox(width: 360, child: b) else for (final (i, a) in acts.indexed) Km2Button(a.name, go: i == 0 && !a.sub && !at.base, height: 40, onTap: () => core.run(at, '*', a as Km2Act<S>)),
        if (at.screen.solo) Km2IconButton(Km2Icons.expand, label: '主役だけにする', onTap: () => core.pane = Km2Pane.full),
      ]))));
    }
    final sift = blank && core.sifted == 0 || many ? const [] : at.screen.sift(core.now, at.arg), sifted = [for (final v in sift) for (final o in v.opts) if (o.on) o].length, rows = blank || many ? const <Km2Row>[] : at.screen.side(s, at.arg), f = foot(context, core, at, blank);
    return Semantics(label: 'いま', container: true, explicitChildNodes: true, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (back != null) Padding(padding: const EdgeInsets.fromLTRB(14, 10, 0, 0), child: Align(alignment: Alignment.centerLeft, child: back)),
      Expanded(child: SingleChildScrollView(key: ValueKey('${at.spot.id}$many'), primary: false, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: EdgeInsets.fromLTRB(20, back == null ? 20 : 8, 6, 0), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: state(context, core, at)), if (back == null) fold])),
        if (f != null) Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: f),
        if (many) for (final id in core.many!) if (at.screen.things(core.now, at.arg).where((t) => t.id == id).firstOrNull case final t?) Padding(padding: const EdgeInsets.only(left: 20, right: 10), child: Row(children: [Expanded(child: T(t.name)), Km2IconButton(Km2Icons.dismiss, label: '${t.name}を外す', onTap: () => core.mark(id))])),
        if (sift.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: [for (final v in sift) _val(k, Km2Control<S>(core, at, '~', v as Km2Value<S>, fill: true), v.k), if (sifted > 0) Align(alignment: Alignment.centerLeft, child: Km2Button('絞りをやめる', onTap: () => core.unsift(at)))])),
        if (rows.isNotEmpty) Km2Rows<S>(core, at, rows, pad: 20),
      ]))),
    ]));
  }
}

/// 内訳の並び
class Km2Rows<S> extends StatelessWidget {
  const Km2Rows(this.core, this.at, this.rows, {super.key, required this.pad});
  final Km2Core<S> core;
  final Km2Ctx<S> at;
  final List<Km2Row> rows;
  final double pad;
  @override
  Widget build(BuildContext context) {
    final k = context.km2, c = k.c, p = EdgeInsets.symmetric(horizontal: pad);
    Widget one(int i, Km2Row r) {
      if (r.kind == 1) return Padding(padding: EdgeInsets.fromLTRB(pad, i == 0 ? 4 : 16, pad, 4), child: Row(children: [Expanded(child: Semantics(header: true, child: T(r.t, b: true, lines: null))), if (r.b != null) T(r.b!, em: .875, color: c.ink2)]));
      if (r.kind == 2) return Padding(padding: EdgeInsets.fromLTRB(pad, 2, pad, 6), child: T(r.t, lh: 1.75, lines: null));
      if (r.kind == 3) return Container(margin: EdgeInsets.fromLTRB(pad, 6, pad, 0), padding: const EdgeInsets.only(top: 10, bottom: 4), decoration: BoxDecoration(border: Border(top: BorderSide(color: c.ink, width: 2))), child: Row(children: [Expanded(child: T(r.t, b: true)), Km2Lit(r.e!, style: k.text(1.375, b: true))]));
      final v = r.edit == null || r.id == null ? null : core.thing(at, core.now, r.id!)?.vals.where((v) => v.k == r.edit).firstOrNull, strong = r.bar != null || r.b != null || v != null;
      if (v != null) return Container(padding: p.copyWith(top: 7, bottom: 7), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))), child: Row(children: [Expanded(child: T(r.t, em: .9375, b: true, lines: 2)), const SizedBox(width: 8), Km2Control(core, at, r.id!, v, who: r.t, small: true, room: 200), const SizedBox(width: 12), ConstrainedBox(constraints: BoxConstraints(minWidth: 3.6 * k.fs * k.s), child: Align(alignment: Alignment.centerRight, child: Km2Lit(r.e ?? '', style: k.text(.9375))))]));
      final body = Padding(padding: p.copyWith(top: 5, bottom: r.bar == null ? 5 : 9), child: Column(mainAxisSize: MainAxisSize.min, children: [
        ConstrainedBox(constraints: BoxConstraints(minHeight: r.bar == null ? 34 : 0), child: Row(children: [Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [T(r.t, b: r.on, lh: 1.4, lines: 2), if (r.b != null) T(r.b!, em: .875, color: c.ink2, lh: 1.4, lines: 2)])), if (r.n > 0) Km2Count(r.n), if (r.e != null) Padding(padding: const EdgeInsets.only(left: 12), child: strong ? Km2Lit(r.e!, style: k.text(.9375, b: true)) : T(r.e!, em: .9375, color: c.ink2))])),
        if (r.bar != null) Padding(padding: const EdgeInsets.only(top: 4), child: Km2Bar(r.bar!, color: r.barColor)),
      ]));
      final f = r.into != null ? () => core.enter(r.into!.$1, r.into!.$2) : (r.pick ? () => core.pick(r.id) : null);
      if (f == null) return MergeSemantics(child: body);
      return Km2Tap(label: [r.t, ?r.b, ?r.e].join('、'), current: r.on ? true : null, selected: core.sel == r.id && r.pick ? true : null, out: -2, onTap: f, builder: (_, hover, _) => Container(decoration: BoxDecoration(color: hover || r.on ? c.card : null, border: r.on ? Border(left: BorderSide(color: c.acc, width: 3)) : null), child: body));
    }
    return Padding(padding: EdgeInsets.only(top: k.low ? 10 : 14, bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (i, r) in rows.indexed) KeyedSubtree(key: ValueKey(r.id ?? '${r.kind}${r.t}'), child: one(i, r))]));
  }
}

/// 開いたものの題名と操作。本文のすぐ上に置く
class _Head<S> extends StatelessWidget {
  const _Head({required this.core});
  final Km2Core<S> core;
  @override
  Widget build(BuildContext context) {
    final k = context.km2, at = core.ctx, w = at.screen.now(core.seen, core.arg), now = at.screen.now(core.now, core.arg), n = _Side._now(core, at), block = Km2Block.of(context, core, at, '*');
    return Semantics(label: '開いたもの', container: true, explicitChildNodes: true, child: Padding(padding: EdgeInsets.fromLTRB(k.mx, 20, k.mx, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Semantics(header: true, child: T(w.name, em: 1.5, b: true, lh: 1.4, palt: true, lines: 3))), if (at.screen.solo) Km2IconButton(Km2Icons.expand, label: '主役だけにする', onTap: () => core.pane = Km2Pane.full), Transform.translate(offset: const Offset(8, 0), child: Km2IconButton(Km2Icons.dismiss, label: '閉じて、${core.beside0!.screen.name}に戻る', onTap: core.leave))]),
      _Side.sub(context, n.w.sub, trying: n.trying, was: n.was),
      const SizedBox(height: 14),
      if (block != null) block else Wrap(spacing: 16, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        for (final v in now.vals) Row(mainAxisSize: MainAxisSize.min, spacing: 10, children: [ExcludeSemantics(child: T(v.k, em: .875, color: k.c.ink2)), Km2Control(core, at, '*', v, room: 260 * k.s)]),
        if (now.acts.isNotEmpty) Km2Acts(core, at, '*', now.acts, fill: false, go: !core.writing),
      ]),
      Container(height: 1, margin: const EdgeInsets.only(top: 16), color: k.c.line),
    ])));
  }
}

/// 書く所。主役のすぐ下に置く。書きかけは、画面を離れても残る
class Km2PenBox<S> extends StatelessWidget {
  const Km2PenBox(this.core, {super.key});
  final Km2Core<S> core;
  @override
  Widget build(BuildContext context) {
    final k = context.km2, p = core.on ? core.screen.pen(core.now, core.arg) : null, id = core.spot.id;
    if (p == null) return const SizedBox();
    final block = Km2Block.of(context, core, core.ctx, 'pen'), pad = EdgeInsets.fromLTRB(k.mx, k.low ? 8 : 12, k.mx, k.low ? 8 : 16), text = core.drafts[id] ?? '';
    if (block != null) return Container(padding: pad, decoration: BoxDecoration(color: k.c.bg, border: Border(top: BorderSide(color: k.c.line))), child: block);
    void send() { final t = (core.drafts[id] ?? '').trim(); if (t.isEmpty) return; core.postPen(p.act(t)); }
    return Container(padding: pad, decoration: BoxDecoration(color: k.c.bg, border: Border(top: BorderSide(color: k.c.line))), child: Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 10, children: [
      Expanded(child: Km2Field(key: ValueKey('pen$id${core.wrotes}'), label: p.hint, hint: p.hint, value: text, node: core.fields['pen'], lines: 6, height: 48, onChanged: (t) { final was = text.isEmpty; core.drafts[id] = t; if (was != t.isEmpty) core.redraw(); }, onEnter: (_) => send())),
      Km2Button(p.yes, go: true, height: 48, onTap: text.trim().isEmpty ? null : send),
    ]));
  }
}

/// どのアプリにも、作らなくても付いてくる画面（一覧と設定）
class Km2Auto<S> extends StatelessWidget {
  const Km2Auto(this.core, {super.key});
  final Km2Core<S> core;
  @override
  Widget build(BuildContext context) {
    final k = context.km2, c = k.c, listing = core.view == 'list', wide = !k.low;
    Widget row(String name, Widget child, {Widget? end}) => Container(constraints: const BoxConstraints(minHeight: 56), padding: EdgeInsets.symmetric(vertical: wide ? 8 : 6), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))), child: wide ? Row(children: [SizedBox(width: 9.5 * k.fs * k.s, child: T(name, b: true, lines: 3)), const SizedBox(width: 28), Expanded(child: child), if (end != null) Padding(padding: const EdgeInsets.only(left: 16), child: end)]) : Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [T(name, b: true, lines: null), if (end == null) child else Row(spacing: 16, children: [Flexible(child: child), end])]));
    Widget pair(String a, Widget b) => Row(mainAxisSize: MainAxisSize.min, spacing: 10, children: [T(a, em: .875, color: c.ink2), b]);
    Widget pick(String label, List<String> l, int at, ValueChanged<int> f) => Align(alignment: Alignment.centerLeft, child: Km2Chips(label: label, room: 320 * k.s, items: [for (final (i, t) in l.indexed) Km2Chip(t, on: i == at)], onPick: f));
    final root = core.screens.first, at = Km2Ctx<S>(root, null, Km2Spot('list', const [])), room = (wide ? 360.0 : k.w - 32);
    return Padding(padding: EdgeInsets.fromLTRB(k.mx + (wide ? 12 : 0), wide ? 24 : 16, k.mx + (wide ? 12 : 0), 40), child: Align(alignment: Alignment.topLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1080), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.only(bottom: 10), child: Semantics(header: true, child: T(listing ? '${core.title ?? core.name}の一覧' : '設定', em: 1.5, b: true, lh: 1.35))),
      if (listing) for (final t in root.things(core.shown, null)) row(t.name, Km2Block.of(context, core, at, t.id) ?? Wrap(spacing: 28, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [for (final v in t.vals) if (core.value(at, t.id, v.k) case final now?) v.read != null ? Km2Control(core, at, t.id, now, who: t.name, room: math.min(room, 240)) : pair(v.k, Km2Control(core, at, t.id, now, who: t.name, room: math.min(room, k.w - 2 * k.mx) - k.measure(v.k, .875) - 12))]), end: t.acts.isEmpty ? null : Wrap(spacing: 8, runSpacing: 8, children: [for (final a in t.acts) Km2Button(a.name, onTap: () => core.run(at, t.id, a))]))
      else ...[
        row('明るさ', pick('明るさ', ['端末に合わせる', '明るい', '暗い'], core.darkSet == null ? 0 : (core.darkSet! ? 2 : 1), (i) { core.darkSet = i == 0 ? null : i == 2; core.redraw(); })),
        row('文字の大きさ', pick('文字の大きさ', ['ふつう', '大きい'], core.big ? 1 : 0, (i) { core.big = i == 1; core.redraw(); })),
        row('変えた記録', Km2Block.of(context, core, at, 'log') ?? T('${core.past.length - 1} 件'), end: core.past.length > 1 && core.ask == null ? Km2Button('記録を消す', onTap: () => core.run(at, 'log', Km2Act('記録を消す', check: Km2Check('変えた記録を消しますか', facts: [('消えるもの', '記録 ${core.past.length - 1} 件'), ('残るもの', 'いまの中身')], note: '消したあとは、「戻す」で前に戻れません。', yes: '記録を消す', no: '残しておく', red: true), turn: true, set: (_) => WidgetsBinding.instance.addPostFrameCallback((_) => core.forget())))) : null),
        if (wide) row('キー', Wrap(spacing: 28, runSpacing: 6, children: [for (final (a, b) in const [('次に押す所', 'Ctrl + Enter'), ('戻す', 'Ctrl + Z'), ('探す', '/'), ('隣のものへ', '矢印')]) pair(a, T(b))])),
      ],
    ]))));
  }
}
