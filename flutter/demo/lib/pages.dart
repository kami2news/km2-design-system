// 試作のための PDF の中身。本物では、読み込んだファイルのページになる
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';
import 'shelf.dart';

const _slides = [
  ('前線とは', ['暖かい空気と冷たい空気は、すぐには混ざらない', 'その境目の面を前線面という', '前線面が地面と交わる所が前線'], 1),
  ('温暖前線', ['暖かい空気が、冷たい空気の上をゆるやかに上る', '広い範囲に雲ができ、雨が長く続きやすい', '通り過ぎると気温が上がる'], 2),
  ('寒冷前線', ['冷たい空気が、暖かい空気の下にもぐり込む', 'せまい範囲で強い雨になりやすい', '通り過ぎると気温が下がり、風向きが変わる'], 3),
  ('閉塞前線と停滞前線', ['寒冷前線が温暖前線に追いつくと、閉塞前線になる', '両側の空気の勢いがつり合うと、ほとんど動かない', '梅雨のころの前線は、停滞前線の例'], 0),
  ('温帯低気圧の一生', ['南北の気温の差が、発達のもとになる', '前線の上の小さな波から始まる', '閉塞が進むと、だんだん弱まる'], 0),
  ('天気図で確かめる', ['気圧の線の間が狭い所ほど、風が強い', '前線の記号は、進む側に付ける', '次の天気図と比べ、動いた向きと距離を測る'], 0),
];
const _parts = ['はじめに', '用意するもの', '進め方', '確かめ方', '記録の付け方', 'まとめ'];
const _texts = [
  'はじめに全体の流れを読み、どこで時間がかかるかを確かめておきます。途中でやり直せない所には印を付けておくと、あわてずに進められます。',
  '番号の付いた手順は、上から順に進めます。順番を入れ替えると、後の結果を比べられなくなることがあります。',
  '数字を書き写すときは、単位と、いつ・どこで測ったかも一緒に残します。後から見直したときに、理由をたどれるようにするためです。',
  'うまくいかなかったときも、消さずに残しておきます。同じ条件でもう一度試すと、原因が 1 つに絞れます。',
  '分からない言葉には付箋を貼り、読み終えてからまとめて調べます。先に最後まで読むほうが、早く理解できることもあります。',
  '終わったら、最初に立てた予想と比べます。違っていた所を 1 行で書いておくと、次に始めるときの手がかりになります。',
];
const _paper = [
  '長い期間の記録を比べるときは、測り方や場所が途中で変わっていないかを先に確かめる。変わっていれば、その前後で値の出方が違うことがある。',
  '年ごとの値は大きく上下する。1 年だけを見て増えた、減ったと言うことはできないので、10 年ごとの平均を取り、その動きを比べた。',
  '記録のない年は空けたままにし、前後の値から作ることはしなかった。空いた年が続く期間は、図の中で分かるように示した。',
  '気温との関係を調べたところ、冬のはじめの気温との結び付きがいちばん強かった。ただし、風や雪の影響は分けられていない。',
];

