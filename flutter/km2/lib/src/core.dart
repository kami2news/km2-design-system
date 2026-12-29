import 'dart:async';
import 'package:flutter/widgets.dart';
import 'look.dart';
import 'model.dart';

/// 奥の画面の 1 段
class Km2Step {
  Km2Step(this.screen, this.id, this.view, {this.from, this.at = 0});
  final String screen, id, view;
  final String? from;
  final double at;
}

/// どの画面のことか
class Km2Spot {
  Km2Spot(this.view, List<Km2Step> path) : path = List.of(path);
  final String view;
  final List<Km2Step> path;
  String get id => [view, for (final p in path) '${p.screen}:${p.id}'].join('/');
}

/// 記録の 1 つ。その時の中身を持つ
class Km2Past<S> {
  Km2Past(this.s, this.said, this.at, this.p, {this.key, this.w});
  S s;
  String said;
  DateTime at;
  int p;
  String? key, wall;
  Km2Act<S>? back;
  final Km2Spot? w;
  bool sent = false;
  String get time => '${at.hour}:${at.minute.toString().padLeft(2, '0')}';
}

enum Km2JobState { count, run, fail }

/// 待っている・送っている・送れなかったもの
class Km2Job<S> {
  Km2Job(this.id, this.a, this.st, this.w);
  final String id;
  final Km2Act<S> a;
  Km2JobState st;
  final Km2Spot w;
  int left = 0;
  Timer? t;
  Km2Progress? p;
  bool show = false;
  String why = '';
}

/// どの画面の側として行うか。base は、開いた中身の隣に残した一覧の側
class Km2Ctx<S> {
  const Km2Ctx(this.screen, this.arg, this.spot, {this.base = false});
  final Km2Screen<S> screen;
  final String? arg;
  final Km2Spot spot;
  final bool base;
}

enum Km2Net { ok, slow, off }

/// KM2 のしくみ。中身の記録（戻す・やり直す）、試し見、確かめ・待ち・送る・失敗、いまいる画面を持つ。
/// アプリは中身（S）と画面を渡す。外から届いた変化は arrive で渡す（「戻す」では消えない）
class Km2Core<S> extends ChangeNotifier {
  Km2Core({required this.name, this.title, required S first, required this.copy, required this.screens, this.deep = const {}, this.list = true, List<(Km2Set<S>, String)> seed = const [], this.load, this.onChange, this.pace = 1}) : view = screens.first.id {
    past.add(Km2Past(first, 'はじめ', DateTime.now(), 0));
    for (final (f, said) in seed) { final s = copy(past.last.s); f(s); past.add(Km2Past(s, said, DateTime.now(), 0)); cur++; }
  }

  /// アプリの名前と、中身の呼び名（「予定の一覧」のように使う）
  final String name;
  final String? title;
  final S Function(S s) copy;
  final List<Km2Screen<S>> screens;
  final Map<String, Km2Screen<S>> deep;

  /// 「一覧」の画面を付けるか
  final bool list;
  final Future<Km2Set<S>?> Function(Km2Report rep)? load;

  /// 決まったとき（保存するため）
  final void Function(S s)? onChange;

  /// 待つ時間の倍率（確かめ用）
  final double pace;

  final List<Km2Past<S>> past = [];
  final List<Km2Set<S>> _late = [];
  int cur = 0;
  String view;
  List<Km2Step> path = [];
  String? sel, open;
  ({String key, S s, bool hold})? pv;
  ({String id, Km2Act<S> a, Km2Spot w})? ask;
  final List<Km2Job<S>> jobs = [];
  final Map<String, Km2Pane> panes = {};
  final Map<String, ({bool show, String? why, bool first, Km2Progress? p})> loading = {};
  Km2Net net = Km2Net.ok;
  int unsent = 0, sent = 0, nth = 0;
  List<String>? many;
  String? last;
  bool used = false, dark = false, big = false;
  bool? darkSet;
  String word = '';
  final Map<String, String> drafts = {};

