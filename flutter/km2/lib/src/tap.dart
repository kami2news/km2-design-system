import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'theme.dart';

typedef Km2TapBuilder = Widget Function(BuildContext context, bool hover, bool pressed);

/// 押せるものの土台。キーボードの Enter・Space、フォーカスの枠、読み上げの名前をまとめて持つ
class Km2Tap extends StatefulWidget {
  const Km2Tap({super.key, required this.label, required this.onTap, required this.builder, this.selected, this.order, this.radius = 4});
  final String label;
  final VoidCallback? onTap;
  final Km2TapBuilder builder;
  final bool? selected;

  /// 読み上げの順番（時刻など）
  final double? order;
  final double radius;
  @override
  State<Km2Tap> createState() => _Km2TapState();
}

class _Km2TapState extends State<Km2Tap> {
  bool hover = false, pressed = false, focus = false;
  @override
  Widget build(BuildContext context) {
    final c = context.km2;
    return Semantics(
      button: true, focusable: widget.onTap != null, focused: focus, enabled: widget.onTap != null, selected: widget.selected, label: widget.label, onTap: widget.onTap, excludeSemantics: true, container: true, sortKey: widget.order == null ? null : OrdinalSortKey(widget.order!),
      child: FocusableActionDetector(
        enabled: widget.onTap != null,
        mouseCursor: SystemMouseCursors.click,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { widget.onTap?.call(); return null; })},
        onShowHoverHighlight: (v) => setState(() => hover = v),
        onShowFocusHighlight: (v) => setState(() => focus = v),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => pressed = true),
          onTapUp: (_) => setState(() => pressed = false),
          onTapCancel: () => setState(() => pressed = false),
          child: CustomPaint(foregroundPainter: focus ? _Ring(c.ink, widget.radius) : null, child: widget.builder(context, hover, pressed)),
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

/// ボタン。高さは指で押す画面で 44、マウスの画面で 32
class Km2Button extends StatelessWidget {
  const Km2Button(this.label, {super.key, required this.onTap, this.primary = false, this.danger = false, this.selected});
  final String label;
  final VoidCallback? onTap;
  final bool primary, danger;
  final bool? selected;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale;
    final fill = primary || (selected ?? false);
    return Km2Tap(
      label: label, onTap: onTap, selected: selected,
      builder: (_, hover, pressed) => Container(
        constraints: BoxConstraints(minHeight: context.touch ? 44 : 32, minWidth: context.touch ? 44 : 32),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4 * s),
        decoration: BoxDecoration(
          color: fill ? (hover || pressed ? Color.lerp(c.brand, c.ink, .18) : c.brand) : (hover || pressed ? c.sunken : c.surface),
          border: fill ? null : Border.all(color: c.strong), borderRadius: BorderRadius.circular(4),
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: T(label, 14, bold: true, lines: 2, align: TextAlign.center, color: fill ? c.on : (danger ? c.dangerInk : c.ink))),
      ),
    );
  }
}

enum Km2Glyph { left, right, plus, close }

class Km2IconButton extends StatelessWidget {
  const Km2IconButton(this.glyph, {super.key, required this.label, required this.onTap, this.order});
  final Km2Glyph glyph;
  final String label;
  final double? order;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, d = context.touch ? 44.0 : 32.0;
    return Km2Tap(
      label: label, onTap: onTap, order: order,
      builder: (_, hover, pressed) => Container(
        width: d, height: d,
        decoration: BoxDecoration(color: hover || pressed ? c.sunken : c.surface, border: Border.all(color: c.strong), borderRadius: BorderRadius.circular(4)),
        child: CustomPaint(painter: _GlyphPainter(glyph, c.ink)),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.g, this.color);
  final Km2Glyph g;
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1.5..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final o = s.center(Offset.zero);
    Path l(List<Offset> a) => Path()..addPolygon([for (final e in a) o + e], false);
    switch (g) {
      case Km2Glyph.left: canvas.drawPath(l(const [Offset(2.5, -5.5), Offset(-3, 0), Offset(2.5, 5.5)]), p);
      case Km2Glyph.right: canvas.drawPath(l(const [Offset(-2.5, -5.5), Offset(3, 0), Offset(-2.5, 5.5)]), p);
      case Km2Glyph.plus: canvas.drawPath(l(const [Offset(-6, 0), Offset(6, 0)]), p); canvas.drawPath(l(const [Offset(0, -6), Offset(0, 6)]), p);
      case Km2Glyph.close: canvas.drawPath(l(const [Offset(-5, -5), Offset(5, 5)]), p); canvas.drawPath(l(const [Offset(5, -5), Offset(-5, 5)]), p);
    }
  }
  @override
  bool shouldRepaint(_GlyphPainter o) => o.g != g || o.color != color;
}
