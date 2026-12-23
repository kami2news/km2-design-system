import 'dart:math';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'tap.dart';
import 'theme.dart';

/// 予定。時刻は 0〜24 の数（13.5 = 13:30）
class Km2Event {
  const Km2Event(this.id, this.title, this.start, this.end, this.category, {this.place = ''});
  final String id, title, place;
  final double start, end;
  final Km2Category category;
  double get hours => end - start;
  Km2Event shift(double d) => Km2Event(id, title, start + d, end + d, category, place: place);
}

int _min(double h) => (h * 60).round();
String km2Time(double h) => '${_min(h) ~/ 60}:${(_min(h) % 60).toString().padLeft(2, '0')}';
String km2Span(double h) {
  final m = _min(h), a = m ~/ 60, b = m % 60;
  return [if (a > 0) '$a\u00A0時間', if (b > 0) '$b\u00A0分'].join('\u00A0');
}

/// 1 時間の高さ。その日でいちばん短い予定が、指なら 44、マウスなら 24 になるまで広げる（上限 96 = 15 分で 24）。
/// 同じ画面に並べる日は、全部の予定を渡して 1 つの値を使う
double km2HourHeight(Iterable<Km2Event> events, {required bool touch, required double base, double textScale = 1}) {
  if (events.isEmpty) return base * textScale;
  final shortest = events.map((e) => e.hours).reduce(min);
  return max(base, min(96.0, (touch ? 44 : 24) / shortest)) * textScale;
}

class _Slot {
  _Slot(this.events, this.start, this.end, this.col);
  final List<Km2Event> events;
  double start, end;
  final int col;
  int cols = 1;
  bool get more => events.length > 1;
}

/// 重なる予定を横に割る。入りきらない分は最後の列の「ほか n 件」にまとめる
List<_Slot> _place(List<Km2Event> events, int maxCols) {
  final sorted = [...events]..sort((a, b) => a.start != b.start ? a.start.compareTo(b.start) : b.end.compareTo(a.end));
  final out = <_Slot>[];
  var i = 0;
  while (i < sorted.length) {
    final cluster = <(Km2Event, int)>[];
    final ends = <double>[];
    var end = sorted[i].end;
    while (i < sorted.length && (cluster.isEmpty || sorted[i].start < end - 1e-6)) {
      final e = sorted[i++];
      var c = ends.indexWhere((x) => x <= e.start + 1e-6);
      if (c < 0) { c = ends.length; ends.add(e.end); } else { ends[c] = e.end; }
      cluster.add((e, c));
      end = max(end, e.end);
    }
    final cols = min(ends.length, maxCols), over = ends.length > maxCols;
    _Slot? rest;
    for (final (e, c) in cluster) {
      if (over && c >= maxCols - 1) {
        rest ??= _Slot([], e.start, e.end, maxCols - 1);
        rest.events.add(e);
        rest.start = min(rest.start, e.start);
        rest.end = max(rest.end, e.end);
      } else {
        out.add(_Slot([e], e.start, e.end, c)..cols = cols);
      }
    }
    if (rest != null) out.add(rest..cols = cols);
  }
  return out;
}

/// 時刻の軸。過ぎた時間・いま・次まで・空き・予定を、同じ縮尺で 1 本に並べる
class Km2DayAxis extends StatelessWidget {
  const Km2DayAxis({super.key, required this.events, required this.from, required this.to, required this.hourHeight, this.now, this.labels = true, this.selected, this.onSelect, this.onMore, this.onAdd});
  final List<Km2Event> events;
  final double from, to, hourHeight;
  final double? now;
  final bool labels;
  final String? selected;
  final ValueChanged<Km2Event>? onSelect;
  final ValueChanged<List<Km2Event>>? onMore;
  final void Function(double start, double end)? onAdd;