  /// 書く所から出した回数。出したら、欄を空にして作り直す
  int wrotes = 0;
  ({String key, String text, String why})? err;

  /// 主役と、隣の一覧の送り
  final ScrollController main = ScrollController(), beside = ScrollController();
  final Map<String, FocusNode> fields = {};
  Km2Look? look;
  String spoken = '';
  bool _gone = false;
  @override
  void dispose() { _gone = true; _hush?.cancel(); for (final j in jobs) { j.t?.cancel(); } main.dispose(); beside.dispose(); super.dispose(); }
  void say(String t) => spoken = t;
  void redraw() { if (!_gone) notifyListeners(); }

  // ---- 中身 ----
  Km2Past<S> _fresh(int i) {
    final e = past[i];
    while (e.p < _late.length) { final c = copy(e.s); try { _late[e.p](c); e.s = c; } catch (_) {} e.p++; }
    return e;
  }

  S get now => _fresh(cur).s;
  S get shown => pv?.s ?? now;
  Km2Past<S> get here => past[cur];

  // ---- いまいる画面 ----
  bool get on => screens.any((x) => x.id == view);
  Km2Step? get step => on && path.isNotEmpty ? path.last : null;
  Km2Screen<S> get _root => screens.firstWhere((x) => x.id == view, orElse: () => screens.first);
  Km2Screen<S> get screen => step == null ? _root : deep[step!.screen]!;
  String? get arg => step?.id;
  Km2Spot get spot => Km2Spot(view, path);
  Km2Ctx<S> get ctx => Km2Ctx(screen, arg, spot);

  /// 隣に一覧を残しているときの、一覧の側
  Km2Ctx<S>? get _pair { final l = look; return l != null && !l.low && l.wide && step != null && path.length == 1 && _root.split ? Km2Ctx(_root, null, Km2Spot(view, const []), base: true) : null; }
  Km2Ctx<S>? get beside0 => pane == Km2Pane.full ? null : _pair;
  bool get two => beside0 != null;
  String get _pk => _pair?.screen.id ?? '$view/${screen.id}${step?.screen ?? ''}';
  Km2Pane get pane => on ? panes[_pk] ?? (_pair?.screen ?? screen).pane : Km2Pane.full;
  set pane(Km2Pane p) { panes[_pk] = p; redraw(); }
  bool gone(S s) => step != null && !screen.has(s, arg);

  /// 画面から出ていく操作を試しているところ。消さずに薄く見せる
  bool get leaving => pv != null && !pv!.key.startsWith('g') && gone(pv!.s) && !gone(now);
  S get seen => leaving ? now : shown;
  Km2Thing<S>? thing(Km2Ctx<S> c, S s, String id) => switch (id) {
        '*' => () { final w = c.screen.now(s, c.arg); return Km2Thing<S>('*', '', vals: w.vals, acts: w.acts); }(),
        '~' => Km2Thing<S>('~', '', vals: c.screen.sift(s, c.arg)),
        '+' => bunch(c, s),
        _ => c.screen.things(s, c.arg).where((t) => t.id == id).firstOrNull,
      };
  Km2Value<S>? value(Km2Ctx<S> c, String id, String k) => thing(c, now, id)?.vals.where((v) => v.k == k).firstOrNull;

  // ---- 変える ----
  /// 変えて、記録に残す。同じ値を続けて動かした分（key が同じ）は 1 回にまとめる
  void change(Km2Set<S> f, String said, {String? key}) {
    final s = copy(now), e = here;
    f(s);
    pv = null; ask = null;
    for (final j in [...jobs.where((j) => j.st == Km2JobState.count && isHere(j.w))]) { drop(j); }
    if (net == Km2Net.off) unsent++;
    past.length = cur + 1;
    if (key != null && e.key == key && cur > 0 && e.wall == null && DateTime.now().difference(e.at).inSeconds < 4) { e..s = s..said = said..at = DateTime.now()..p = _late.length; }
    else { past.add(Km2Past(s, said, DateTime.now(), _late.length, key: key, w: spot)); cur++; }
    say(said); onChange?.call(s); redraw();
  }

