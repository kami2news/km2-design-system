import 'dart:math';
import 'package:flutter/widgets.dart';
import 'theme.dart';

String km2Yen(int v) => '${v.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',')}\u00A0円';
String _num(int v) => v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

/// 目盛りの間隔。数字どうしが重ならない、いちばん細かい切りのよい値
int _step(double pxPerYen, double labelWidth) {
  for (final v in const [1000, 2000, 5000, 10000, 20000, 50000, 100000, 200000, 500000]) {
    if (v * pxPerYen >= labelWidth + 12) return v;
  }
  return 1000000;
}

/// 合計と予算を、1 本の金額の軸で見せる
class Km2AmountTotal extends StatelessWidget {
  const Km2AmountTotal({super.key, required this.used, required this.budget, required this.pace});
  final int used, budget, pace;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, w = box.maxWidth;
    final top = max(used, budget), k = w / top, left = budget - used, over = left < 0;
    final note = over ? '${km2Yen(left)} 超え' : '残り ${km2Yen(left)}', nw = km2Width(context, note, 16, bold: true);
    final step = _step(k, km2Width(context, _num(top), 12));
    // 大きい数字は、幅に入る大きさまで落とす
    final big = [56.0, 28.0].firstWhere((z) => km2Width(context, _num(used), z) + 40 * s <= w, orElse: () => 20);
    final besides = km2Width(context, _num(used), big) + 40 * s + 16 + nw <= w;
    final paceText = '今日までの目安 ${km2Yen(pace)}', pw = km2Width(context, paceText, 12, bold: true);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(label: '使った金額 ${km2Yen(used)}、予算 ${km2Yen(budget)}、$note', excludeSemantics: true, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        T(_num(used), big, color: c.brandInk), const SizedBox(width: 4),
        Padding(padding: EdgeInsets.only(bottom: big > 40 ? 8 * s : 2), child: T('円', big > 20 ? 20 : 14, color: c.brandInk)),
        const Spacer(),
        if (besides) Padding(padding: EdgeInsets.only(bottom: 6 * s), child: T(note, 16, bold: true, color: over ? c.dangerInk : c.ink)),
      ])),
      if (!besides) ExcludeSemantics(child: T(note, 16, bold: true, align: TextAlign.right, color: over ? c.dangerInk : c.ink)),
      const SizedBox(height: 4),
      SizedBox(height: 12 + 16 + 8 + 18 * s + 4, child: CustomPaint(
        painter: _Total(c, k, used, budget, pace, step),
        child: Stack(clipBehavior: Clip.none, children: [
          for (var v = 0; v <= top; v += step)
            if (v == 0 || v * k <= w - km2Width(context, _num(v), 12) / 2) Positioned(top: 38, left: v == 0 ? 0 : v * k - 50 * s, width: v == 0 ? null : 100 * s, child: T(_num(v), 12, color: c.ink2, align: v == 0 ? null : TextAlign.center)),
        ]),
      )),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: max(0, min(pace * k - 4, w - pw - 4))),
        Expanded(child: T(paceText, 12, bold: true, color: c.warn, lines: 2)),
      ]),
    ]);
  });
}

class _Total extends CustomPainter {
  const _Total(this.c, this.k, this.used, this.budget, this.pace, this.step);
  final Km2Colors c;
  final double k;
  final int used, budget, pace, step;
  @override
  void paint(Canvas canvas, Size s) {
    Paint p(Color x) => Paint()..color = x;
    final u = used * k, b = budget * k;
    if (used < budget) {
      canvas.drawRect(Rect.fromLTRB(u + 2, 4, b, 5), p(c.ink2));
      for (final x in [u + 2, b - 1]) { canvas.drawRect(Rect.fromLTWH(x, 0, 1, 9), p(c.ink2)); }
    }
    canvas.drawRect(Rect.fromLTRB(0, 12, min(u, b), 28), p(c.brandStroke));
    if (used < budget) canvas.drawRect(Rect.fromLTRB(u, 12, b, 28), p(c.sunken));
    if (used > budget) canvas.drawRect(Rect.fromLTRB(b, 12, u, 28), p(c.danger));
    canvas.drawRect(Rect.fromLTRB(0, 28, s.width, 29), p(c.strong));
    for (var v = 0; v * k <= s.width + .5; v += step) { canvas.drawRect(Rect.fromLTWH(min(v * k, s.width - 1), 28, 1, 8), p(c.strong)); }
    canvas.drawRect(Rect.fromLTWH(b - 2, 9, 3, 26), p(c.ink));
    canvas.drawRect(Rect.fromLTWH(pace * k - 1, 9, 2, 19), p(c.surface));
    canvas.drawRect(Rect.fromLTRB(pace * k - 1, 28, pace * k + 1, s.height), p(c.warn));
  }
  @override
  bool shouldRepaint(_Total o) => true;
}