  static double axisX(double s) => 4 + 56 * s + 8;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, w = box.maxWidth, pad = 12 * s;
    final ax = labels ? axisX(s) : 0.0, tl = ax + (labels ? 12 : 0), tw = w - tl;
    double y(double h) => pad + (h - from) * hourHeight;
    final slots = _place(events, max(1, (tw / (76 * s)).floor()));
    final t = now;
    final running = t == null ? <Km2Event>[] : events.where((e) => e.start <= t && t < e.end).toList();
    final ahead = t == null ? <Km2Event>[] : (events.where((e) => e.start > t).toList()..sort((a, b) => a.start.compareTo(b.start)));
    final next = running.isNotEmpty || ahead.isEmpty ? <Km2Event>[] : ahead.where((e) => e.start == ahead.first.start).toList();
    final wait = next.isEmpty ? 0.0 : next.first.start - t!;
    final waitRoom = next.isEmpty ? 0.0 : y(next.first.start) - y(t!) - 4;
    final hero = {...running.map((e) => e.id), ...next.map((e) => e.id)};

    String lead(Km2Event e) => running.contains(e) ? '終わりまで ${km2Span(e.end - t!)}' : (next.contains(e) && waitRoom < 20 * s ? '${km2Span(wait)}後' : '');
    String say(Km2Event e) => ['${km2Time(e.start)} から ${km2Time(e.end)}', e.title, e.category.name, if (e.place.isNotEmpty) e.place,
      if (running.contains(e)) '進行中、${lead(e)}', if (next.contains(e)) '次の予定、${km2Span(wait)}後'].join('、');

    // 空き（いまより後の、予定と予定のあいだ）
    final gaps = <(double, double)>[];
    var end = double.nan;
    for (final e in [...events]..sort((a, b) => a.start.compareTo(b.start))) {
      if (!end.isNaN && e.start - end >= .5 - 1e-6 && (t == null || end >= t)) gaps.add((end, e.start));
      end = end.isNaN ? e.end : max(end, e.end);
    }
    if (events.isEmpty && t != null) gaps.add((t, to));

    Rect rect(_Slot g) {
      final cw = (tw - (g.cols - 1) * 2) / g.cols;
      return Rect.fromLTRB(tl + g.col * (cw + 2), y(g.start), tl + g.col * (cw + 2) + cw, y(g.end));
    }

