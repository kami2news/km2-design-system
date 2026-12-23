import 'dart:math';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 選んだものに重ねて置く。画面の外や操作欄の下に隠れたら、見える所までスクロールする
class Km2Reveal extends StatefulWidget {
  const Km2Reveal(this.trigger, {super.key});

  /// これが変わるたびに動かす
  final Object trigger;
  @override
  State<Km2Reveal> createState() => _RevealState();
}

class _RevealState extends State<Km2Reveal> {
  @override
  void initState() { super.initState(); _show(); }
  @override
  void didUpdateWidget(Km2Reveal old) { super.didUpdateWidget(old); if (old.trigger != widget.trigger) _show(); }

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
