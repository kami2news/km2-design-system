import 'dart:math';
import 'package:flutter/widgets.dart';
import 'theme.dart';

class Km2Deadline {
  const Km2Deadline(this.title, this.day, this.date, this.note);
  final String title, date, note;

  /// 今日から何日後か
  final int day;
}

String km2DaysLeft(int d) => switch (d) { 0 => '今日', 1 => '明日', _ => 'あと\u00A0$d\u00A0日' };
Color km2Urgency(Km2Colors c, int d) => d <= 1 ? c.dangerInk : (d <= 3 ? c.warn : c.ink2);

class Km2Badge extends StatelessWidget {
  const Km2Badge(this.day, {super.key});
  final int day;
  @override
  Widget build(BuildContext context) {
    final c = context.km2;
    if (day > 1) return T(km2DaysLeft(day), 12, bold: day <= 3, color: km2Urgency(c, day));
    return Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1), decoration: BoxDecoration(color: c.danger, borderRadius: BorderRadius.circular(2)), child: T(km2DaysLeft(day), 12, bold: true, color: const Color(0xFFFFFFFF)));
  }
}

/// 締め切りの軸（縦）。日付の位置は縮尺どおり。近い日が続くときは、文字だけを下へ送って線でつなぐ
class Km2DeadlineAxis extends StatelessWidget {
  const Km2DeadlineAxis({super.key, required this.items, required this.height});
  final List<Km2Deadline> items;
  final double height;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, ax = 4 + 52 * s + 12, tx = ax + 28, tw = box.maxWidth - tx, pad = 12 * s;
    final list = [...items]..sort((a, b) => a.day.compareTo(b.day));
    final days = max(10, list.isEmpty ? 0 : list.last.day), step = (height - pad * 2 - 40 * s) / days;
    double y(int d) => pad + d * step;
    final tops = <double>[], away = <bool>[];
    var bottom = 0.0;
    for (final e in list) {
      final lines = min(3, max(1, (km2Width(context, e.title, 14, bold: true) * 1.08 / tw).ceil()));
      final top = max(y(e.day) - 10 * s, tops.isEmpty ? 0.0 : bottom + 10 * s);
      tops.add(top);
      away.add(top > y(e.day) - 10 * s + 1);
      bottom = top + lines * 20 * s + 18 * s + 22 * s;
    }
    final marks = {for (final e in list) e.day};
    return SizedBox(height: max(height, bottom + pad), child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _DayLine(c, ax, [for (var d = 0; d <= days; d++) (y(d), marks.contains(d) || d == 0)],
          [for (var i = 0; i < list.length; i++) (y(list[i].day), tops[i] + 10 * s, km2Urgency(c, list[i].day))]))),
      Positioned(left: 0, width: ax - 14, top: y(0) - 9 * s, child: T('今日', 12, bold: true, color: c.brandInk, align: TextAlign.right)),
      for (final d in marks) if (d > 0) Positioned(left: 0, width: ax - 14, top: y(d) - 10 * s, child: T(list.firstWhere((e) => e.day == d).date, 14, bold: true, align: TextAlign.right)),
      for (var i = 0; i < list.length; i++)
        Positioned(left: tx, top: tops[i], width: tw, child: MergeSemantics(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          T(list[i].title, 14, bold: true, lines: 3), T(away[i] ? '${list[i].date} ${list[i].note}' : list[i].note, 12, color: c.ink2), const SizedBox(height: 2), Km2Badge(list[i].day),
        ]))),
    ]));
  });
}