    final tiles = <Widget>[];
    for (final g in slots) {
      final r = rect(g), need = context.touch ? 44.0 : 24.0;
      // 見た目は縮尺どおり。押せる範囲だけ、空いている上下へ広げる
      var up = 0.0, down = 0.0;
      if (r.height < need) {
        final half = (need - r.height) / 2;
        final near = slots.where((o) => o != g).map(rect).where((o) => o.left < r.right && o.right > r.left);
        final above = near.where((o) => o.bottom <= r.top + 2).fold(0.0, (a, o) => max(a, o.bottom)), below = near.where((o) => o.top >= r.bottom - 2).fold(double.infinity, (a, o) => min(a, o.top));
        up = min(half, max(0, r.top - above) / 2);
        down = min(half, max(0, below - r.bottom) / 2);
      }
      final e = g.events.first;
      tiles.add(AnimatedPositioned(
        key: ValueKey(g.more ? 'more${g.start}' : e.id),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200), curve: const Cubic(.33, 0, .1, 1),
        left: r.left, top: r.top - up, width: r.width, height: r.height + up + down,
        child: Km2Tap(
          label: g.more ? 'ほか ${g.events.length} 件: ${g.events.map(say).join('。')}' : say(e),
          order: g.start, selected: g.more ? null : (selected == e.id ? true : null),
          onTap: g.more ? (onMore == null ? null : () => onMore!(g.events)) : (onSelect == null ? null : () => onSelect!(e)),
          builder: (_, hover, pressed) => Padding(padding: EdgeInsets.only(top: up, bottom: down + 1), child: g.more
              ? _More(g.events, all: g.cols == 1, hero: g.events.any((x) => hero.contains(x.id)), outline: hover)
              : _Tile(e, hero: hero.contains(e.id), past: t != null && e.end <= t, lead: lead(e), outline: selected == e.id || hover,
                  passed: running.contains(e) ? (t! - e.start) / e.hours : 0)),
        ),
      ));
    }

    final picked = selected == null ? null : slots.where((g) => g.events.any((e) => e.id == selected)).firstOrNull;
    final dimX = ax + (labels ? 30 : 18), plus = context.touch ? 44.0 : 32.0;
    final dims = <Widget>[], lines = <(double, double, Color)>[];
    TextSpan span(String text, double big, Color col, bool bold) => TextSpan(children: [
      for (final m in RegExp(r'\d+|\D+').allMatches(text)) TextSpan(text: m[0], style: km2Text(RegExp(r'\d').hasMatch(m[0]!) ? big : (big > 14 ? 14 : 12), col, bold: bold)),
    ]);
    if (next.isNotEmpty && waitRoom >= 20 * s) {
      lines.add((y(t!) + 3, y(next.first.start) - 3, c.brandStroke));
      final text = '${km2Span(wait)}後', room = w - dimX - 18;
      double wide(double z) => km2Width(context, text.replaceAll(RegExp(r'\D'), ''), z, bold: true) + km2Width(context, text.replaceAll(RegExp(r'\d'), ''), z > 14 ? 14 : 12, bold: true);
      final big = waitRoom >= 38 * s && wait < 1 && wide(28) <= room ? 28.0 : (waitRoom >= 28 * s && wide(20) <= room ? 20.0 : 12.0);
      dims.add(Positioned(left: dimX + 18, right: 0, top: y(t) + 2, height: waitRoom, child: _At(t + .001, Align(alignment: Alignment.centerLeft,
          child: Text.rich(span(text, big, c.brandInk, true), maxLines: 1, overflow: TextOverflow.ellipsis)))));
    }
    for (final (a, b) in gaps) {
      final room = y(b) - y(a);
      if (room < 24 * s) continue;
      final first = events.isEmpty;
      lines.add((y(a) + 5, y(b) - 5, first ? c.brandStroke : c.ink2));
      final btn = onAdd != null && room >= plus + 4, free = w - dimX - 24 - (btn ? plus + 8 : 0), text = '${km2Span(b - a)}\u00A0空き';
      final big = room >= 32 * s && km2Width(context, text, 14) + 14 * s <= free ? 20.0 : 12.0;
      final add = btn ? Km2IconButton(Km2Glyph.plus, label: '${km2Time(a)} から ${km2Time(b)} の空きに予定を入れる', order: a + .002, onTap: () => onAdd!(a, b)) : null;
      // 横に入らないときは、文字の下にボタンを置く
      if (km2Width(context, text, 12) + 14 > free) {
        dims.add(Positioned(left: dimX + 12, right: 0, top: y(a) + 6, bottom: null, height: room - 12, child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Flexible(child: _At(a + .001, ColoredBox(color: c.surface, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: T(text.replaceAll('\u00A0空き', '\n空き').replaceAll('時間\u00A0', '時間 '), 12, color: first ? c.brandInk : c.ink2, lines: max(1, ((room - 12 - (btn ? plus + 6 : 0)) / (18 * s)).floor())))))),
          if (add != null) Padding(padding: const EdgeInsets.only(left: 6, top: 6), child: add),
        ])));
        continue;
      }
      final words = _At(a + .001, ColoredBox(color: c.surface, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text.rich(span(text, big, first ? c.brandInk : c.ink2, false), maxLines: 1, overflow: TextOverflow.ellipsis))));
      dims.add(Positioned(left: dimX + 12, right: 0, top: (y(a) + y(b)) / 2 - max(plus, 28 * s) / 2, height: max(plus, 28 * s), child: Row(children: [
        if (context.touch) Expanded(child: Align(alignment: Alignment.centerLeft, child: words)) else ...[Flexible(child: words), const SizedBox(width: 16)],
        ?add,
      ])));
    }

    return Semantics(container: true, explicitChildNodes: true, child: SizedBox(
      height: y(to) + pad,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(child: CustomPaint(painter: _Grid(c, ax, pad, from, to, hourHeight, t, labels))),
        if (labels) for (var h = from.ceil(); h <= to; h++)
          if (t == null || (y(h.toDouble()) - y(t)).abs() > 20 * s)
            Positioned(left: 0, width: ax - 14, top: y(h.toDouble()) - 9 * s, child: ExcludeSemantics(child: T('$h:00', 12, color: c.ink2, align: TextAlign.right))),
        Positioned.fill(child: CustomPaint(painter: _Dims(dimX, lines))),
        if (t != null && t >= from && t <= to) Positioned(left: ax - 8, right: 0, top: y(t) - 1, height: 2, child: ColoredBox(color: c.brandStroke)),
        ...dims,
        if (picked != null) Positioned.fromRect(key: const ValueKey('reveal'), rect: rect(picked), child: _Reveal(selected!, rect(picked))),
        ...tiles,
        if (t != null && t >= from && t <= to) ...[
          if (labels) Positioned(left: 4, top: y(t) - 12 * s, child: Semantics(label: 'いま ${km2Time(t)}', excludeSemantics: true, container: true, sortKey: OrdinalSortKey(t), child: Row(children: [
            Container(width: 56 * s, height: 24 * s, alignment: Alignment.center, decoration: BoxDecoration(color: c.brand, borderRadius: BorderRadius.circular(4)), child: T(km2Time(t), 14, bold: true, color: c.on)),
            CustomPaint(size: Size(7, 10 * s), painter: _Tip(c.brand)),
          ]))),
        ],
      ]),
    ));
  });
}