  void preview(String? key, [Km2Set<S>? f]) {
    if (key == null) { if (pv != null && !pv!.hold) { pv = null; redraw(); } return; }
    if (pv?.key == key || (pv?.hold ?? false)) return;
    final s = copy(now); f!(s); pv = (key: key, s: s, hold: false); redraw();
  }

  /// 見る所を変えるだけのもの（ページ・絞り）。記録しない
  void turn(Km2Set<S> f) { _late.add(f); pv = null; redraw(); }

  /// 外から届いた変化。人の「戻す」では消えない
  void arrive(Km2Set<S> f, [String? said]) {
    _late.add(f);
    if (pv case final p?) { final c = copy(p.s); try { f(c); pv = (key: p.key, s: c, hold: p.hold); } catch (_) {} }
    if (said != null) say(said);
    redraw();
  }

  void put(Km2Ctx<S> c, String id, Km2Value<S> v, int i) {
    used = true;
    final o = v.opts[i];
    if (open != null && open!.startsWith('*|')) open = null;
    if (v.turn) return turn(o.set);
    if (o.t == v.v) { pv = null; return redraw(); }
    change(o.set, o.said ?? '${_name(c, id, v.k)}を ${o.t}にした', key: '$id|${v.k}');
  }

  /// 「あんパンの数」のような呼び名。ものと値の名前が同じなら、1 回だけ言う
  String _name(Km2Ctx<S> c, String id, String k) { final n = id == '*' ? '' : thing(c, now, id)?.name ?? ''; return n.isEmpty || n == k ? k : '$nの$k'; }

  // ---- 戻す ----
  int get floor { for (var i = cur; i > 0; i--) { if (past[i].wall != null) return i; } return 0; }
  bool get busy => jobs.any((j) => j.st == Km2JobState.run);
  bool get canUndo => cur > 0 && !busy;
  bool get canRedo => cur < past.length - 1 && !busy;

  /// 別の画面で変えたことなら、その画面へ移ってから戻す
  void go(int i) {
    if (busy) return say('送り終わるまで、戻せません');
    final c = cur;
    pv = null; ask = null; open = null;
    for (final j in [...jobs.where((j) => j.st == Km2JobState.count)]) { drop(j); }
    cur = i.clamp(floor, past.length - 1);
    final w = past[cur < c ? cur + 1 : cur].w;
    if (w != null && cur != c && w.id != spot.id && !(view == 'list' && w.view == screens.first.id && w.path.isEmpty)) { view = screens.any((x) => x.id == w.view) ? w.view : screens.first.id; path = [...w.path]; sel = null; }
    _lastKeyOff();
    say(cur > 0 ? '${here.said}ところ' : 'はじめに戻した'); onChange?.call(now); redraw();
  }

  void _lastKeyOff() => here.key = null;
  void undo() {
    if (!canUndo) return;
    if (cur == floor) { final b = here.back; if (b != null && b.direct) return run(ctx, '*', b); pick(null); open = '*wall'; return redraw(); }
    go(cur - 1);
  }

  void forget() { final s = now; past..clear()..add(Km2Past(s, 'はじめ', DateTime.now(), 0)); _late.clear(); cur = 0; say('記録を消した'); redraw(); }

  // ---- 行う ----
  bool isHere(Km2Spot w) => w.id == spot.id;

  /// 書く所に書きかけがあるか。あるときは、次に押す所を「送る」に譲る
  bool get writing => (drafts[spot.id] ?? '').trim().isNotEmpty && on && screen.pen(now, arg) != null;
  Km2Job<S>? jobAt(Km2Ctx<S> c, String id) => jobs.where((j) => j.id == id && j.w.id == c.spot.id).firstOrNull;
  void drop(Km2Job<S> j) { j.t?.cancel(); jobs.remove(j); }
  Km2Job<S> _job(Km2Ctx<S> c, String id, Km2Act<S> a, Km2JobState st) { final o = jobAt(c, id); if (o != null) drop(o); final j = Km2Job(id, a, st, c.spot); jobs.add(j); return j; }

