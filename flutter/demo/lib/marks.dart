// アプリの印。形は、それぞれの主役の画面にあるもの
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';

final _ink = Paint()..color = Km2Colors.black, _paper = Paint()..color = Km2Colors.white;
void _box(Canvas c, double l, double t, double r, double b, Paint p, [double k = 1.6]) => c.drawRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(k)), p);

/// スケジュール: 終わった予定と、「いま」の線にかかる予定。線は端から端まで通す
void scheduleMark(Canvas c) {
  c.drawRect(const Rect.fromLTRB(0, 27.4, 48, 30), _ink);
  _box(c, 9, 9, 22.5, 23, _paper, 2);
  _box(c, 25.5, 16, 39, 39, _ink, 2);
}

/// ぱらぱらPDF: 棚板に立つ、ページの束が見える本
void pdfMark(Canvas c) {
  c.drawRect(const Rect.fromLTRB(0, 36.4, 48, 39), _ink);
  c.drawRect(const Rect.fromLTRB(11, 9, 26, 37), _ink);
  for (var i = 0; i < 3; i++) { c.drawRect(Rect.fromLTWH(27.4 + i * 3.6, 9, 2.4, 27.4), _paper); }
}
