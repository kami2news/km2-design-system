import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'icons.dart';
import 'look.dart';

typedef Km2TapBuilder = Widget Function(BuildContext context, bool hover, bool pressed);

/// 押せるものの土台。Enter・Space、キーボードで来たときだけの枠、読み上げの名前、重ねたとき（onSee）をまとめて持つ
class Km2Tap extends StatefulWidget {
  const Km2Tap({super.key, required this.label, required this.onTap, required this.builder, this.onDouble, this.onSee, this.seeAfter = 60, this.selected, this.current, this.toggled, this.radio, this.expanded, this.radius = 4, this.out = 2, this.focusNode, this.autofocus = false, this.hint, this.onPress});
  final String label;
  final String? hint;
  final VoidCallback? onTap, onDouble, onPress;

  /// 重ねた・キーボードで来た（true）、離れた（false）。決める前に見せるため
  final ValueChanged<bool>? onSee;
  final int seeAfter;
  final Km2TapBuilder builder;
  /// radio は、どれか 1 つを選ぶ並びの 1 つ
  final bool? selected, current, toggled, radio, expanded;
  final double radius, out;
  final FocusNode? focusNode;
  final bool autofocus;

  /// 最後に使ったのがキーボードか。枠と試し見は、キーボードで来たときだけ出す（Km2App が決める）
  static bool keys = false;
  @override
  State<Km2Tap> createState() => _Km2TapState();
}

class _Km2TapState extends State<Km2Tap> {
  bool hover = false, pressed = false, ring = false, seen = false;
  Timer? wait;
  FocusNode? _own;
  FocusNode get node => widget.focusNode ?? (_own ??= FocusNode());
  @override
  void dispose() { wait?.cancel(); _own?.dispose(); super.dispose(); }
  void _see(bool v) {
    if (widget.onSee == null) return;
    wait?.cancel();
    if (v) { wait = Timer(Duration(milliseconds: widget.seeAfter), () { if (mounted) { seen = true; widget.onSee!(true); } }); }
    else if (seen) { seen = false; widget.onSee!(false); }
  }
  void _tap() { wait?.cancel(); seen = false; if (!node.hasPrimaryFocus && node.canRequestFocus) node.requestFocus(); widget.onTap!(); }
  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null, k = context.km2;
    return Semantics(
      container: true, button: widget.radio == null && widget.toggled == null, inMutuallyExclusiveGroup: widget.radio != null, enabled: on, focusable: on, focused: ring, label: widget.label, hint: widget.hint, selected: widget.current ?? widget.selected, checked: widget.radio ?? widget.toggled, expanded: widget.expanded, onTap: on ? _tap : null, onFocus: on ? node.requestFocus : null, excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: on, focusNode: node, autofocus: widget.autofocus, mouseCursor: on ? SystemMouseCursors.click : MouseCursor.defer,
        shortcuts: const {SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(), SingleActivator(LogicalKeyboardKey.space): ActivateIntent()},
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { widget.onTap?.call(); return null; })},
        onShowHoverHighlight: (v) { setState(() => hover = v); _see(v); },
        onShowFocusHighlight: (v) { v = v && Km2Tap.keys; if (v == ring) return; setState(() => ring = v); _see(v); },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque, onTap: on ? _tap : null, onLongPress: on ? widget.onPress : null,
          onTapDown: (_) => setState(() => pressed = true), onTapUp: (_) => setState(() => pressed = false), onTapCancel: () => setState(() => pressed = false),
          child: CustomPaint(foregroundPainter: ring ? Km2Ring(k.c.ink, widget.radius, widget.out) : null, child: widget.builder(context, hover && on, pressed && on)))));
  }
}

