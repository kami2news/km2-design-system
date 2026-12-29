import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';
import 'common.dart';
import 'data.dart';

/// 布の店。並べる（絵）・並べる（行）・読む（1 枚の絵）
class Cart {
  Cart(this.n, {this.how = '家に届ける', this.no = 0, Set<String>? c, Set<String>? p, Set<String>? m}) : c = {...?c}, p = {...?p}, m = {...?m};
  final Map<String, double> n;
  String how;
  int no;
  final Set<String> c, p, m;
  Cart copy() => Cart({...n}, how: how, no: no, c: c, p: p, m: m);
  List<Cloth> get list => [for (final f in cloths) if (n[f.id] != null) f];
  double get sum => list.fold(0, (a, f) => a + f.y * n[f.id]!);
}

const _ship = {'家に届ける': 600, '店で受け取る': 0};
String _kind(Cloth f) => f.p == '水玉' ? '水玉' : (f.p.contains('しま') ? 'しま' : (f.p.contains('格子') || f.p == '市松' ? '格子' : (f.p == '無地' ? '無地' : '和の柄')));
Km2Value<Cart> _cut(Cloth f, Cart s) => Km2Value.num('長さ', s.n[f.id] ?? 0, (x, n) => n == 0 ? x.n.remove(f.id) : x.n[f.id] = n.toDouble(), max: 10, by: .5, u: 'm', none: 'なし', said: (n) => n == 0 ? '${f.n}をかごから出した' : '${f.n}を ${half(n)} m にした');

Km2Core<Cart> shop({double pace = 1}) => Km2Core(
  name: '布の店', title: '布', pace: pace, list: false, copy: (s) => s.copy(), first: Cart({}), seed: [((s) => s.n['f0'] = 1.5, '青海波・藍を 1.5 m にした')], load: opening(const ['布の一覧を読んでいます', '残りの長さを確かめています']),
  screens: [
    Km2List<Cart, Cloth>(
      id: 'cloths', name: '布', icon: Km2Icons.grid, look: Km2ListLook.tile, ratio: 7 / 6, unit: '種', hint: '布を押すと、長さを決めてかごに入れられます', of: (_, _) => cloths, idOf: (f) => f.id,
      show: (f, s) => Km2Cell(f.n, b: '${f.m}、1 m ${yen(f.y)}', pic: ClothPic(f, 22), c: s.n[f.id] == null ? null : '${half(s.n[f.id]!)} m'),
      vals: (f, s) => [Km2Value.info('素材', '${f.m} 100%'), Km2Value.info('幅', '${f.w} cm'), Km2Value.info('1 m', yen(f.y)), _cut(f, s)], acts: (f, _) => [Km2Act('実物に近い大きさで見る', open: ('cloth', f.id))],
      sifts: [Km2Sift('色', at: (s) => s.c, opts: [...dyes.keys], match: (f, t) => f.c == t), Km2Sift('柄', at: (s) => s.p, opts: ['無地', 'しま', '格子', '水玉', '和の柄'], match: (f, t) => _kind(f) == t), Km2Sift('素材', at: (s) => s.m, opts: ['綿', '麻', '毛', '絹'], match: (f, t) => f.m == t)],
      top: (s, l, _) { final c = s.list.length, w = [...s.c, ...s.p, ...s.m]; return Km2Now('${l.length} 種の布', sub: w.isEmpty ? '50 cm きざみで切ります' : '${cloths.length} 種のうち、${w.join('・')}', sum: c == 0 ? null : ('かご $c 種', yen(s.sum)), acts: [if (c > 0) const Km2Act('かごを見る', view: 'cart')]); }),
    Km2List<Cart, Cloth>(
      id: 'cart', name: 'かご', icon: Km2Icons.cart, unit: '種', pic: 84, badge: (s) => s.list.length, of: (s, _) => s.list, idOf: (f) => f.id, vals: (f, s) => [_cut(f, s)],
      show: (f, s) => Km2Cell(f.n, b: '${f.m}、幅 ${f.w} cm、1 m ${yen(f.y)}', pic: ClothPic(f, 14), edit: '長さ', e: yen(f.y * (s.n[f.id] ?? 0))),
      none: (s, _) => s.list.isNotEmpty ? null : Km2Empty(s.no > 0 ? '注文を受け付けました' : 'かごは空です', text: s.no > 0 ? '注文 ${s.no} の布は、1 月 6 日ごろに用意できます。' : '布を押して長さを決めると、ここに入ります。', act: const Km2Act('布を見る', view: 'cloths')),
      rows: (s, _) => [const Km2Row.head('合計の計算'), Km2Row('布 ${s.list.length} 種', b: '${half(s.n.values.fold(0.0, (a, b) => a + b))} m', e: yen(s.sum)), Km2Row('送る代金', b: s.how, e: yen(_ship[s.how]!)), Km2Row.sum('合計', yen(s.sum + _ship[s.how]!))],
      top: (s, l, _) {
        final t = yen(s.sum + _ship[s.how]!);
        return Km2Now('合計 $t', sub: '布 ${l.length} 種、${s.how}', vals: [Km2Value.one('受け取り方', s.how, [..._ship.keys], (x, t) => x.how = t)], acts: [Km2Act('注文する', check: Km2Check('この内容で注文しますか', facts: [('払うお金', t), ('受け取り方', s.how), ('払い方', '登録ずみのカード')], note: '布は注文のあとすぐに切るので、取り消せません。', yes: '$tを払う', no: 'かごに戻る'),
          send: wire(const ['つないでいます', '注文を送っています', 'お店の返事を待っています']), doing: '注文しています', failed: '注文は、まだ終わっていません', keep: 'かごの中身は、このまま残っています。お金は払われていません', said: '$tの注文をした', wall: '布はもう切り始めているので、注文は戻せません。', set: (x) { x.n.clear(); x.no = x.no == 0 ? 1041 : x.no + 1; })]);
      }),
  ],
  deep: {
    'cloth': Km2Read(name: '実物に近い大きさ', solo: true, exists: (_, i) => cloths.any((f) => f.id == i), show: (_, i) => Km2Page(pic: ClothPic(by(cloths, (f) => f.id == i), 37.8, ruler: true)),
      top: (s, i) { final f = by(cloths, (f) => f.id == i), n = s.n[f.id] ?? 0; return Km2Now(f.n, sub: '${f.m} 100%、幅 ${f.w} cm、1 m ${yen(f.y)}${n > 0 ? '、かごに ${half(n)} m' : ''}', acts: [if (n < 10) Km2Act(n > 0 ? 'もう 50 cm 入れる' : '1 m をかごに入れる', said: '${f.n}を ${n > 0 ? half(n + .5) : 1} m にした', key: 'len$i', set: (x) => x.n[f.id] = n > 0 ? n + .5 : 1)]); }),
  });