  void run(Km2Ctx<S> c, String id, Km2Act<S> a, {int ok = 0}) {
    if (a.view != null) return visit(a.view!);
    if (id == '+') many = null;
    if (id == '*') { sel = null; open = null; }
    if (a.open case (final d, final i)?) { enter(d, i, c: c); if (a.focus != null) focus(a.focus!); return; }
    if (a.focus != null) return focus(a.focus!);
    if (a.turn && a.send == null) return turn(a.set!);
    if (a.check != null && ok < 1) { pv = null; open = null; ask = (id: id, a: a, w: c.spot); return redraw(); }
    ask = null;
    if (a.wait > 0 && ok < 2) {
      pv = null; open = null;
      final j = _job(c, id, a, Km2JobState.count)..left = a.wait;
      j.t = Timer.periodic(Duration(milliseconds: (1000 * pace).round()), (_) { if (--j.left <= 0) { fire(j); } else { redraw(); } });
      return redraw();
    }
    if (a.send != null) { _send(c, id, a); return; }
    _done(id, a);
  }

  void fire(Km2Job<S> j) { drop(j); _within(j.w, () => run(Km2Ctx(j.w.path.isEmpty ? screens.firstWhere((x) => x.id == j.w.view, orElse: () => screens.first) : deep[j.w.path.last.screen]!, j.w.path.isEmpty ? null : j.w.path.last.id, j.w), j.id, j.a, ok: 2)); }

  /// 別の画面にいる間に終わっても、始めた画面のこととして変える。いま見ている所は動かさない
  void _within(Km2Spot w, VoidCallback f) {
    if (w.id == spot.id) return f();
    final v = view, p = path, s = sel, o = open;
    view = w.view; path = [...w.path];
    try { f(); } finally { view = v; path = p; sel = s; open = o; redraw(); }
  }

  void _done(String id, Km2Act<S> a) {
    if (id == 'pen') _sentPen();
    if (a.set != null) { a.turn ? turn(a.set!) : change(a.set!, a.said ?? '${a.name}を押した', key: a.key); }
    if (a.wall != null && !a.turn) here..wall = a.wall..back = a.back;
    final n = a.then?.call(now);
    if (n != null) { pick(n); } else { _fall(); redraw(); }
  }

  /// 開いているものが消えたら、手前の画面へ戻す
  void _fall() { while (path.isNotEmpty && on && gone(now)) { final p = path.removeLast(); view = p.view; sel = null; if (path.isEmpty) _restore(p); } }

  Future<void> _send(Km2Ctx<S> c, String id, Km2Act<S> a) async {
    final j = _job(c, id, a, Km2JobState.run);
    redraw();
    final t = Timer(const Duration(milliseconds: 400), () { j.show = true; if (jobs.contains(j)) redraw(); });
    try { await a.send!((p) { j.p = p; if (jobs.contains(j)) redraw(); }); t.cancel(); if (_gone) return; drop(j); _within(j.w, () => _done(id, a)); }
    catch (e) { t.cancel(); if (_gone) return; j..st = Km2JobState.fail..why = '$e'.replaceFirst('Exception: ', ''); say('${a.failed ?? 'まだ終わっていません'}。${j.why}'); redraw(); }
  }

  void again(Km2Job<S> j) => _within(j.w, () => _send(Km2Ctx(j.w.path.isEmpty ? screens.firstWhere((x) => x.id == j.w.view, orElse: () => screens.first) : deep[j.w.path.last.screen]!, null, j.w), j.id, j.a));
  void toJob(Km2Job<S> j) { view = j.w.view; path = [...j.w.path]; pick(j.id.length > 1 && j.id != 'pen' ? j.id : null); }

