// アプリの印。形は、それぞれの主役の画面にあるもの
import 'package:flutter/widgets.dart';

void _box(Canvas c, double l, double t, double r, double b, Paint p, [double k = .5]) => c.drawRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(k)), p);

/// スケジュール: 終わった予定（薄い）と、「いま」の線にかかる予定。線は端から端まで通す
void scheduleMark(Canvas c, Paint white, Paint tint) {
  c.drawRect(const Rect.fromLTRB(0, 27.4, 48, 30), white);
  _box(c, 9, 9, 22.5, 23, tint);
  _box(c, 25.5, 16, 39, 39, white);
}

/// ぱらぱらPDF: 棚板に立つ、ページの束が見える本
void pdfMark(Canvas c, Paint white, Paint tint) {
  c.drawRect(const Rect.fromLTRB(0, 36.4, 48, 39), white);
  c.drawRect(const Rect.fromLTRB(11, 9, 26, 37), white);
  for (var i = 0; i < 3; i++) { c.drawRect(Rect.fromLTWH(27.8 + i * 3.6, 9, 2.2, 27.4), tint); }
}
