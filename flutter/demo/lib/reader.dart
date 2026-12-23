// 「ぱらぱらPDF」の読む画面。1 つの仕事に集中するので、メニューを隠して「戻る」を出す。
// オリジナルは下の小口（ページの束）: なぞるとページがめくれ、付箋は上に飛び出す
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';
import 'pages.dart';
import 'shelf.dart';

class ReaderPage extends StatelessWidget {
  const ReaderPage(this.m, {super.key});
  final ShelfModel m;

  @override
  Widget build(BuildContext context) {
    final d = m.reading!, c = context.km2, s = context.textScale, slide = d.face == Face.slide, ratio = slide ? .75 : 1.38, marked = d.marks.contains(m.page);
    return LayoutBuilder(builder: (context, box) {
      final two = !slide && !context.phone && box.maxWidth > box.maxHeight * 1.05, step = two ? 2 : 1, left = two ? m.page - m.page % 2 : m.page;
      void go(int p) => m.turn(p.clamp(0, d.pages - 1));
      final range = two && left + 1 < d.pages ? '${left + 1}〜${left + 2}' : '${left + 1}';
      Widget sheet(int p) => p >= d.pages ? const SizedBox() : AspectRatio(aspectRatio: 1 / ratio, child: Semantics(image: true, label: '${d.title}の ${p + 1} ページ目', child: CustomPaint(painter: _Sheet(d, p, d.marks.contains(p), c))));
      return CallbackShortcuts(
        bindings: {
          for (final k in [LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.pageDown]) SingleActivator(k): () => go(left + step),
          for (final k in [LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.pageUp]) SingleActivator(k): () => go(left - step),
          const SingleActivator(LogicalKeyboardKey.home): () => go(0), const SingleActivator(LogicalKeyboardKey.end): () => go(d.pages - 1),
        },
        child: FocusScope(autofocus: true, child: Column( // 端のページでボタンが押せなくなっても、矢印キーが効き続けるように枠で囲む
         crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Km2PageBar(d.title, back: '本棚', onBack: m.close, tools: [Km2Button(marked ? '付箋をはがす' : '付箋を貼る', onField: true, onTap: m.stick)]),
          Expanded(child: ColoredBox(color: c.sunken, child: GestureDetector(
            behavior: HitTestBehavior.opaque, excludeFromSemantics: true,
            onTapUp: (t) => go(left + (t.localPosition.dx < box.maxWidth / 2 ? -step : step)),
            onHorizontalDragEnd: (t) { final v = t.primaryVelocity ?? 0; if (v.abs() > 80) go(left + (v < 0 ? step : -step)); },
            child: Padding(padding: EdgeInsets.fromLTRB(context.phone ? 10 : 24, 18, context.phone ? 10 : 24, 14), child: Center(child: two
              ? Row(mainAxisSize: MainAxisSize.min, children: [Flexible(child: sheet(left)), const SizedBox(width: 2), Flexible(child: left + 1 < d.pages ? sheet(left + 1) : AspectRatio(aspectRatio: 1 / ratio))])
              : sheet(left))),
          ))),
          Container(
            decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.edge))), padding: EdgeInsets.symmetric(horizontal: context.phone ? 8 : 16, vertical: 8),
            child: Builder(builder: (context) {
              final back = Km2IconButton(Km2Glyph.left, label: '前のページ', onTap: left == 0 ? null : () => go(left - step));
              final next = Km2IconButton(Km2Glyph.right, label: '次のページ', onTap: left + step >= d.pages ? null : () => go(left + step));
              final where = SizedBox(width: km2Width(context, '${d.pages}〜${d.pages} / ${d.pages}', 14, bold: true) + 16 * s, child: Semantics(liveRegion: true, label: '${d.pages} ページのうち $range ページ', excludeSemantics: true, child: T('$range / ${d.pages}', 14, bold: true, align: TextAlign.center)));
              // スマホでは束を横いっぱいに使えるように、2 段にする
              return context.phone ? Column(mainAxisSize: MainAxisSize.min, children: [_Edge(d, m.page, go), FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [back, where, next]))])
                : Row(children: [back, next, where, Expanded(child: _Edge(d, m.page, go))]);
            }),
          ),
        ])),
      );
    });
  }
}