class _DayLine extends CustomPainter {
  const _DayLine(this.c, this.x, this.ticks, this.dots);
  final Km2Colors c;
  final double x;
  final List<(double, bool)> ticks;
  final List<(double, double, Color)> dots;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = c.strong;
    canvas.drawRect(Rect.fromLTRB(x, ticks.first.$1, x + 1, ticks.last.$1 + 1), p);
    for (final (y, big) in ticks) { canvas.drawRect(Rect.fromLTWH(x - (big ? 8 : 4), y, big ? 8 : 4, 1), p); }
    canvas.drawRect(Rect.fromLTRB(x - 8, ticks.first.$1 - 1, s.width, ticks.first.$1 + 1), Paint()..color = c.brandStroke);
    final l = Paint()..color = c.strong..style = PaintingStyle.stroke..strokeWidth = 1;
    // 送った文字への線は、下のものほど軸に寄せて曲げる。線どうしが重ならない
    var turn = 17.0;
    for (final (y, ty, _) in dots) {
      if (ty - y > 1) turn = max(5, turn - 4); else turn = 17;
      canvas.drawPath(Path()..moveTo(x, y + .5)..lineTo(x + turn, y + .5)..lineTo(x + turn, ty + .5)..lineTo(x + 22, ty + .5), l);
    }
    for (final (y, _, col) in dots) { canvas.drawCircle(Offset(x + .5, y + .5), 3.5, Paint()..color = col); }
  }
  @override
  bool shouldRepaint(_DayLine o) => true;
}

/// 締め切りの一覧（横の日数の目盛りつき）。せまい画面用
class Km2DeadlineList extends StatelessWidget {
  const Km2DeadlineList({super.key, required this.items});
  final List<Km2Deadline> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale;
    final list = [...items]..sort((a, b) => a.day.compareTo(b.day));
    final days = max(10, list.isEmpty ? 0 : list.last.day), end = '$days\u00A0日後';
    final stack = box.maxWidth / s < 240;
    final gw = stack ? box.maxWidth - 14 : max(box.maxWidth * .3, km2Width(context, '今日', 12) + 10 + km2Width(context, end, 12) - 14);
    Widget reach(Km2Deadline e, double h) => CustomPaint(painter: _Reach(e.day / days, km2Urgency(c, e.day), c.line, h));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(alignment: Alignment.centerRight, child: SizedBox(width: stack ? box.maxWidth : gw + 14, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [T('今日', 12, color: c.ink2), T(end, 12, color: c.ink2)]))),
      SizedBox(height: 6, child: CustomPaint(painter: _Scale(c.strong, gw, days))),
      for (final (i, e) in list.indexed) ...[
        if (i > 0) SizedBox(height: 1, child: ColoredBox(color: c.hair)),
        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: MergeSemantics(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            T(e.title, 14, bold: true, lines: null),
            T(e.day <= 1 ? '${km2DaysLeft(e.day)} ${e.note}' : '${e.date} ${e.note}', 12, bold: e.day <= 1, lines: null, color: e.day <= 1 ? c.dangerInk : c.ink2),
          ]))),
          if (!stack) ...[const SizedBox(width: 12), SizedBox(width: gw, child: reach(e, 40 * s)), const SizedBox(width: 4)],
        ]))),
        if (stack) Padding(padding: const EdgeInsets.fromLTRB(10, 0, 4, 6), child: SizedBox(height: 14, child: reach(e, 14))),
      ],
    ]);
  });
}

class _Scale extends CustomPainter {
  const _Scale(this.color, this.gw, this.days);
  final Color color;
  final double gw;
  final int days;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    canvas.drawRect(Rect.fromLTWH(0, s.height - 1, s.width, 1), p);
    for (var d = 0; d <= days; d++) {
      final big = d % 5 == 0 || d == days, x = s.width - 4 - gw + gw * d / days;
      canvas.drawRect(Rect.fromLTWH(x, s.height - (big ? 6 : 3), 1, big ? 6 : 3), p);
    }
  }
  @override
  bool shouldRepaint(_Scale o) => o.gw != gw || o.color != color || o.days != days;
}

class _Reach extends CustomPainter {
  const _Reach(this.f, this.color, this.line, this.h);
  final double f, h;
  final Color color, line;
  @override
  void paint(Canvas canvas, Size s) {
    final y = min(s.height, h) / 2 + 1;
    canvas.drawRect(Rect.fromLTWH(0, 2, 1, s.height - 4), Paint()..color = line);
    canvas.drawRect(Rect.fromLTRB(0, y - 1.5, s.width * f, y + 1.5), Paint()..color = color);
    canvas.drawCircle(Offset(s.width * f, y), 4.5, Paint()..color = color);
  }
  @override
  bool shouldRepaint(_Reach o) => o.f != f || o.color != color;
}