  /// 開くのを待つ。0.4 秒までは何も出さない
  Future<void> reload({bool first = false}) async {
    if (load == null) return;
    loading['*'] = (show: false, why: null, first: first, p: null);
    pick(null);
    final t = Timer(const Duration(milliseconds: 400), () { if (loading['*'] case final l?) { loading['*'] = (show: true, why: null, first: l.first, p: l.p); redraw(); } });
    try { final f = await load!((p) { if (loading['*'] case final l?) { loading['*'] = (show: l.show, why: null, first: l.first, p: p); redraw(); } }); t.cancel(); if (_gone) return; loading.remove('*'); if (f != null) _late.add(f); redraw(); }
    catch (e) { t.cancel(); if (_gone) return; loading['*'] = (show: true, why: '$e'.replaceFirst('Exception: ', ''), first: first, p: null); redraw(); }
  }

  void setNet(Km2Net n) {
    if (net == Km2Net.off && n != Km2Net.off) {
      for (final (a, e) in [..._out]) { _post(a, e); }
      _out.clear();
      if (unsent > 0) { sent = unsent; unsent = 0; Timer(const Duration(seconds: 5), () { sent = 0; redraw(); }); }
    }
    net = n; redraw();
  }

  // ---- 移る ----
  void _reset() { ask = null; many = null; err = null; }
  void visit(String v) { view = v; path = []; _reset(); pick(null); if (main.hasClients) main.jumpTo(0); }

  /// 開く。押した行は、押した所の下に残す（y は、押した行の上端の高さ。next は、次へ進むとき）
  void enter(String d, String id, {Km2Ctx<S>? c, bool next = false}) {
    final o = path.isNotEmpty && path.last.screen == d ? path.last : null, wasTwo = two, k = look, b = _root;
    final at = main.hasClients ? main.offset : 0.0;
    double? y;
    if (k != null && !k.low && b.split) {
      final r = b.spots(now, null, k, thin: wasTwo)[next ? o!.id : id];
      final box = wasTwo ? beside : main;
      if (r != null && box.hasClients && r.$1 >= box.offset - 1 && r.$1 + r.$2 <= box.offset + box.position.viewportDimension + 1) y = r.$1 - box.offset;
    }
    _reset();
    _hush?.cancel();
    _hush = Timer(const Duration(milliseconds: 300), () {});
    if (o != null) { path = [...path.take(path.length - 1), Km2Step(d, id, o.view, from: id, at: o.at)]; }
    else { path = [...path, Km2Step(d, id, view, from: id, at: at)]; }
    if (!on) view = screens.first.id;
    sel = null;
    if (screen.seen(id) case final f?) _late.add(f);
    flow = next || (wasTwo && flow);
    pick(null);
    if (two && !(wasTwo && !next)) WidgetsBinding.instance.addPostFrameCallback((_) => _keep(id, y, next));
    if (!wasTwo && !screen.stick) WidgetsBinding.instance.addPostFrameCallback((_) { if (main.hasClients) main.jumpTo(0); });
    say(screen.now(now, id).name);
  }

  /// 続けて読むときは、一覧の下に余りを作って、最後の行まで同じ所へ来られるようにする
  bool flow = false;

  /// 開いた直後の続けて押しは、「次へ」と読まない
  Timer? _hush;
  bool get hushed => _hush?.isActive ?? false;
  void _keep(String id, double? y, bool exact) {
    final k = look, all = k == null ? const <String, (double, double)>{} : _root.spots(now, null, k, thin: true), r = all[id];
    if (r == null || !beside.hasClients) return;
    final max = beside.position.maxScrollExtent;
    var to = y == null ? r.$1 - beside.position.viewportDimension / 3 : r.$1 - y;
    if (y != null && !exact && to > 0) {
      // 上の端で行が切れない位置に寄せる。押した所（元の行の真ん中）は、必ずその行の中に残す
      final h = _root.spots(now, null, k!, thin: false)[id]!.$2 / 2, head = all['']?.$2 ?? 0;
      double? best;
      for (final MapEntry(:key, :value) in all.entries) { if (key.isEmpty) continue; final t = value.$1 - head, top = y - (t - to); if (top <= y + h - 6 && top + r.$2 >= y + h + 6 && (best == null || (t - to).abs() < (best - to).abs())) best = t; }
      to = best ?? to;
    }
    beside.jumpTo(to.clamp(0, max));
  }