/// 布の柄。z は 1 cm を何 px で描くか
class ClothPic extends StatelessWidget {
  const ClothPic(this.f, this.z, {super.key, this.ruler = false});
  final Cloth f;
  final double z;
  final bool ruler;
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: SizedBox.expand(child: CustomPaint(painter: _Weave(f, z, ruler ? context.km2 : null, MediaQuery.devicePixelRatioOf(context)))));
}

class _Weave extends CustomPainter {
  const _Weave(this.f, this.z, this.k, this.dpr);
  final Cloth f;
  final double z, dpr;
  final Km2Look? k;
  static final _sheets = <(String, double, double), ui.Image>{};
  static final _tiles = <(String, String), (Size, ui.Picture)>{};

  /// 柄 1 つ分（cm）
  static (Size, ui.Picture) _tile(String p, String dye) => _tiles.putIfAbsent((p, dye), () {
        final (a, b, c0) = dyes[dye]!;
        final rec = ui.PictureRecorder(), c = Canvas(rec);
        Paint fill(Color x) => Paint()..color = x;
        Paint pen(Color x, double w) => Paint()..color = x..style = PaintingStyle.stroke..strokeWidth = w;
        void poly(List<(double, double)> l, Color x) => c.drawPath(Path()..addPolygon([for (final (x, y) in l) Offset(x, y)], true), fill(x));
        final h3 = 1.5 * math.sqrt(3), size = switch (p) { 'しま' => const Size(2.4, 8), '細じま' => const Size(3.2, 8), '格子' => const Size(2, 2), '大格子' => const Size(5, 5), '水玉' => const Size(1.6, 1.6), '市松' => const Size(2.4, 2.4), '青海波' => const Size(3, 1.5), '麻の葉' => Size(4.5, h3), '七宝' => const Size(2, 2), '鱗' => const Size(1.8, 1.6), '矢がすり' => const Size(2, 3), _ => const Size(8, 8) };
        final w = size.width, h = size.height;
        c.clipRect(Offset.zero & size);
        c.drawRect((Offset.zero & size).inflate(.05), fill(a));
        void v(double x, double t, Color q) => c.drawLine(Offset(x, -1), Offset(x, h + 1), pen(q, t));
        void hz(double y, double t, Color q) => c.drawLine(Offset(-1, y), Offset(w + 1, y), pen(q, t));
        switch (p) {
          case 'しま': v(.3, .08, b); v(.6, .08, b); v(1.5, .5, b);
          case '細じま': for (var x = .2; x < w; x += .4) { v(x, .07, b); }
          case '格子': final q = b.withValues(alpha: .5); c.drawRect(const Rect.fromLTWH(0, 0, 1, 2), fill(q)); c.drawRect(const Rect.fromLTWH(0, 0, 2, 1), fill(q));
          case '大格子': final q = c0.withValues(alpha: .6); c.drawRect(const Rect.fromLTWH(0, 0, 1.6, 5), fill(q)); c.drawRect(const Rect.fromLTWH(0, 0, 5, 1.6), fill(q)); v(3.3, .16, b); hz(3.3, .16, b);
          case '水玉': c.drawCircle(const Offset(.4, .4), .22, fill(b)); c.drawCircle(const Offset(1.2, 1.2), .22, fill(b));
          case '市松': c.drawRect(const Rect.fromLTWH(0, 0, 1.2, 1.2), fill(b)); c.drawRect(const Rect.fromLTWH(1.2, 1.2, 1.2, 1.2), fill(b));
          case '青海波': for (final (x, y) in const [(0.0, .75), (3.0, .75), (1.5, 1.5), (0.0, 2.25), (3.0, 2.25), (1.5, 3.0)]) { c.drawCircle(Offset(x, y), 1.46, fill(a)); for (final r in const [1.42, 1.02, .62]) { c.drawCircle(Offset(x, y), r, pen(b, .09)); } }
          case '七宝': for (final (x, y) in const [(0.0, 0.0), (2.0, 0.0), (0.0, 2.0), (2.0, 2.0), (1.0, 1.0)]) { c.drawCircle(Offset(x, y), 1, pen(b, .09)); }
          case '鱗': poly(const [(0, 1.6), (.9, 0), (1.8, 1.6)], b);
          case '矢がすり': for (final y in const [0.0, -3.0, 3.0]) { poly([(0, y), (.5, y + .5), (.5, y + 2), (0, y + 1.5)], b); poly([(1, y), (.5, y + .5), (.5, y + 2), (1, y + 1.5)], b); poly([(1, y + 1.5), (1.5, y + 2), (1.5, y + 3.5), (1, y + 3)], b); poly([(2, y + 1.5), (1.5, y + 2), (1.5, y + 3.5), (2, y + 3)], b); }
          case '麻の葉':
            final q = pen(b, .055);
            Offset at(double x, double y, double r, int d) => Offset(x + r * math.cos(d * math.pi / 180), y + r * math.sin(d * math.pi / 180));
            for (final (x, y) in [(0.0, 0.0), (4.5, 0.0), (0.0, h), (4.5, h), (2.25, h / 2), (0.0, h / 2), (4.5, h / 2), (1.5, 0.0), (3.0, 0.0), (1.5, h), (3.0, h), (.75, h / 2), (3.75, h / 2)]) {
              for (var d = 0; d < 360; d += 60) { final o = Offset(x, y), p1 = at(x, y, 1.5, d), p2 = at(x, y, 1.5, d + 60), p3 = at(x, y, .866, d + 30); c..drawLine(o, p1, q)..drawLine(p1, p2, q)..drawLine(o, p3, q)..drawLine(p3, p1, q)..drawLine(p3, p2, q); }
            }
        }
        return (size, rec.endRecording());
      });