/// 選択の枠
class Km2Ring extends CustomPainter {
  const Km2Ring(this.color, this.radius, this.out, {this.width = 2, this.dash = false});
  final Color color;
  final double radius, out, width;
  final bool dash;
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius((Offset.zero & s).inflate(out), Radius.circular(math.max(0, radius + out * .5))), p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = width;
    if (!dash) return canvas.drawRRect(r, p);
    for (final m in (Path()..addRRect(r)).computeMetrics()) { for (var d = 0.0; d < m.length; d += 9) { canvas.drawPath(m.extractPath(d, d + 5), p); } }
  }
  @override
  bool shouldRepaint(Km2Ring o) => o.color != color || o.radius != radius || o.out != out || o.dash != dash;
}

/// ボタン。go は「次に押す所」で、紺で塗るのは 1 画面に 1 つだけ。red は戻せないことの確かめだけに使う
class Km2Button extends StatelessWidget {
  const Km2Button(this.label, {super.key, required this.onTap, this.go = false, this.red = false, this.fill = false, this.icon, this.count = 0, this.trailing, this.onSee, this.focusNode, this.expanded, this.height, this.autofocus = false, this.em = 1, this.tone});
  final String label;
  final VoidCallback? onTap;
  final bool go, red, fill, autofocus;
  final Km2IconData? icon, trailing;
  final int count;
  final ValueChanged<bool>? onSee;
  final FocusNode? focusNode;
  final bool? expanded;
  final double? height;
  final double em;
  final Color? tone;
  @override
  Widget build(BuildContext context) {
    final k = context.km2, c = k.c, off = onTap == null, solid = (go || red) && !off, ink = off ? c.ink2 : (red ? const Color(0xFFFFFFFF) : (go ? c.on : c.acc));
    return Km2Tap(label: count > 0 ? '$label、$count' : label, onTap: onTap, onSee: onSee, seeAfter: 260, focusNode: focusNode, expanded: expanded, autofocus: autofocus, builder: (_, hover, pressed) {
      final base = solid ? (red ? c.red : c.acc) : (off ? c.soft : c.card);
      return Container(
        constraints: BoxConstraints(minHeight: height ?? (go || red ? k.go : k.h)), padding: EdgeInsets.symmetric(horizontal: go || red ? 20 : 14, vertical: 4),
        decoration: BoxDecoration(color: pressed || hover ? (solid ? Color.lerp(base, c.bg, .12) : c.tint) : base, border: Border.all(color: solid ? base : (off ? c.line : c.ln)), borderRadius: BorderRadius.circular(4)),
        child: Row(mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) Padding(padding: const EdgeInsets.only(right: 6), child: Km2Icon(icon!, color: ink)),
          Flexible(child: T(label, em: em, b: true, color: ink, lines: 2, align: TextAlign.center, lh: 1.4)),
          if (count > 0) Padding(padding: const EdgeInsets.only(left: 6), child: Km2Count(count)),
          if (trailing != null) Padding(padding: const EdgeInsets.only(left: 4), child: Km2Icon(trailing!, size: 16, color: ink)),
        ]));
    });
  }
}

/// 記号だけのボタン。閉じる・たたむ・主役だけにする、に限って使う
class Km2IconButton extends StatelessWidget {
  const Km2IconButton(this.icon, {super.key, required this.label, required this.onTap, this.size = 36});
  final Km2IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  @override
  Widget build(BuildContext context) {
    final k = context.km2, z = math.max(k.touch ? 44.0 : size, 24 * k.s);
    return Km2Tap(label: label, onTap: onTap, out: -1, builder: (_, hover, pressed) => Container(width: z, height: z, alignment: Alignment.center, decoration: BoxDecoration(color: hover || pressed ? k.c.soft : null, borderRadius: BorderRadius.circular(4)), child: Km2Icon(icon, color: k.c.ink2)));
  }
}

/// 数の印
class Km2Count extends StatelessWidget {
  const Km2Count(this.n, {super.key, this.em = .8125});
  final Object n;
  final double em;
  @override
  Widget build(BuildContext context) {
    final k = context.km2;
    return Container(constraints: BoxConstraints(minWidth: 20 * k.s), padding: const EdgeInsets.symmetric(horizontal: 5), decoration: BoxDecoration(color: k.c.tint, borderRadius: BorderRadius.circular(3)), child: Text('$n', textAlign: TextAlign.center, style: k.text(em, b: true, color: k.c.acc, lh: 1.6)));
  }
}