/// 選んだ予定が画面の外や操作欄の下に隠れたら、見える所までスクロールする
class _Reveal extends StatefulWidget {
  const _Reveal(this.id, this.rect);
  final String id;
  final Rect rect;
  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  @override
  void initState() { super.initState(); _show(); }
  @override
  void didUpdateWidget(_Reveal old) { super.didUpdateWidget(old); if (old.id != widget.id || old.rect != widget.rect) _show(); }

  void _show() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final view = mounted ? Scrollable.maybeOf(context) : null, box = context.findRenderObject();
    if (view == null || box == null) return;
    final port = RenderAbstractViewport.of(box), p = view.position, top = port.getOffsetToReveal(box, 0).offset - 12, bottom = port.getOffsetToReveal(box, 1).offset + 12;
    // 画面より長い予定は、始まりを優先して見せる
    final to = (top < p.pixels ? top : (bottom > p.pixels ? min(bottom, top) : p.pixels)).clamp(p.minScrollExtent, p.maxScrollExtent);
    if ((to - p.pixels).abs() < 1) return;
    MediaQuery.disableAnimationsOf(context) ? p.jumpTo(to) : p.animateTo(to, duration: const Duration(milliseconds: 200), curve: const Cubic(.33, 0, .1, 1));
  });

  @override
  Widget build(BuildContext context) => const IgnorePointer(child: SizedBox.expand());
}

/// 読み上げで、時刻の順に読ませる
class _At extends StatelessWidget {
  const _At(this.order, this.child);
  final double order;
  final Widget child;
  @override
  Widget build(BuildContext context) => Semantics(container: true, sortKey: OrdinalSortKey(order), child: child);
}

class _Tile extends StatelessWidget {
  const _Tile(this.e, {required this.hero, required this.past, required this.lead, required this.outline, required this.passed});
  final Km2Event e;
  final bool hero, past, outline;

