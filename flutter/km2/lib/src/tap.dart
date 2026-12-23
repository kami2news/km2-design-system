import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'theme.dart';

typedef Km2TapBuilder = Widget Function(BuildContext context, bool hover, bool pressed);

/// 押せるものの土台。キーボードの Enter・Space、フォーカスの枠、読み上げの名前をまとめて持つ
class Km2Tap extends StatefulWidget {
  const Km2Tap({super.key, required this.label, required this.onTap, required this.builder, this.selected, this.order, this.radius = 6, this.ring, this.autofocus = false, this.expanded, this.focusNode});

  /// 開いたときに最初に選ばれているようにする
  final bool autofocus;
  final String label;
  final VoidCallback? onTap;
  final Km2TapBuilder builder;

  /// フォーカスの枠の色（色の面の上では黒）
  final Color? ring;
  final bool? selected;

  /// 押すと下に開くものは、いま開いているかどうか
  final bool? expanded;
  final FocusNode? focusNode;

  /// 読み上げの順番（時刻など）
  final double? order;
  final double radius;
  @override
  State<Km2Tap> createState() => _Km2TapState();
}

class _Km2TapState extends State<Km2Tap> {
  bool hover = false, pressed = false, focus = false;

  /// 押して選択が移ったときは枠を出さない（キーボードで動いたときだけ出す）
  bool quiet = false;
  late final FocusNode _own = FocusNode();
  FocusNode get node => widget.focusNode ?? _own;
  @override
  void dispose() { _own.dispose(); super.dispose(); }

  /// 押した所からキーボードで続けられるように、選択も移しておく
  void _take() { if (!node.hasPrimaryFocus) { quiet = true; node.requestFocus(); } }
  void _press() { _take(); widget.onTap!(); }

  @override
  Widget build(BuildContext context) {
    final c = context.km2;
    return Semantics(
      button: true, focusable: widget.onTap != null, focused: focus, enabled: widget.onTap != null, selected: widget.selected, expanded: widget.expanded, label: widget.label, onTap: widget.onTap == null ? null : _press, onFocus: widget.onTap == null ? null : _take, excludeSemantics: true, container: true, sortKey: widget.order == null ? null : OrdinalSortKey(widget.order!),
      child: FocusableActionDetector(
        enabled: widget.onTap != null, autofocus: widget.autofocus, focusNode: node,
        mouseCursor: SystemMouseCursors.click,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { widget.onTap?.call(); return null; })},
        onShowHoverHighlight: (v) => setState(() => hover = v),
        onShowFocusHighlight: (v) => setState(() => focus = v),
        onFocusChange: (v) { if (!v) quiet = false; },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap == null ? null : _press,
          onTapDown: (_) => setState(() => pressed = true),
          onTapUp: (_) => setState(() => pressed = false),
          onTapCancel: () => setState(() => pressed = false),
          child: CustomPaint(foregroundPainter: focus && !quiet ? _Ring(widget.ring ?? c.ink, widget.radius) : null, child: widget.builder(context, hover, pressed)),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring(this.color, this.radius);
  final Color color;
  final double radius;
  @override
  void paint(Canvas canvas, Size s) => canvas.drawRRect(
      RRect.fromRectAndRadius((Offset.zero & s).inflate(2), Radius.circular(radius + 2)),
      Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2);
  @override
  bool shouldRepaint(_Ring o) => o.color != color;
}

/// ボタン。主な操作はアプリの色、帯の上では白で塗る。高さは指で押す画面で 44、マウスの画面で 32。onField は色の面の上に置くとき
class Km2Button extends StatelessWidget {
  const Km2Button(this.label, {super.key, required this.onTap, this.primary = false, this.danger = false, this.onField = false, this.autofocus = false});
  final String label;
  final VoidCallback? onTap;
  final bool primary, danger, onField, autofocus;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, ink = onField ? c.onField : c.ink, fill = danger ? c.danger : (onField ? c.onField : c.accent), paper = danger ? c.surface : (onField ? c.field : c.onAccent), edge = onField ? c.onField : (danger ? c.danger : c.edge);
    return Km2Tap(
      label: label, onTap: onTap, ring: ink, autofocus: autofocus,
      builder: (_, hover, pressed) => Container(
        constraints: BoxConstraints(minHeight: context.touch ? 44 : 32, minWidth: context.touch ? 44 : 32),
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 4 * s),
        decoration: BoxDecoration(
          color: primary ? (hover || pressed ? Color.lerp(fill, paper, .2) : fill) : (hover || pressed ? ink.withValues(alpha: .1) : null),
          border: primary ? null : Border.all(color: edge), borderRadius: const BorderRadius.all(Km2Radius.control),
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: T(label, 14, lines: 2, align: TextAlign.center, color: primary ? paper : (danger ? c.danger : ink))),
      ),
    );
  }
}