/// 候補 1 つ
class Km2Chip {
  const Km2Chip(this.t, {this.on = false, this.n, this.off = false, this.say});
  final String t;

  /// 読み上げの言葉（短く書いたとき）
  final String? say;
  final bool on, off;

  /// 押す前に見せる、残る件数
  final int? n;
}

/// 選ぶもの。つないだ 1 本の枠にする。1 行に収まらないときは、幅のそろった表にする
class Km2Chips extends StatelessWidget {
  const Km2Chips({super.key, required this.label, required this.items, required this.onPick, this.onSee, this.see, this.fill = false, this.room, this.height, this.pad, this.many = false});
  final String label;
  final List<Km2Chip> items;
  final ValueChanged<int> onPick;

  /// 重ねた候補の番号。離れたら null
  final ValueChanged<int?>? onSee;
  final int? see;
  final bool fill, many;

  /// 使える幅。null なら親の幅
  final double? room, height;

  /// 字の左右の余白の合計
  final double? pad;
  @override
  Widget build(BuildContext context) {
    final k = context.km2;
    if (room != null) return _box(context, k, room!);
    return LayoutBuilder(builder: (context, b) => _box(context, k, b.maxWidth));
  }

  Widget _box(BuildContext context, Km2Look k, double room) {
    final h = height ?? k.h, raw = [for (final i in items) k.measure(i.t, 1, b: true) + (i.n == null ? 0 : k.measure('${i.n}', .8125) + 7 * k.s)], n = items.length;
    final nat = [for (final w in raw) math.max(h, w + (pad ?? (fill ? 16 : 24)))], sum = nat.fold(0.0, (a, b) => a + b);
    late final List<Rect> at;
    if (sum <= room) {
      final k0 = fill ? room / sum : 1.0;
      var x = 0.0;
      at = [for (final w in nat) Rect.fromLTWH((x += w * k0) - w * k0, 0, w * k0, h)];
    } else {
      // 列は、段の数を増やさない中で、いちばんそろう数にする（最後の段に 1 つだけ残さない）
      final cell = raw.reduce(math.max) + (items.any((i) => i.n != null) ? 14 : 8), most = math.max(1, math.min(n, room ~/ cell)), cols = (n / (n / most).ceil()).ceil(), w = room / cols;
      at = [for (var i = 0; i < n; i++) Rect.fromLTWH(w * (i % cols), h * (i ~/ cols), w, h)];
    }
    final size = Size(at.map((r) => r.right).reduce(math.max), at.last.bottom);
    int? hit(Offset p) { for (var i = 0; i < n; i++) { if (at[i].contains(p) && !items[i].off) return i; } return null; }
    final body = SizedBox(width: size.width, height: size.height, child: CustomPaint(
      painter: _ChipsPainter(k.c, at, items, see),
      child: Stack(children: [for (var i = 0; i < n; i++) Positioned.fromRect(rect: at[i], child: Km2Tap(
        label: items[i].say ?? items[i].t, radio: many ? null : items[i].on, toggled: many ? items[i].on : null, out: -3, onTap: items[i].off ? null : () => onPick(i), onSee: onSee == null ? null : (v) => onSee!(v ? i : null),
        builder: (_, hover, pressed) => ColoredBox(color: hover && !items[i].on ? k.c.tint.withValues(alpha: .55) : const Color(0x00000000), child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: T(items[i].t, b: items[i].on, color: items[i].off ? k.c.ink2.withValues(alpha: .55) : (items[i].on ? k.c.acc : k.c.ink))),
          if (items[i].n != null) Padding(padding: EdgeInsets.only(left: 7 * k.s), child: T('${items[i].n}', em: .8125, color: items[i].on ? k.c.acc : k.c.ink2)),
        ])))))]),
    ));
    return Semantics(label: label, container: true, explicitChildNodes: true, child: onSee == null || !k.touch ? body : GestureDetector(
      // 指は、なぞると試し見、離すと決まる
      onHorizontalDragStart: (d) => onSee!(hit(d.localPosition)), onHorizontalDragUpdate: (d) => onSee!(hit(d.localPosition)), onHorizontalDragCancel: () => onSee!(null), onHorizontalDragEnd: (_) { final i = see; onSee!(null); if (i != null) onPick(i); }, child: body));
  }
}