/// 1 ページを描く。横幅 360 の紙に描いてから、必要な大きさに伸ばす
void paintPage(Canvas canvas, Size size, Doc d, int page) {
  const w = 360.0;
  final k = size.width / w, h = size.height / k, line = Paint()..color = const Color(0xFF8A8A8A)..style = PaintingStyle.stroke..strokeWidth = 1;
  canvas.save();
  canvas.clipRect(Offset.zero & size);
  canvas.scale(k);
  canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = Km2Colors.white);
  double text(String t, double x, double y, double width, double fs, {bool bold = false, TextAlign align = TextAlign.left, double lh = 1.7, bool dry = false}) {
    final p = TextPainter(text: TextSpan(text: t, style: km2Text(12, Km2Colors.black, bold: bold).copyWith(fontSize: fs, height: lh)), textDirection: TextDirection.ltr, textAlign: align)..layout(minWidth: width, maxWidth: width);
    if (!dry) p.paint(canvas, Offset(x, y));
    final out = p.height;
    p.dispose();
    return out;
  }
  if (d.face == Face.slide) {
    if (page == 0) { text(d.title, 32, h * .32, w - 64, 24, bold: true, lh: 1.4); }
    else {
      final (t, items, fig) = _slides[(page - 1) % _slides.length];
      final tw = fig == 0 ? w - 48 : 170.0;
      text(t, 24, 20, w - 48, 19, bold: true, lh: 1.4);
      var y = 62.0;
      for (final x in items) { canvas.drawRect(Rect.fromLTWH(24, y + 8.5, 5, 5), Paint()..color = Km2Colors.black); y += text(x, 36, y, tw - 12, 12.5) + 8; }
      if (fig > 0) _front(canvas, Rect.fromLTWH(208, 74, 128, 104), fig, text);
      text('${page + 1}', 24, h - 26, w - 48, 9, align: TextAlign.right);
    }
  } else if (d.face == Face.form) {
    text(page == 0 ? d.title : '${d.title}（続き）', 30, 26, w - 60, 17, bold: true, align: TextAlign.center, lh: 1.4);
    for (final (i, t) in const ['記入日', '氏名', '住所', '電話番号', '期間', '備考'].indexed) {
      final r = Rect.fromLTWH(30, 84 + i * 52, w - 60, i == 5 ? 110 : 52);
      canvas.drawRect(r, line); canvas.drawRect(Rect.fromLTWH(r.left, r.top, 72, r.height), line); text(t, r.left + 10, r.top + 16, 60, 11);
    }
  } else {
    final paper = d.face == Face.paper, cols = paper ? 2 : 1, gap = 18.0, cw = (w - 60 - gap * (cols - 1)) / cols;
    var top = 32.0;
    if (page == 0) { top += text(d.title, 30, top, w - 60, 19, bold: true, align: paper ? TextAlign.center : TextAlign.left, lh: 1.4) + 16; }
    else { text(d.title, 30, 14, w - 60, 7.5); }
    var n = page * 5;
    for (var c = 0; c < cols; c++) {
      var y = top;
      for (var i = 0;; i++) {
        final x = 30 + c * (cw + gap), body = paper ? _paper[n % _paper.length] : _texts[n % _texts.length], fs = paper ? 8.6 : 10.8;
        if (i % 2 == 0 && c == 0 && !paper) { if (y + 100 > h - 40) break; text('${page + 1}.${i ~/ 2 + 1}　${_parts[(page + i ~/ 2) % _parts.length]}', x, y, cw, 13, bold: true); y += 28; }
        if (y + text(body, x, y, cw, fs, dry: true) > h - 36) break;
        y += text(body, x, y, cw, fs) + (paper ? 8 : 12); n++;
      }
    }
    text('${page + 1}', 30, h - 28, w - 60, 9, align: TextAlign.center);
  }
  canvas.restore();
}

/// 前線の断面。温暖前線はゆるやか、寒冷前線は急
void _front(Canvas canvas, Rect r, int kind, double Function(String, double, double, double, double) text) {
  final ink = Paint()..color = Km2Colors.black..style = PaintingStyle.stroke..strokeWidth = 1.6;
  final cold = Path(), warm = kind == 2 || kind == 1;
  if (warm) { cold..moveTo(r.left + 26, r.bottom)..lineTo(r.right, r.top + 34)..lineTo(r.right, r.bottom)..close(); }
  else { cold..moveTo(r.right - 30, r.bottom)..quadraticBezierTo(r.right - 34, r.top + 34, r.left + 34, r.top + 14)..lineTo(r.left, r.top + 14)..lineTo(r.left, r.bottom)..close(); }
  canvas.drawPath(cold, Paint()..color = const Color(0xFFD9D9D9));
  canvas.drawPath(cold, ink..strokeWidth = 1);
  canvas.drawLine(r.bottomLeft, r.bottomRight, ink..strokeWidth = 1.6);
  text('暖かい空気', warm ? r.left + 2 : r.right - 60, r.top + (warm ? 12 : 0), 66, 9.5);
  text('冷たい空気', warm ? r.right - 58 : r.left + 8, r.bottom - 26, 60, 9.5);
}
