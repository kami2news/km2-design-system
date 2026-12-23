import 'dart:math';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'tap.dart';
import 'theme.dart';

/// 予定。day は今日を 0 とした日数、時刻は 0〜24 の数（13.5 = 13:30）
class Km2Event {
  const Km2Event(this.id, this.title, this.day, this.start, this.end, this.category, {this.place = ''});
  final String id, title, place;
  final int day;
  final double start, end;
  final Km2Category category;
  double get hours => end - start;
  Km2Event shift(double d) => Km2Event(id, title, day, start + d, end + d, category, place: place);
}

int _min(double h) => (h * 60).round();
String km2Time(double h) => '${_min(h) ~/ 60}:${(_min(h) % 60).toString().padLeft(2, '0')}';
String km2Span(double h) {
  final m = _min(h), a = m ~/ 60, b = m % 60;
  return [if (a > 0) '$a\u00A0時間', if (b > 0) '$b\u00A0分'].join('\u00A0');
}

/// 1 時間の高さ。その日でいちばん短い予定が、指なら 32、マウスなら 24 になるまで広げる（上限 96 = 15 分で 24）。
/// 同じ画面に並べる日は、全部の予定を渡して 1 つの値を使う
double km2HourHeight(Iterable<Km2Event> events, {required bool touch, required double base, double textScale = 1}) {
  if (events.isEmpty) return base * textScale;
  final shortest = events.map((e) => e.hours).reduce(min);
  return max(base, min(96.0, (touch ? 32 : 24) / shortest)) * textScale;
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

/// 予定表の時刻の面。入るだけの日を並べる。見出しは別に出す（スクロールしても残すため）
class Km2WeekGrid extends StatelessWidget {
  const Km2WeekGrid({super.key, required this.days, required this.events, required this.now, required this.hourHeight, this.from = 8, this.to = 22, this.selected, this.onSelect, this.onMore, this.onAdd});
  final List<int> days;
  final List<Km2Event> events;
  final double now, hourHeight, from, to;
  final String? selected;
  final ValueChanged<Km2Event>? onSelect;
  final ValueChanged<List<Km2Event>>? onMore;

  /// 空いている所を押したとき（30 分きざみ）
  final void Function(int day, double start)? onAdd;

  static double gutter(double s) => 52 * s;

  /// 並べられる日の数
  static int fit(double width, double s) => ((width - gutter(s)) / (84 * s)).floor().clamp(1, 7);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, g = gutter(s), cw = (box.maxWidth - g) / days.length, pad = 10 * s;
    double y(double h) => pad + (h - from) * hourHeight;
    final today = days.indexOf(0), showNow = today >= 0 && now >= from && now <= to;
    Rect? picked;
    final tiles = <Widget>[];
    for (var d = 0; d < days.length; d++) {
      final list = [for (final e in events) if (e.day == days[d]) e];
      for (final t in _place(list, max(1, cw ~/ (46 * s)))) {
        final w = (cw - 3) / t.cols, r = Rect.fromLTRB(g + d * cw + 1 + t.col * w, y(t.start), g + d * cw + 1 + (t.col + 1) * w - (t.col == t.cols - 1 ? 0 : 1), y(t.end));
        final e = t.events.first, sel = t.events.any((x) => x.id == selected), kind = t.more ? Km2Fill.outline : e.category.fill, past = days[d] < 0 || (days[d] == 0 && t.end <= now);
        if (sel) picked = r;
        tiles.add(AnimatedPositioned(
          key: ValueKey(t.more ? 'more$d-${t.start}' : e.id), duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 160), curve: const Cubic(.33, 0, .1, 1),
          left: r.left, top: r.top, width: r.width, height: r.height,
          child: Km2Tap(
            label: t.more ? 'ほか ${t.events.length} 件: ${t.events.map((x) => _say(x, days[d])).join('。')}' : _say(e, days[d]), radius: 4,
            order: days[d] * 24 + t.start, selected: t.more ? null : (sel ? true : null),
            onTap: t.more ? (onMore == null ? null : () => onMore!(t.events)) : (onSelect == null ? null : () => onSelect!(e)),
            builder: (_, hover, _) => Padding(padding: const EdgeInsets.only(bottom: 1), child: _Tile(title: t.more ? 'ほか ${t.events.length} 件' : e.title, start: km2Time(t.start), end: km2Time(t.end), place: t.more ? '' : e.place,
              fill: past || t.more ? c.sunken : switch (kind) { Km2Fill.field => c.field, Km2Fill.ink => c.block, _ => c.surface }, ink: past ? c.ink2 : switch (kind) { Km2Fill.field => c.onField, Km2Fill.ink => c.surface, _ => c.ink },
              border: !past && kind == Km2Fill.outline ? c.ink : null, outline: sel || hover ? (kind == Km2Fill.ink && !past ? c.field : c.ink) : null, thick: sel ? 3 : 1)),
          ),
        ));
      }
    }
    return Semantics(container: true, explicitChildNodes: true, child: SizedBox(
      height: y(to) + pad,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(child: CustomPaint(painter: _Lines(c, g, cw, days.length, pad, hourHeight, (to - from).round()))),
        for (var h = from.ceil(); h <= to; h++)
          if (!showNow || (y(h.toDouble()) - y(now)).abs() > 15 * s)
            Positioned(left: 0, width: g - 8 * s, top: y(h.toDouble()) - 8.5 * s, child: ExcludeSemantics(child: T('$h:00', 12, color: c.ink2, align: TextAlign.right))),
        if (onAdd != null) Positioned(left: g, right: 0, top: pad, height: y(to) - pad, child: MouseRegion(cursor: SystemMouseCursors.cell, child: GestureDetector(
          behavior: HitTestBehavior.opaque, excludeFromSemantics: true,
          onTapUp: (t) => onAdd!(days[(t.localPosition.dx ~/ cw).clamp(0, days.length - 1)], from + (t.localPosition.dy / hourHeight * 2).floor() / 2),
        ))),
        if (showNow) Positioned(left: g + today * cw, width: cw, top: y(now) - 1, height: 2, child: IgnorePointer(child: ColoredBox(color: c.ink))),
        if (picked != null) Positioned.fromRect(key: const ValueKey('reveal'), rect: picked, child: _Reveal(selected!, picked)),
        ...tiles,
        if (showNow) Positioned(left: 0, width: g - 8 * s, top: y(now) - 8.5 * s, child: Semantics(label: 'いま ${km2Time(now)}', container: true, excludeSemantics: true, sortKey: OrdinalSortKey(now), child: T(km2Time(now), 12, bold: true, color: c.ink, align: TextAlign.right))),
      ]),
    ));
  });

  String _say(Km2Event e, int day) => [if (day != 0) (day == 1 ? '明日' : (day == -1 ? '昨日' : (day > 0 ? '$day 日後' : '${-day} 日前'))), '${km2Time(e.start)} から ${km2Time(e.end)}', e.title, e.category.name, if (e.place.isNotEmpty) e.place, if (day == 0 && e.start <= now && now < e.end) '進行中'].join('、');
}

