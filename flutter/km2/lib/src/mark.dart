import 'package:flutter/widgets.dart';
import 'theme.dart';

typedef Km2MarkDraw = void Function(Canvas canvas, Paint white, Paint tint);

/// アプリの印（ホーム画面のアイコン）の土台。アプリの色の地に、白と薄い色の形だけを置く。
/// 形は、そのアプリの主役の画面にあるものから 1 つ選ぶ。文字・影・グラデーション・道具の絵は使わない。
/// draw は 48 × 48 の升目に描く。形は 9〜39 の間に収める
class Km2AppMark extends StatelessWidget {
  const Km2AppMark(this.draw, {super.key, required this.hue, required this.size, this.square = false});
  final Km2MarkDraw draw;
  final Km2Hue hue;
  final double size;

  /// 端末が角を切り抜くとき（iOS・Android に渡す画像）は四角のまま出す
  final bool square;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _Mark(draw, hue, square));
}

class _Mark extends CustomPainter {
  const _Mark(this.draw, this.hue, this.square);
  final Km2MarkDraw draw;
  final Km2Hue hue;
  final bool square;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.scale(s.width / 48);
    final r = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 48, 48), Radius.circular(square ? 0 : 10));
    canvas.drawRRect(r, Paint()..color = hue.color());
    draw(canvas, Paint()..color = Km2Colors.white, Paint()..color = hue.at(.76, .055));
  }
  @override
  bool shouldRepaint(_Mark o) => o.hue != hue || o.draw != draw || o.square != square;
}