  /// 進行中の予定の、過ぎた割合（0〜1）
  final double passed;
  final String lead;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale;
    final fg = hero ? c.on : (past ? c.ink2 : c.ink);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: hero ? c.brand : e.category.fill(c), borderRadius: BorderRadius.circular(4)),
      foregroundDecoration: outline ? BoxDecoration(border: Border.all(color: hero ? c.on : c.brandStroke, width: 2), borderRadius: BorderRadius.circular(4)) : null,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CustomPaint(size: const Size(8, 0), painter: Km2PatternPainter(e.category.pattern, hero ? c.on : e.category.color), child: const SizedBox(width: 8)),
        Expanded(child: CustomPaint(painter: passed > 0 ? _Passed(passed, c.on) : null, child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight, a = km2Time(e.start), z = '〜${km2Time(e.end)}';
          final t28 = km2Width(context, a, 28, bold: true), z12 = km2Width(context, z, 12);
          // 入らない情報は途中で切らずに減らす。分類は色と模様でも分かるので先に外し、次に終わりの時刻、場所の順
          String info(double room, {bool end = false}) {
            for (final parts in [[lead, e.category.name, e.place, if (end) z], [lead, e.place, if (end) z], [lead, e.place], [lead], [e.place]]) {
              final text = parts.where((x) => x.isNotEmpty).join('　');
              if (text.isNotEmpty && km2Width(context, text, 12) <= room) return text;
            }
            return '';
          }
          // 広い: 時刻を大きく、題名を右に。題名と終わりの時刻がきちんと入るときだけ
          final avail = w - 16 - t28 - 16 - 8, low = h >= 78 * s;
          final t16 = km2Width(context, e.title, 16, bold: true), side = !low && t16 + 6 + z12 <= avail;
          if (h >= 46 * s && t16 <= avail && (low || side || info(avail, end: true).endsWith(z) || h < 56 * s)) {
            return Stack(children: [
              Positioned(left: 16, right: 8, top: max(1, min(12, (h - 44 * s) / 2)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                T(a, 28, bold: true, color: fg), const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: T(e.title, 16, bold: true, color: fg)), if (side) T(z, 12, color: fg)]),
                  T(info(avail, end: !low && !side), 12, color: fg),
                ])),
              ])),
              if (low) Positioned(right: 12, bottom: 8, child: T(z, 12, color: fg)),
            ]);
          }
          // せまい: 上から時刻・題名・場所。高さに入る行だけ出す（全部は押すと出る）
          final px = w >= 110 ? 12.0 : 6.0, aw = w - px * 2;
          var room = h - 2;
          if (room >= 40 * s) {
            final rows = (km2Width(context, e.title, 14, bold: true) * 1.12 / aw).ceil();
            final time = room < 60 * s && rows > 1 ? null : ['$a$z', a].where((x) => km2Width(context, x, 14, bold: true) <= aw).firstOrNull;
            if (time != null) room -= 20 * s;
            final lines = min((room / (20 * s)).floor(), max(1, rows));
            room -= lines * 20 * s;
            final text = room >= 18 * s ? info(aw) : '';
            if (text.isNotEmpty) room -= 18 * s;
            return Padding(padding: EdgeInsets.fromLTRB(px, 1 + min(7, room / 2), px, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (time != null) T(time, 14, bold: true, color: fg),
              T(e.title, 14, bold: true, color: fg, lines: lines),
              if (text.isNotEmpty) T(text, 12, color: fg),
            ]));
          }
          final size = room >= 20 * s ? 14.0 : 12.0, ta = km2Width(context, a, size, bold: true), tt = km2Width(context, e.title, size, bold: true);
          final showTime = ta + 10 + tt <= aw, more = showTime ? info(aw - ta - tt - 22) : '';
          return Padding(padding: EdgeInsets.symmetric(horizontal: px), child: Row(children: [
            if (showTime) ...[T(a, size, bold: true, color: fg), const SizedBox(width: 10)],
            Flexible(child: T(e.title, tt <= aw ? size : 12, bold: true, color: fg)),
            if (more.isNotEmpty) ...[const SizedBox(width: 12), T(more, 12, color: fg)],
          ]));
        }))),
      ]),
    );
  }
}