/// 分類ごとの金額。全部の行が同じ目盛りに乗るので、棒の長さをそのまま比べられる
class Km2AmountRows extends StatelessWidget {
  const Km2AmountRows({super.key, required this.rows});
  final List<(Km2Category, int, int)> rows;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, wide = box.maxWidth / s >= 460;
    String rest((Km2Category, int, int) r) => r.$2 > r.$3 ? '${km2Yen(r.$2 - r.$3)} 超え' : 'あと ${km2Yen(r.$3 - r.$2)}';
    final lw = wide ? 112 * s : 0.0, rw = wide ? rows.map((r) => km2Width(context, rest(r), 14, bold: true)).reduce(max) + 12 : 0.0;
    final gw = box.maxWidth - lw - rw - 2, top = rows.map((r) => max(r.$2, r.$3)).reduce(max), k = gw / top;
    final step = _step(k, km2Width(context, _num(top), 12));
    Widget restText((Km2Category, int, int) r) => T(rest(r), 14, bold: r.$2 > r.$3, color: r.$2 > r.$3 ? c.dangerInk : c.ink);
    Widget bar((Km2Category, int, int) r) => SizedBox(height: 36, child: CustomPaint(size: const Size(double.infinity, 36), painter: _Row(c, k, r.$1, r.$2, r.$3, step)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: EdgeInsets.only(left: lw, right: rw), child: SizedBox(height: 18 * s + 8, child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(child: CustomPaint(painter: _Ticks(c.strong, k, step))),
        for (var v = 0; v * k <= gw + .5; v += step)
          if (v == 0 || v * k + km2Width(context, _num(v), 12) / 2 <= gw + rw + 2) Positioned(left: v == 0 ? 0 : v * k - 50 * s, width: v == 0 ? null : 100 * s, top: 0, child: T(_num(v), 12, color: c.ink2, align: v == 0 ? null : TextAlign.center)),
      ]))),
      for (final r in rows) Semantics(label: '${r.$1.name}、${km2Yen(r.$2)}、予算 ${km2Yen(r.$3)}、${rest(r)}', excludeSemantics: true, child: Padding(padding: const EdgeInsets.only(top: 12), child: wide
        ? Row(children: [
            SizedBox(width: lw, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [T(r.$1.name, 14, bold: true), T(km2Yen(r.$2), 12, color: c.ink2)])),
            SizedBox(width: gw + 2, child: bar(r)),
            SizedBox(width: rw, child: Align(alignment: Alignment.centerRight, child: restText(r))),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.end, spacing: 12, children: [
              Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 8, children: [T(r.$1.name, 14, bold: true), T(km2Yen(r.$2), 12, color: c.ink2)]),
              restText(r),
            ]),
            bar(r),
          ]))),
      const SizedBox(height: 12),
      Padding(padding: EdgeInsets.only(left: lw), child: Row(children: [Container(width: 3, height: 14, color: c.ink), const SizedBox(width: 8), Expanded(child: T('太い線が予算の上限', 12, color: c.ink2, lines: 2))])),
    ]);
  });
}

class _Ticks extends CustomPainter {
  const _Ticks(this.color, this.k, this.step);
  final Color color;
  final double k;
  final int step;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    canvas.drawRect(Rect.fromLTWH(0, s.height - 1, s.width, 1), p);
    for (var v = 0; v * k <= s.width + .5; v += step) { canvas.drawRect(Rect.fromLTWH(min(v * k, s.width - 1), s.height - 7, 1, 7), p); }
  }
  @override
  bool shouldRepaint(_Ticks o) => o.k != k || o.color != color || o.step != step;
}

class _Row extends CustomPainter {
  const _Row(this.c, this.k, this.cat, this.used, this.budget, this.step);
  final Km2Colors c;
  final double k;
  final Km2Category cat;
  final int used, budget, step;
  @override
  void paint(Canvas canvas, Size s) {
    for (var v = 0; v * k <= s.width + .5; v += step) { canvas.drawRect(Rect.fromLTWH(v * k, 0, 1, s.height), Paint()..color = c.hair); }
    final base = min(used, budget) * k;
    canvas.save();
    canvas.translate(0, 6);
    Km2PatternPainter(cat.pattern, cat.color, unit: 3, border: true).paint(canvas, Size(base, 24));
    if (used > budget) canvas.drawRect(Rect.fromLTRB(base, 0, used * k, 24), Paint()..color = c.danger);
    canvas.restore();
    canvas.drawRect(Rect.fromLTWH(budget * k - 1, 0, 3, 36), Paint()..color = c.ink);
  }
  @override
  bool shouldRepaint(_Row o) => true;
}