  /// 開いている行をもう一度押すと、次へ
  String? get nextId { final l = _root.order(now, null), i = l.indexOf(arg ?? ''); return i >= 0 && i < l.length - 1 ? l[i + 1] : null; }
  void _restore(Km2Step p) { flow = false; WidgetsBinding.instance.addPostFrameCallback((_) { if (main.hasClients) main.jumpTo(p.at.clamp(0, main.position.maxScrollExtent)); }); }
  void leave() { if (path.isEmpty) return; _reset(); final p = path.last; path = [...path.take(path.length - 1)]; view = p.view; pick(null); _restore(p); }

  void pick(String? id, [int n = 0]) { if (ask != null && ask!.id != '*' && ask!.id != id) ask = null; sel = id; nth = n; open = null; pv = null; redraw(); }

  /// 欄へ移る
  void focus(String k) { redraw(); WidgetsBinding.instance.addPostFrameCallback((_) { final f = fields[k]; if (f == null) return; (f.skipTraversal ? f.traversalDescendants.firstOrNull ?? f : f).requestFocus(); if (f.context case final x?) Scrollable.ensureVisible(x, alignment: .5); }); }

  // ---- 書く ----
  /// 書いている間も主役に出す
  void typing(Km2Ctx<S> c, String key, Km2Value<S> v, String t) {
    final r = v.read!(t); err = null;
    if (r.set == null) { pv = null; return redraw(); }
    final s = copy(now); r.set!(s); pv = (key: 'in', s: s, hold: true); redraw();
  }

  /// 決める。読めないときは、書いたものを残して、理由を出す
  bool wrote(Km2Ctx<S> c, String id, Km2Value<S> v, String t) {
    pv = null;
    if (t == v.raw) { err = null; redraw(); return true; }
    final r = v.read!(t);
    if (r.err != null) { err = (key: '$id|${v.k}', text: t, why: r.err!); say(r.err!); redraw(); return false; }
    err = null; used = true;
    if (v.turn) { turn(r.set!); } else { change(r.set!, r.said ?? '${_name(c, id, v.k)}を ${r.t}にした', key: '$id|${v.k}'); }
    return true;
  }

  final List<(Km2Act<S>, Km2Past<S>)> _out = [];

  /// 送り終わったら、書く所を空にする。やめたとき・送れなかったときは、書いたものを残す
  void _sentPen() { drafts.remove(spot.id); wrotes++; }

  /// 先に画面へ入れて、裏で送る。切れていれば、つながったときに送る
  void postPen(Km2Act<S> a) {
    if (a.send == null || a.wait > 0) return run(ctx, 'pen', a);
    final n = cur;
    _sentPen();
    change(a.set!, a.said ?? a.name);
    if (cur == n) return;
    final e = here..sent = true;
    net == Km2Net.off ? _out.add((a, e)) : _post(a, e);
    redraw();
  }

  Future<void> _post(Km2Act<S> a, Km2Past<S> e) async {
    bool live() => past.indexOf(e) >= 0 && past.indexOf(e) <= cur;
    try { await a.send!((_) {}); if (_gone || !live()) return; e..wall = a.wall..back = a.back; redraw(); } catch (_) { if (!_gone && net == Km2Net.off) _out.add((a, e)); }
  }