/// 予定 1 件。題名を優先し、残った高さに時刻と場所を入れる
class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.start, required this.end, required this.place, required this.fill, required this.ink, this.border, this.outline, this.thick = 1});
  final String title, start, end, place;
  final Color fill, ink;
  final Color? border, outline;
  final double thick;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final s = context.textScale, px = box.maxWidth < 64 ? 3.0 : 6.0, aw = box.maxWidth - px * 2;
    final size = box.maxWidth >= 124 * s && box.maxHeight >= 26 * s ? 14.0 : 12.0, lh = (size == 14 ? 20 : 17) * s;
    final top = box.maxHeight < lh + 6 ? max(0.0, (box.maxHeight - lh) / 2) : 3.0;
    var room = box.maxHeight - top;
    final lines = max(1, min((room / lh).floor(), (km2Width(context, title, size, bold: true) * 1.1 / aw).ceil()));
    room -= lines * lh;
    bool fits(String x) => x.isNotEmpty && km2Width(context, x, 12) <= aw;
    final more = [for (final x in ['$start〜$end', start].where(fits).take(1).followedBy([place].where(fits))) if ((room -= 17 * s) >= 0) x];
    return Container(
      decoration: BoxDecoration(color: fill, borderRadius: const BorderRadius.all(Km2Radius.item), border: border == null ? null : Border.all(color: border!)), clipBehavior: Clip.antiAlias,
      foregroundDecoration: outline == null ? null : BoxDecoration(borderRadius: const BorderRadius.all(Km2Radius.item), border: Border.all(color: outline!, width: thick)),
      padding: EdgeInsets.fromLTRB(px, top, px, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [T(title, size, bold: true, color: ink, lines: lines), for (final x in more) T(x, 12, color: ink)]),
    );
  });
}

class _Lines extends CustomPainter {
  const _Lines(this.c, this.g, this.cw, this.n, this.pad, this.hh, this.hours);
  final Km2Colors c;
  final double g, cw, pad, hh;
  final int n, hours;
  @override
  void paint(Canvas canvas, Size s) {
    final hair = Paint()..color = c.hair, line = Paint()..color = c.line;
    for (var h = 0; h <= hours; h++) { canvas.drawRect(Rect.fromLTRB(g - 4, pad + h * hh, s.width, pad + h * hh + 1), hair); }
    for (var d = 0; d < n; d++) { canvas.drawRect(Rect.fromLTWH(g + d * cw, 0, 1, s.height), line); }
  }
  @override
  bool shouldRepaint(_Lines o) => o.c.dark != c.dark || o.cw != cw || o.hh != hh || o.n != n || o.g != g;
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

