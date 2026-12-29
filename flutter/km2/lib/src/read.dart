import 'package:flutter/widgets.dart';
import 'core.dart';
import 'look.dart';
import 'model.dart';

/// 読むもの。by だれの、at いつ、h 見出し、text 段落、more 続き（返事など）。pic があれば、いっぱいに出す
class Km2Page {
  const Km2Page({this.by, this.at, this.h, this.text = const [], this.more = const [], this.pic});
  final String? by, at, h;
  final List<String> text;
  final List<Km2Page> more;
  final Widget? pic;
}

/// 型「読む」: 1 つのものを、じっくり見る。字の幅は 38 字まで
class Km2Read<S> extends Km2Screen<S> {
  Km2Read({super.id, required super.name, super.icon, super.hint, super.pane = Km2Pane.line, super.solo, required this.show, required this.top, this.rows, this.exists, this.none, this.onSeen, this.write});
  final Km2Page Function(S s, String? i) show;
  final Km2Now<S> Function(S s, String? i) top;
  final List<Km2Row> Function(S s, String? i)? rows;
  final bool Function(S s, String? i)? exists;
  final Km2Empty<S>? Function(S s, String? i)? none;
  final void Function(S s, String? i)? onSeen;
  final Km2Pen<S>? Function(S s, String? i)? write;
  @override
  Km2Now<S> now(S s, String? i) => top(s, i);
  @override
  bool has(S s, String? i) => exists?.call(s, i) ?? true;
  @override
  List<Km2Row> side(S s, String? i, {bool low = false, bool two = false}) => rows?.call(s, i) ?? const [];
  @override
  Km2Empty<S>? empty(S s, String? i) => none?.call(s, i);
  @override
  Km2Set<S>? seen(String? i) => onSeen == null ? null : (s) => onSeen!(s, i);
  @override
  Km2Pen<S>? pen(S s, String? i) => write?.call(s, i);
  @override
  List<Widget> draw(BuildContext context, Km2Core<S> core, S s, String? i, Km2Box box) {
    final k = context.km2, c = k.c, p = show(s, i), em = 17 / k.fs;
    if (p.pic != null) return [SliverToBoxAdapter(child: SizedBox(height: box.h, child: p.pic))];
    Widget part(Km2Page p, {bool head = true, bool reply = false}) => Container(
      margin: EdgeInsets.only(top: reply ? 32 : 0), padding: EdgeInsets.only(left: reply ? 20 : 0), decoration: reply ? BoxDecoration(border: Border(left: BorderSide(color: c.acc, width: 3))) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (head && (p.by != null || p.at != null)) Container(padding: const EdgeInsets.only(bottom: 10), margin: const EdgeInsets.only(bottom: 18), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))), child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [Expanded(child: T(p.by ?? '', em: em, b: true)), T(p.at ?? '', em: em * .9375, color: c.ink2)])),
        if (p.h != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: Semantics(header: true, child: T(p.h!, em: em * 1.25, b: true, lh: 1.4, lines: null))),
        for (final (n, t) in p.text.indexed) Padding(padding: EdgeInsets.only(top: n == 0 ? 0 : 17), child: Km2Phrase(t, em: em, lh: 1.9)),
      ]));
    final two = core.two;
    return [SliverToBoxAdapter(child: Align(alignment: two ? Alignment.topLeft : Alignment.topCenter, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: (two ? 42 : 38) * 17 * k.s + k.mx * 2), child: Padding(padding: EdgeInsets.fromLTRB(k.mx, k.low ? 18 : (two ? 20 : 28), k.mx, 32), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [part(p, head: !two), for (final m in p.more) part(m, reply: true)])))))];
  }
}
