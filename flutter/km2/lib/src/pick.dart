import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'input.dart';
import 'reveal.dart';
import 'tap.dart';
import 'theme.dart';
import 'week_grid.dart';

/// 押すと、欄のすぐ下に候補が開く欄。上にかぶせず、下の中身を押し下げる。
/// 1 つの枠が伸びるので、どの欄の候補かが離れて見えない
class Km2Drop extends StatefulWidget {
  const Km2Drop({super.key, required this.label, required this.value, required this.open, required this.onToggle, required this.child, this.note});
  final String label, value;

  /// 値の右に添える短い補足（今日・明日など）
  final String? note;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;
  @override
  State<Km2Drop> createState() => _Km2DropState();
}

class _Km2DropState extends State<Km2Drop> {
  final button = FocusNode(), inside = FocusNode(skipTraversal: true, canRequestFocus: false);

  /// 候補をキーボードで選んで閉じたら、欄へ戻す
  @override
  void didUpdateWidget(Km2Drop old) { super.didUpdateWidget(old); if (old.open && !widget.open && inside.hasFocus) button.requestFocus(); }
  @override
  void dispose() { button.dispose(); inside.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, h = context.touch ? 44.0 : 32.0;
    final Km2Drop(:label, :value, :note, :open, :onToggle, :child) = widget;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: const EdgeInsets.only(bottom: 4), child: ExcludeSemantics(child: T(label, 14, lines: null))),
      Stack(children: [
        if (open) const Positioned.fill(child: Km2Reveal(true)), // 開いた候補が画面の下に隠れないようにする
        Container(
        foregroundDecoration: BoxDecoration(border: Border.all(color: c.edge), borderRadius: const BorderRadius.all(Km2Radius.control)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Km2Tap(label: ['$label、${value.isEmpty ? '未入力' : value}', ?note].join('、'), expanded: open, focusNode: button, onTap: onToggle, builder: (_, hover, pressed) => Container(
            constraints: BoxConstraints(minHeight: h), padding: EdgeInsets.fromLTRB(10, 4 * s, 10, 4 * s),
            decoration: BoxDecoration(color: hover || pressed ? c.ink.withValues(alpha: .06) : null, borderRadius: BorderRadius.vertical(top: Km2Radius.control, bottom: open ? Radius.zero : Km2Radius.control)),
            child: Row(children: [Expanded(child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [T(value, 14, lines: 2), if (note != null) T(note, 12, color: c.ink2)])), Km2Icon(open ? Km2Glyph.up : Km2Glyph.down)]),
          )),
          if (open) Container(margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))), child: Focus(focusNode: inside, child: child)),
        ]),
      )]),
    ]);
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
String km2Date(DateTime d) => '${d.month}月${d.day}日（${'月火水木金土日'[d.weekday - 1]}）';

/// 日付を選ぶ 1 か月の表。月曜始まり。矢印キーで日を、PageUp・PageDown で月を動かせる
class Km2Calendar extends StatefulWidget {
  const Km2Calendar({super.key, required this.value, required this.today, required this.onChanged, this.first, this.last});
  final DateTime value, today;
  final ValueChanged<DateTime> onChanged;

  /// 選べる範囲
  final DateTime? first, last;
  @override
  State<Km2Calendar> createState() => _Km2CalendarState();
}

class _Km2CalendarState extends State<Km2Calendar> {
  late DateTime at = _day(widget.value); // 表に出している月と、Tab で入ったときに選ばれる日
  final nodes = [for (var i = 0; i < 31; i++) FocusNode()];
  bool ok(DateTime d) => (widget.first == null || !d.isBefore(_day(widget.first!))) && (widget.last == null || !d.isAfter(_day(widget.last!)));

  @override
  void didUpdateWidget(Km2Calendar old) { super.didUpdateWidget(old); if (old.value != widget.value) at = _day(widget.value); }
  @override
  void dispose() { for (final n in nodes) { n.dispose(); } super.dispose(); }