class _ChipsPainter extends CustomPainter {
  const _ChipsPainter(this.c, this.at, this.items, this.see);
  final Km2Colors c;
  final List<Rect> at;
  final List<Km2Chip> items;
  final int? see;
  @override
  void paint(Canvas canvas, Size size) {
    final rows = at.last.top > 0, line = Paint()..color = c.ln..style = PaintingStyle.stroke..strokeWidth = 1;
    const r = Radius.circular(4);
    RRect cell(int i) { final a = at[i].deflate(.5), first = i == 0, last = i == at.length - 1; return RRect.fromRectAndCorners(Rect.fromLTRB(a.left - (first || a.left < 1 ? 0 : 1), a.top - (a.top < 1 ? 0 : 1), a.right, a.bottom), topLeft: first ? r : Radius.zero, bottomLeft: first && !rows ? r : Radius.zero, topRight: last && !rows ? r : Radius.zero, bottomRight: last ? r : Radius.zero); }
    for (var i = 0; i < at.length; i++) { canvas.drawRRect(cell(i), Paint()..color = items[i].on || see == i ? c.tint : c.card); canvas.drawRRect(cell(i), line); }
    for (var i = 0; i < at.length; i++) { if (items[i].on) canvas.drawRRect(cell(i), Paint()..color = c.acc..style = PaintingStyle.stroke..strokeWidth = 1); }
    if (see != null) Km2Ring(c.acc, 2, -4, dash: true).paint(canvas..save()..translate(at[see!].left, at[see!].top), at[see!].size);
    if (see != null) canvas.restore();
  }
  @override
  bool shouldRepaint(_ChipsPainter o) => true;
}

/// 順に増える値。− と ＋ で動かし、真ん中を押すと候補が全部出る
class Km2Stepper extends StatelessWidget {
  const Km2Stepper({super.key, required this.label, required this.value, this.onLess, this.onMore, this.onOpen, this.open = false, this.width, this.room = double.infinity, this.bold = true});
  final String label, value;
  final bool bold;
  final VoidCallback? onLess, onMore, onOpen;
  final bool open;
  final double? width;

  /// 使える幅。狭いときは、− と ＋ を細くする
  final double room;
  @override
  Widget build(BuildContext context) {
    final k = context.km2, c = k.c, h = k.h, need = math.max(width ?? 4.6 * k.fs * k.s, k.measure(value, 1, b: bold) + 16), bw = math.min(h, math.max(32.0, (room - need - 2) / 2)), vw = math.min(need, math.max(24.0, room - 2 * bw - 2));
    Widget b(String t, String say, VoidCallback? f) => Km2Tap(label: '$labelを$say', onTap: f, out: -3, builder: (_, hover, pressed) => Container(width: bw, height: h - 2, alignment: Alignment.center, color: hover || pressed ? c.tint : null, child: T(t, em: 1.25, lh: 1, color: f == null ? c.ln : c.acc)));
    return Container(height: h, decoration: BoxDecoration(color: c.card, border: Border.all(color: c.ln), borderRadius: BorderRadius.circular(4)), child: Row(mainAxisSize: MainAxisSize.min, children: [
      b('−', '減らす', onLess),
      Km2Tap(label: '$label $value', expanded: onOpen == null ? null : open, onTap: onOpen, out: -3, builder: (_, hover, _) => Container(width: vw, height: h - 2, padding: const EdgeInsets.symmetric(horizontal: 6), alignment: Alignment.center, decoration: BoxDecoration(color: hover ? c.tint : null, border: Border(left: BorderSide(color: c.line), right: BorderSide(color: c.line))), child: T(value, b: bold))),
      b('＋', '増やす', onMore),
    ]));
  }
}
