import 'package:flutter/widgets.dart';
import 'core.dart';
import 'field.dart';
import 'icons.dart';
import 'look.dart';
import 'model.dart';
import 'tap.dart';
import 'ui.dart';

/// 欄 1 つ。opts があれば選ぶ欄。need が false なら、なくても出せる
class Km2Ask {
  const Km2Ask(this.id, this.name, {this.opts = const [], this.hint = '', this.max, this.need = true, this.secret = false});
  final String id, name, hint;
  final List<String> opts;
  final int? max;
  final bool need, secret;
}

/// 型「書き込む」: 欄を上から順にうめて、出す。「あと 2 つで出せます」と、次に書く欄は、型が数える
class Km2Form<S> extends Km2Screen<S> {
  Km2Form({super.id, required super.name, super.icon, super.badge, this.title, this.note = '', this.noteSent = '', required this.asks, required this.of, required this.put, required this.send, this.sent, this.after, this.rows, this.top});
  final String? title;
  final String note, noteSent;
  final List<Km2Ask> asks;
  final String Function(S s, String id) of;
  final void Function(S s, String id, String v) put;
  final Km2Act<S> Function(S s) send;
  final bool Function(S s)? sent;
  final Km2Now<S> Function(S s)? after;
  final List<Km2Row> Function(S s)? rows;

  /// 状態の言葉を替えるとき（l は、まだの欄）
  final Km2Now<S>? Function(S s, List<Km2Ask> l)? top;
  bool _sent(S s) => sent?.call(s) ?? false;
  List<Km2Ask> _lack(S s) => [for (final f in asks) if (f.need && of(s, f.id).isEmpty) f];
  Km2Value<S> _val(Km2Ask f, S s) => _sent(s) ? Km2Value.info(f.name, f.secret ? '' : of(s, f.id)) : (f.opts.isEmpty ? Km2Value.text(f.name, of(s, f.id), (x, t) => put(x, f.id, t), max: f.max, none: 'まだ', said: (_) => '${f.name}を書いた', turn: f.secret) : Km2Value.one(f.name, of(s, f.id).isEmpty ? 'まだ' : of(s, f.id), f.opts, (x, t) => put(x, f.id, t)));
  @override
  List<Km2Thing<S>> things(S s, String? i) => [for (final f in asks) Km2Thing(f.id, f.name, vals: [_val(f, s)])];
  @override
  List<Km2Row> side(S s, String? i, {bool low = false, bool two = false}) => rows?.call(s) ?? const [];
  @override
  Km2Now<S> now(S s, String? i) {
    if (_sent(s)) return after?.call(s) ?? const Km2Now('出しました');
    final l = _lack(s), t = top?.call(s, l);
    final act = l.isEmpty ? send(s) : Km2Act<S>('${l.first.name}${l.first.opts.isEmpty ? 'を書く' : 'を選ぶ'}', focus: 'ask|${l.first.id}');
    return Km2Now(t?.name ?? (l.isEmpty ? '出せます' : 'あと ${l.length} つで出せます'), sub: t?.sub ?? (l.isEmpty ? 'ぜんぶ書けました' : '${l.map((f) => f.name).join('と、')}がまだです'), acts: [act]);
  }

  @override
  List<Widget> draw(BuildContext context, Km2Core<S> core, S s, String? i, Km2Box box) {
    final k = context.km2, c = k.c, done = _sent(s), first = done ? null : _lack(s).firstOrNull, w = (box.w > 860 ? 860.0 : box.w) - k.mx * 2, name = 7.5 * k.fs * k.s, room = k.low ? w : w - name - 12 - 3.2 * k.fs * k.s - 12;
    Widget row(Km2Ask f, bool last) {
      final v = of(s, f.id), no = f.need && v.isEmpty && !done, val = _val(f, core.now), node = core.fields['ask|${f.id}'] ??= FocusNode(debugLabel: f.id);
      final mark = done || !f.need && v.isEmpty ? null : (v.isEmpty ? T('まだ', em: .875, b: true, color: c.acc) : Km2Icon(Km2Icons.check, color: c.ok));
      final e = core.err?.key == '${f.id}|${f.name}' ? core.err : null;
      final input = done ? T(f.secret ? '' : (v.isEmpty ? 'なし' : v), b: true, lines: null)
          : f.opts.isEmpty ? Km2Field(label: f.name, value: e?.text ?? of(core.now, f.id), hint: f.hint, error: e?.why, node: node, secret: f.secret, height: 44, mark: f == first, onChanged: (t) => core.typing(core.ctx, f.id, val, t), onDone: (t) => core.wrote(core.ctx, f.id, val, t))
          : Focus(focusNode: node..skipTraversal = true, child: CustomPaint(foregroundPainter: f == first ? Km2Ring(c.acc, 4, .5, width: 2) : null, child: Km2Control(core, core.ctx, f.id, val, room: room, height: 44, pad: k.low ? 26 : 32)));
      final box = Container(constraints: BoxConstraints(minHeight: k.low ? 0 : 80), padding: EdgeInsets.fromLTRB(0, 10, 0, k.low ? 12 : 10), decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line), bottom: last ? BorderSide(color: c.line) : BorderSide.none)),
        child: k.low ? Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [Row(children: [Expanded(child: ExcludeSemantics(child: T(f.name, b: true))), ?mark]), input])
          : Row(children: [SizedBox(width: name, child: ExcludeSemantics(child: T(f.name, b: true, lines: 2))), const SizedBox(width: 12), Expanded(child: Align(alignment: Alignment.centerLeft, child: input)), const SizedBox(width: 12), SizedBox(width: 3.2 * k.fs * k.s, child: Align(alignment: Alignment.centerRight, child: mark))]));
      return Semantics(key: ValueKey(f.id), container: true, explicitChildNodes: true, label: no ? '${f.name}、まだ' : null, child: box);
    }
    return [SliverToBoxAdapter(child: Align(alignment: Alignment.topLeft, child: SizedBox(width: w + k.mx * 2, child: Padding(padding: EdgeInsets.fromLTRB(k.mx, k.low ? 14 : 22, k.mx, 28), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.only(bottom: 12), child: Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 14, children: [Semantics(header: true, child: T(title ?? this.name, em: k.low ? 1.125 : 1.25, b: true, lines: null)), if (note.isNotEmpty) Km2Phrase(done ? noteSent : note, em: .9375, color: c.ink2)])),
      for (final (n, f) in asks.indexed) row(f, n == asks.length - 1),
    ])))))];
  }
}