/// 重なりすぎて並べられない予定。押すと一覧が出る
class _More extends StatelessWidget {
  const _More(this.events, {required this.all, required this.hero, required this.outline});
  final List<Km2Event> events;
  final bool all, hero, outline;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, fg = hero ? c.on : c.ink, rows = ((box.maxHeight - 12) / (20 * s)).floor() - 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: hero ? c.brand : (outline ? c.hair : c.sunken), borderRadius: BorderRadius.circular(4), border: Border.all(color: hero ? c.brand : c.strong)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        T(all ? '重なる\u00A0${events.length}\u00A0件' : 'ほか\u00A0${events.length}\u00A0件', 12, bold: true, color: fg, lines: 2),
        if (all) for (final e in events.take(max(0, rows))) T(e.title, km2Width(context, e.title, 14) + 18 <= box.maxWidth ? 14 : 12, color: fg),
      ]),
    );
  });
}

class _Passed extends CustomPainter {
  const _Passed(this.f, this.color);
  final double f;
  final Color color;
  @override
  void paint(Canvas canvas, Size s) => canvas.drawRect(Rect.fromLTWH(0, 0, s.width, s.height * f), Paint()..color = color.withValues(alpha: .14));
  @override
  bool shouldRepaint(_Passed o) => o.f != f || o.color != color;
}

class _Tip extends CustomPainter {
  const _Tip(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(Path()..addPolygon([Offset.zero, Offset(s.width, s.height / 2), Offset(0, s.height)], true), Paint()..color = color);
  @override
  bool shouldRepaint(_Tip o) => o.color != color;
}

class _Grid extends CustomPainter {
  const _Grid(this.c, this.ax, this.pad, this.from, this.to, this.hh, this.now, this.labels);
  final Km2Colors c;
  final double ax, pad, from, to, hh;
  final double? now;
  final bool labels;
  @override
  void paint(Canvas canvas, Size s) {
    double y(double h) => pad + (h - from) * hh;
    if (now != null && now! > from) canvas.drawRect(Rect.fromLTRB(ax, y(from), s.width, y(min(now!, to))), Paint()..color = c.sunken);
    for (var h = from.ceilToDouble(); h <= to; h++) {
      canvas.drawRect(Rect.fromLTWH(ax, y(h), s.width - ax, 1), Paint()..color = c.hair);
      if (labels) canvas.drawRect(Rect.fromLTWH(ax - 8, y(h), 8, 1), Paint()..color = c.strong);
    }
    if (labels) canvas.drawRect(Rect.fromLTRB(ax, y(from), ax + 1, y(to) + 1), Paint()..color = c.strong);
  }
  @override
  bool shouldRepaint(_Grid o) => o.c != c || o.now != now || o.hh != hh || o.from != from || o.to != to || o.ax != ax;
}

/// 寸法線（上下の止めと矢じり）
class _Dims extends CustomPainter {
  const _Dims(this.x, this.lines);
  final double x;
  final List<(double, double, Color)> lines;
  @override
  void paint(Canvas canvas, Size s) {
    for (final (a, b, col) in lines) {
      final p = Paint()..color = col;
      canvas.drawRect(Rect.fromLTRB(x - .5, a, x + .5, b), p);
      canvas.drawRect(Rect.fromLTWH(x - 9, a, 18, 1), p);
      canvas.drawRect(Rect.fromLTWH(x - 9, b - 1, 18, 1), p);
      if (b - a > 20) {
        canvas.drawPath(Path()..addPolygon([Offset(x, a + 1), Offset(x - 4, a + 8), Offset(x + 4, a + 8)], true), p);
        canvas.drawPath(Path()..addPolygon([Offset(x, b - 1), Offset(x - 4, b - 8), Offset(x + 4, b - 8)], true), p);
      }
    }
  }
  @override
  bool shouldRepaint(_Dims o) => o.lines.join() != lines.join() || o.x != x;
}