  /// 範囲の外へは出さず、端の日で止める
  void _to(DateTime d, {bool focus = false}) {
    if (widget.first case final f? when d.isBefore(_day(f))) d = _day(f);
    if (widget.last case final l? when d.isAfter(_day(l))) d = _day(l);
    setState(() => at = d);
    if (focus) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) nodes[at.day - 1].requestFocus(); });
  }
  DateTime _month(int d) { final last = DateTime(at.year, at.month + d + 1, 0).day; return DateTime(at.year, at.month + d, at.day < last ? at.day : last); }

  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, h = context.touch ? 44.0 : (32 * s).clamp(32.0, 44.0);
    final start = DateTime(at.year, at.month), lead = start.weekday - 1, count = DateTime(at.year, at.month + 1, 0).day, rows = ((lead + count) / 7).ceil();
    bool any(int d) => ok(d < 0 ? DateTime(at.year, at.month, 0) : DateTime(at.year, at.month + 1));
    Widget cell(int n) {
      if (n < 1 || n > count) return SizedBox(height: h);
      final d = DateTime(at.year, at.month, n), on = d == _day(widget.value), now = d == _day(widget.today), can = ok(d);
      nodes[n - 1].skipTraversal = n != at.day; // Tab で止まるのは 1 日だけ。あとは矢印で動く
      return Km2Tap(
        label: '${km2Date(d)}${now ? '、今日' : ''}', selected: on, focusNode: nodes[n - 1], onTap: can ? () => widget.onChanged(d) : null, radius: 4,
        builder: (_, hover, pressed) => Container(
          height: h, alignment: Alignment.center, margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(color: on ? c.accent : (hover || pressed ? c.sunken : null), border: now && !on ? Border.all(color: c.accent) : null, borderRadius: const BorderRadius.all(Km2Radius.item)),
          padding: const EdgeInsets.symmetric(horizontal: 5), child: FittedBox(fit: BoxFit.scaleDown, child: T('$n', 14, bold: on || now, color: on ? c.onAccent : (can ? c.ink : c.line))),
        ),
      );
    }
    void move(int d) => _to(at.add(Duration(days: d)), focus: true);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => move(-1), const SingleActivator(LogicalKeyboardKey.arrowRight): () => move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => move(-7), const SingleActivator(LogicalKeyboardKey.arrowDown): () => move(7),
        const SingleActivator(LogicalKeyboardKey.pageUp): () => _to(_month(-1), focus: true), const SingleActivator(LogicalKeyboardKey.pageDown): () => _to(_month(1), focus: true),
      },
      child: Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 6), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const SizedBox(width: 6), Expanded(child: Semantics(liveRegion: true, child: T('${at.year}年${at.month}月', 14, bold: true))),
          Km2IconButton(Km2Glyph.left, label: '前の月', onTap: any(-1) ? () => _to(_month(-1)) : null), Km2IconButton(Km2Glyph.right, label: '次の月', onTap: any(1) ? () => _to(_month(1)) : null),
        ]),
        ExcludeSemantics(child: Row(children: [for (final w in '月火水木金土日'.split('')) Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: T(w, 12, color: c.ink2, align: TextAlign.center)))])),
        for (var r = 0; r < rows; r++) Row(children: [for (var i = 0; i < 7; i++) Expanded(child: cell(r * 7 + i - lead + 1))]),
      ])),
    );
  }
}

/// 時刻の読み取り。「13:30」「1330」「13時半」「9」などを読む。読めなければ null
double? km2ParseTime(String text) {
  final t = String.fromCharCodes(text.runes.map((r) => r >= 0xFF10 && r <= 0xFF19 ? r - 0xFF10 + 0x30 : (r == 0xFF1A ? 0x3A : r))).replaceAll(RegExp(r'\s'), '').replaceAll('時半', ':30').replaceAll('時', ':').replaceAll('分', '');
  final m = RegExp(r'^(\d{1,2}):(\d{0,2})$').firstMatch(t) ?? RegExp(r'^(\d{1,2})(\d{2})$').firstMatch(t) ?? RegExp(r'^(\d{1,2})()$').firstMatch(t);
  if (m == null) return null;
  final h = int.parse(m[1]!), n = m[2]!.isEmpty ? 0 : int.parse(m[2]!);
  return n > 59 || h > 24 || (h == 24 && n > 0) ? null : h + n / 60;
}

/// 時刻の欄。数字を打つか、−・＋で動かす。読めない文字は、欄を離れたときに知らせる
class Km2TimeInput extends StatefulWidget {
  const Km2TimeInput({super.key, required this.label, required this.value, required this.onChanged, this.step = .25, this.error});
  final String label;
  final double value, step;

  /// 読めない文字が入っているあいだは null を渡す。そのまま保存しないこと
  final ValueChanged<double?> onChanged;
  final String? error;
  @override
  State<Km2TimeInput> createState() => _Km2TimeInputState();
}