  @override
  void paint(Canvas canvas, Size s) {
    final (t, p) = _tile(f.p, f.c);
    final key = (f.id, z, dpr);
    final img = _sheets[key] ??= () { final w = (t.width * z * dpr).round(), h = (t.height * z * dpr).round(), r = ui.PictureRecorder(); Canvas(r)..scale(w / t.width, h / t.height)..drawPicture(p); return r.endRecording().toImageSync(w, h); }();
    canvas.drawRect(Offset.zero & s, Paint()..shader = ui.ImageShader(img, TileMode.repeated, TileMode.repeated, Matrix4.diagonal3Values(1 / dpr, 1 / dpr, 1).storage));
    // 織り目
    final a = Paint()..color = const Color(0x12FFFFFF), b = Paint()..color = const Color(0x1A000000);
    for (var y = .5; y < s.height; y += 3) { canvas.drawLine(Offset(0, y), Offset(s.width, y), a); }
    for (var x = .5; x < s.width; x += 3) { canvas.drawLine(Offset(x, 0), Offset(x, s.height), b); }
    final k = this.k;
    if (k == null) return;
    // ものさし（1 目盛り 1 cm）
    final edge = Paint()..color = k.c.card, ink = Paint()..color = k.c.ink;
    canvas..drawRect(Rect.fromLTWH(0, 0, s.width, 30), edge)..drawRect(Rect.fromLTWH(0, 0, 36, s.height), edge);
    void no(String t, Offset o) { final q = TextPainter(text: TextSpan(text: t, style: k.text(.75, lh: 1.2)), textDirection: TextDirection.ltr)..layout(); q.paint(canvas, o); q.dispose(); }
    for (var i = 1; i * z < math.max(s.width, s.height); i++) {
      final p = i * z, five = i % 5 == 0, l = five ? 14.0 : 8.0;
      if (p < s.width) { canvas.drawLine(Offset(p, 0), Offset(p, l), ink); if (five) no('$i${i == 5 ? ' cm' : ''}', Offset(p + 3, 13)); }
      if (p < s.height) { canvas.drawLine(Offset(0, p), Offset(l, p), ink); if (five) no('$i', Offset(17, p - 7)); }
    }
  }

  @override
  bool shouldRepaint(_Weave o) => o.f != f || o.z != z || o.k != k || o.dpr != dpr;
}