/// 文字なしで使ってよい記号は、これだけ。ほかの操作は文字で書く。
/// 書体の線と同じく、太さ 2 で端は切り落とす
enum Km2Glyph { left, right, up, down, plus, minus, close, check }

/// 記号 1 つ。文字の拡大に合わせて大きくなる
class Km2Icon extends StatelessWidget {
  const Km2Icon(this.glyph, {super.key, this.color});
  final Km2Glyph glyph;
  final Color? color;
  @override
  Widget build(BuildContext context) { final s = context.textScale; return CustomPaint(size: Size.square(14 * s), painter: _GlyphPainter(glyph, color ?? context.km2.ink, s)); }
}

class Km2IconButton extends StatelessWidget {
  const Km2IconButton(this.glyph, {super.key, required this.label, required this.onTap, this.order, this.onField = false});
  final bool onField;
  final Km2Glyph glyph;
  final String label;
  final double? order;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, d = context.touch ? 44.0 : 32.0, ink = onField ? c.onField : c.ink;
    return Km2Tap(
      label: label, onTap: onTap, order: order, ring: ink,
      builder: (_, hover, pressed) => Container(
        width: d, height: d, alignment: Alignment.center,
        decoration: BoxDecoration(color: hover || pressed ? ink.withValues(alpha: .12) : null, borderRadius: const BorderRadius.all(Km2Radius.control)),
        child: Km2Icon(glyph, color: onTap == null ? ink.withValues(alpha: .35) : ink),
      ),
    );
  }
}

/// 戻るボタン。矢印だけにせず、戻る先の名前を書く
class Km2BackButton extends StatelessWidget {
  const Km2BackButton(this.to, {super.key, required this.onTap, this.onField = false});
  final String to;
  final VoidCallback onTap;
  final bool onField;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, ink = onField ? c.onField : c.ink, h = context.touch ? 44.0 : 32.0;
    return Km2Tap(
      label: '$toに戻る', onTap: onTap, ring: ink,
      builder: (_, hover, pressed) => Container(
        constraints: BoxConstraints(minHeight: h, minWidth: h), padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
        decoration: BoxDecoration(color: hover || pressed ? ink.withValues(alpha: .12) : null, borderRadius: const BorderRadius.all(Km2Radius.control)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Km2Icon(Km2Glyph.left, color: ink), const SizedBox(width: 2), Flexible(child: T(to, 14, color: ink))]),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.g, this.color, this.scale);
  final Km2Glyph g;
  final Color color;
  final double scale;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2;
    canvas.translate(s.width / 2, s.height / 2);
    canvas.scale(scale);
    void l(List<Offset> a) => canvas.drawPath(Path()..addPolygon(a, false), p);
    switch (g) {
      case Km2Glyph.left: l(const [Offset(2.5, -5.5), Offset(-3, 0), Offset(2.5, 5.5)]);
      case Km2Glyph.right: l(const [Offset(-2.5, -5.5), Offset(3, 0), Offset(-2.5, 5.5)]);
      case Km2Glyph.up: l(const [Offset(-5.5, 2.5), Offset(0, -3), Offset(5.5, 2.5)]);
      case Km2Glyph.down: l(const [Offset(-5.5, -2.5), Offset(0, 3), Offset(5.5, -2.5)]);
      case Km2Glyph.plus: l(const [Offset(-6, 0), Offset(6, 0)]); l(const [Offset(0, -6), Offset(0, 6)]);
      case Km2Glyph.minus: l(const [Offset(-6, 0), Offset(6, 0)]);
      case Km2Glyph.close: l(const [Offset(-5, -5), Offset(5, 5)]); l(const [Offset(5, -5), Offset(-5, 5)]);
      case Km2Glyph.check: l(const [Offset(-5.5, 0), Offset(-1.5, 4), Offset(5.5, -4)]);
    }
  }
  @override
  bool shouldRepaint(_GlyphPainter o) => o.g != g || o.color != color || o.scale != scale;
}