class _Km2TimeInputState extends State<Km2TimeInput> {
  String? bad; // 読めなかった文字。直せるように、欄に残しておく
  String? _read(String t) {
    final v = km2ParseTime(t);
    final was = bad;
    if (mounted) setState(() => bad = v == null ? t : null);
    if (v == null || was != null || v != widget.value) widget.onChanged(v);
    return v == null ? null : km2Time(v);
  }
  void _by(double d) {
    final v = d > 0 ? ((widget.value / widget.step + 1e-6).floor() + 1) * widget.step : ((widget.value / widget.step - 1e-6).ceil() - 1) * widget.step;
    setState(() => bad = null);
    widget.onChanged(v.clamp(0, 24));
  }
  @override
  Widget build(BuildContext context) => Km2Input(
    label: widget.label, value: bad ?? km2Time(widget.value), keyboard: TextInputType.datetime, onLeave: _read, pull: bad == null,
    error: bad == null ? widget.error : '時刻を読めません。「1330」か「13:30」のように入れてください。',
    trailing: [Km2IconButton(Km2Glyph.minus, label: '${widget.label}を早める', onTap: () => _by(-1)), Km2IconButton(Km2Glyph.plus, label: '${widget.label}を遅らせる', onTap: () => _by(1))],
  );
}

/// 長い候補の一覧。欄の中ではスクロールさせず、はじめの few 件と「すべて見る」に分ける。
/// 候補が few より多いときは「探す」を付ける。5 つまでの決まった候補なら Km2Segments
class Km2Options extends StatefulWidget {
  const Km2Options({super.key, required this.options, required this.value, required this.onChanged, this.few = 6, this.none, this.free = false});

  /// よく使う順に渡す
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final int few;

  /// 「選ばない」の言い方（「なし」など）
  final String? none;

  /// 候補にない言葉も、そのまま使えるようにする
  final bool free;
  @override
  State<Km2Options> createState() => _Km2OptionsState();
}

class _Km2OptionsState extends State<Km2Options> {
  String query = '';
  bool all = false;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, q = query.trim(), h = context.touch ? 44.0 : 32.0;
    final hit = [for (final o in widget.options) if (o.toLowerCase().contains(q.toLowerCase())) o], cut = !all && q.isEmpty && hit.length > widget.few + 1;
    Widget row(String text, VoidCallback tap, {bool on = false, Km2Glyph? glyph, bool? expanded}) => Km2Tap(
      label: text, selected: on ? true : null, expanded: expanded, onTap: tap, radius: 4,
      builder: (_, hover, pressed) => Container(
        constraints: BoxConstraints(minHeight: h), padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4 * s), color: hover || pressed ? c.sunken : null,
        child: Row(children: [SizedBox(width: 22 * s, child: Align(alignment: Alignment.centerLeft, child: on ? const Km2Icon(Km2Glyph.check) : (glyph == null ? null : Km2Icon(glyph)))), Expanded(child: T(text, 14, bold: on, lines: 2))]),
      ),
    );
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.arrowDown): () => FocusManager.instance.primaryFocus?.nextFocus(), const SingleActivator(LogicalKeyboardKey.arrowUp): () => FocusManager.instance.primaryFocus?.previousFocus()},
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        if (widget.options.length > widget.few) Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 4), child: Km2Input(label: '探す', inline: true, value: query, onChanged: (v) => setState(() => query = v), onSubmitted: (_) { if (hit.length == 1) widget.onChanged(hit.first); })),
        if (widget.none != null && q.isEmpty) row(widget.none!, () => widget.onChanged(''), on: widget.value.isEmpty),
        for (final o in cut ? hit.take(widget.few) : hit) row(o, () => widget.onChanged(o), on: o == widget.value),
        if (cut) row('ほか ${hit.length - widget.few} 件も見る', () => setState(() => all = true), glyph: Km2Glyph.down, expanded: false),
        if (q.isNotEmpty && widget.free && !widget.options.contains(q)) row('「$q」を使う', () => widget.onChanged(q), glyph: Km2Glyph.plus)
        else if (hit.isEmpty) Padding(padding: const EdgeInsets.all(10), child: T('「$q」に合う候補はありません。', 14, lines: null)),
        const SizedBox(height: 6),
      ]),
    );
  }
}
