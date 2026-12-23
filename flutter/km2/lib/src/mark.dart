import 'package:flutter/widgets.dart';

/// アプリの印（ホーム画面のアイコン）の土台。アプリの色の地に、黒と白の形だけを置く。
/// 形は、そのアプリの主役の画面にあるものから 1 つ選ぶ。文字・影・グラデーション・道具の絵は使わない。
/// draw は 48 × 48 の升目に描く。形は 9〜39 の間に収める
class Km2AppMark extends StatelessWidget {
  const Km2AppMark(this.draw, {super.key, required this.field, required this.size, this.square = false});
  final void Function(Canvas canvas) draw;
  final Color field;
  final double size;

  /// 端末が角を切り抜くとき（iOS・Android に渡す画像）は四角のまま出す
  final bool square;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _Mark(draw, field, square));
}

class _Mark extends CustomPainter {
  const _Mark(this.draw, this.field, this.square);
  final void Function(Canvas canvas) draw;
  final Color field;
  final bool square;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.scale(s.width / 48);
    final r = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 48, 48), Radius.circular(square ? 0 : 10));
    canvas.drawRRect(r, Paint()..color = field);
    draw(canvas);
  }
  @override
  bool shouldRepaint(_Mark o) => o.field != field || o.draw != draw || o.square != square;
}