  // ---- まとめて選ぶ ----
  Km2Thing<S> bunch(Km2Ctx<S> c, S s) {
    final all = c.screen.things(s, c.arg), l = [for (final i in many ?? const <String>[]) ?all.where((t) => t.id == i).firstOrNull], n = l.length;
    if (n == 0) return Km2Thing<S>('+', '');
    void each(S x, void Function(Km2Thing<S> t) f) { for (final t in l) { if (c.screen.things(x, c.arg).where((y) => y.id == t.id).firstOrNull case final y?) f(y); } }
    return Km2Thing<S>('+', '$n ${c.screen.unit}',
      vals: [for (final v in l.first.vals) if (v.opts.isNotEmpty && !v.ro && !v.turn && l.every((t) => t.vals.any((w) => w.k == v.k && w.opts.length == v.opts.length)))
        Km2Value<S>.one(v.k, l.every((t) => t.vals.firstWhere((w) => w.k == v.k).v == v.v) ? v.v : '', [for (final o in v.opts) o.t], (x, t) => each(x, (y) => y.vals.firstWhere((w) => w.k == v.k).opts.firstWhere((o) => o.t == t).set(x)), said: (t) => '$n ${c.screen.unit}の${v.k}を $tにした')],
      acts: [for (final a in l.first.acts) if (a.set != null && !a.turn && a.check == null && a.wait == 0 && a.send == null && a.wall == null && l.every((t) => t.acts.any((b) => b.name == a.name)))
        Km2Act<S>(a.name, sub: a.sub, said: '$n ${c.screen.unit}を${a.did ?? '「${a.name}」'}にした', set: (x) => each(x, (y) => y.acts.firstWhere((b) => b.name == a.name).set!(x)))]);
  }

  void mark(String id, {bool range = false}) {
    final m = [...?many];
    if (range && last != null && last != id) {
      final l = screen.order(now, arg), a = l.indexOf(last!), b = l.indexOf(id);
      if (a >= 0 && b >= 0) { for (final x in l.sublist(a < b ? a : b, (a < b ? b : a) + 1)) { if (!m.contains(x)) m.add(x); } }
    } else { m.contains(id) ? m.remove(id) : m.add(id); }
    last = id; many = m.isEmpty ? null : m; sel = null; open = null; pv = null;
    say(many == null ? '選び終えた' : '${many!.length} ${screen.unit}を選んでいます'); redraw();
  }

  // ---- 絞る ----
  int get sifted => screen.sift(shown, arg).fold(0, (n, v) => n + v.opts.where((o) => o.on).length);
  void unsift(Km2Ctx<S> c) {
    final l = [for (final v in c.screen.sift(now, c.arg)) for (final o in v.opts) if (o.on) (v.k, o.t)];
    turn((s) { for (final (k, t) in l) { final o = c.screen.sift(s, c.arg).firstWhere((v) => v.k == k).opts.firstWhere((o) => o.t == t); if (o.on) o.set(s); } });
  }

  // ---- 探す ----
  static String fold(String s) => s.toLowerCase().replaceAllMapped(RegExp('[ァ-ヶ]'), (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 96)).replaceAllMapped(RegExp('[！-～]'), (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xFEE0)).toLowerCase().replaceAll(RegExp(r'[\s,]'), '');

  /// 名前と値で、全部の画面から探す。ひらがなとカタカナは区別しない
  List<({String n, String d, String w, double r, VoidCallback go})> find(String q) {
    final f = fold(q), o = <({String n, String d, String w, double r, VoidCallback go})>[], s = now;
    if (f.isEmpty) return o;
    for (final x in screens) {
      if (fold(x.name).contains(f)) o.add((n: x.name, d: '', w: '画面', r: 3, go: () => visit(x.id)));
      for (final t in x.things(s, null)) {
        final v = [for (final v in t.vals) if (v.v.isNotEmpty && v.v != 'まだ') v.v].join('、'), i = fold(t.name).indexOf(f);
        if (i >= 0 || fold(v).contains(f)) o.add((n: t.name, d: v, w: x.name, r: i < 0 ? 2 : (i > 0 ? 1 : 0), go: () { if (view != x.id || path.isNotEmpty) visit(x.id); word = ''; open = null; t.into != null ? enter(t.into!, t.id) : pick(t.id); }));
      }
      for (final a in x.now(s, null).acts) { if (fold(a.name).contains(f)) o.add((n: a.name, d: '', w: 'すること', r: 1.5, go: () { if (view != x.id || path.isNotEmpty) visit(x.id); word = ''; open = null; run(ctx, '*', a); })); }
    }
    for (final (i, e) in o.indexed) { o[i] = (n: e.n, d: e.d, w: e.w, r: e.r + i / 1e6, go: e.go); }
    return o..sort((a, b) => a.r.compareTo(b.r));
  }
}