/// 紙 1 枚と、上に貼った付箋
class _Sheet extends CustomPainter {
  const _Sheet(this.d, this.page, this.marked, this.c);
  final Doc d;
  final int page;
  final bool marked;
  final Km2Colors c;
  @override
  void paint(Canvas canvas, Size s) {
    paintPage(canvas, s, d, page);
    canvas.drawRect((Offset.zero & s).deflate(.5), Paint()..color = const Color(0xFF6E6E6E)..style = PaintingStyle.stroke..strokeWidth = 1);
    if (!marked) return;
    final r = Rect.fromLTWH(s.width - 44, -10, 18, 34);
    canvas.drawRect(r, Paint()..color = c.tintEdge);
    canvas.drawRect(r, Paint()..color = Km2Colors.black..style = PaintingStyle.stroke..strokeWidth = 1);
  }
  @override
  bool shouldRepaint(_Sheet o) => o.d != d || o.page != page || o.marked != marked || o.c.field != c.field;
}

/// 小口。1 本の線が 1 ページ（多いときは数ページ）で、黒い所がいまのページ。
/// 本棚の本と同じく、ページの多い書類ほど長い
class _Edge extends StatelessWidget {
  const _Edge(this.d, this.page, this.go);
  final Doc d;
  final int page;
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final h = context.touch ? 44.0 : 36.0, step = max(1, d.pages ~/ 20), w = min(box.maxWidth, max(160.0, d.pages * 10 + 8.0));
    void at(double x) => go(((x - 4) / (w - 8) * d.pages).floor());
    String say(int p) => '${p.clamp(0, d.pages - 1) + 1} ページ';
    return Align(alignment: context.phone ? Alignment.center : Alignment.centerLeft, heightFactor: 1, child: Semantics(
      slider: true, label: 'ページの束', value: say(page), increasedValue: say(page + step), decreasedValue: say(page - step), onIncrease: () => go(page + step), onDecrease: () => go(page - step),
      child: MouseRegion(cursor: SystemMouseCursors.resizeLeftRight, child: GestureDetector(
        behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTapDown: (t) => at(t.localPosition.dx), onHorizontalDragUpdate: (t) => at(t.localPosition.dx),
        child: CustomPaint(size: Size(w, h), painter: _EdgePainter(d, page, context.km2)),
      )),
    ));
  });
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter(this.d, this.page, this.c);
  final Doc d;
  final int page;
  final Km2Colors c;
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTRB(4, 10, s.width - 4, s.height - 4), n = d.pages, w = r.width / n, ink = Paint()..color = c.dark ? c.ink : Km2Colors.black;
    for (final p in d.marks) {
      final t = Rect.fromLTWH(r.left + (p + .5) * w - 3, 2, 6, 14);
      canvas.drawRect(t, Paint()..color = c.tintEdge);
      canvas.drawRect(t, Paint()..color = ink.color..style = PaintingStyle.stroke..strokeWidth = 1);
    }
    canvas.drawRect(r, Paint()..color = Km2Colors.white);
    final every = max(1, (3 / w).ceil()); // 線の間が 3 px を切らないように間引く
    for (var i = every; i < n; i += every) { canvas.drawRect(Rect.fromLTWH(r.left + i * w, r.top, 1, r.height), Paint()..color = const Color(0xFF9A9A9A)); }
    canvas.drawRect(r.deflate(.5), Paint()..color = ink.color..style = PaintingStyle.stroke..strokeWidth = 1);
    final x = r.left + (page + .5) * w, half = max(2.0, min(w / 2, 6.0));
    canvas.drawRect(Rect.fromLTRB(x - half, r.top - 4, x + half, r.bottom + 4), Paint()..color = Km2Colors.black);
    if (c.dark) canvas.drawRect(Rect.fromLTRB(x - half, r.top - 4, x + half, r.bottom + 4), Paint()..color = c.ink..style = PaintingStyle.stroke..strokeWidth = 1);
  }
  @override
  bool shouldRepaint(_EdgePainter o) => o.d != d || o.page != page || o.c.field != c.field || o.c.dark != c.dark;
}
