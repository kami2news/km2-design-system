import 'package:km2/km2.dart';
import 'common.dart';
import 'data.dart';

/// 会計。並べる（札）と、並べる（行）
class Shop {
  Shop(this.n, this.cash, this.sales);
  final Map<String, int> n;
  int cash;
  final List<Sale> sales;
  Shop copy() => Shop({...n}, cash, [for (final x in sales) x.copy()]);
  int get total => pans.fold(0, (a, p) => a + p.y * (n[p.id] ?? 0));
  int get count => n.values.fold(0, (a, b) => a + b);
  int get paid => cash >= total ? cash : 0;
}

String _items(Map<String, int> l) => [for (final e in l.entries) '${by(pans, (p) => p.id == e.key).n}${e.value > 1 ? ' ${e.value}' : ''}'].join('、');
Km2Act<Shop> _refund(int no, int a, Map<String, int> l, {String name = '取り消す', String? note}) => Km2Act(name, note: note, check: Km2Check('$no 番の会計を取り消しますか', facts: [('返すお金', yen(a)), ('品物', _items(l))], note: 'お金を返すので、取り消しは戻せません。', yes: '${yen(a)}を返す', red: true),
    set: (s) => by(s.sales, (x) => x.no == no).off = true, said: '$no 番を取り消して、${yen(a)}を返した', wall: 'お金を返したあとは、もう一度会計し直してください。');

Km2Core<Shop> pan({double pace = 1}) => Km2Core(
  name: 'パン屋の会計', title: '注文', pace: pace, copy: (s) => s.copy(), first: Shop({}, 0, sales()), load: opening(const ['品物を読んでいます', '売上を読んでいます', 'つりせんを確かめています']),
  seed: [((s) => s.n['an'] = 1, 'あんパンを 1 つ入れた'), ((s) => s.n['kuro'] = 1, 'クロワッサンを 1 つ入れた'), ((s) => s.n['an'] = 2, 'あんパンを 2 つにした'), ((s) => s.n['cof'] = 1, 'コーヒーを 1 つ入れた'), ((s) => s.cash = 1000, 'お預かりを 1,000 円にした')],
  screens: [
    Km2List<Shop, Pan>(
      id: 'main', name: '会計', icon: Km2Icons.calculator, look: Km2ListLook.card, of: (_, _) => pans, idOf: (p) => p.id, group: (p) => p.k, tone: (g) => kinds[g]!,
      show: (p, s) => Km2Cell(p.n, b: yen(p.y), c: (s.n[p.id] ?? 0) > 0 ? '${s.n[p.id]}' : null), on: const Km2On.add(),
      add: (p, s) => Km2Act('${p.n}を足す', said: '${p.n}を ${(s.n[p.id] ?? 0) + 1} つにした', key: '${p.id}|数', set: (x) => x.n[p.id] = (x.n[p.id] ?? 0) + 1),
      vals: (p, s) => [Km2Value.num('数', s.n[p.id] ?? 0, (x, n) => n == 0 ? x.n.remove(p.id) : x.n[p.id] = n.round(), max: 20, u: 'つ')],
      rows: (s, _) => [for (final p in pans) if ((s.n[p.id] ?? 0) > 0) Km2Row(p.n, id: p.id, edit: '数', e: yen(p.y * s.n[p.id]!))],
      top: (s, _, _) {
        final t = s.total, c = s.paid, no = s.sales.length + 1;
        if (t == 0) return const Km2Now('合計 0 円', sub: '品物を押すと、ここに入ります');
        return Km2Now('合計 ${yen(t)}', sub: '${s.count} 点、今日 $no 組目', sum: ('おつり', yen(c > 0 ? c - t : 0)),
          vals: [Km2Value.one('お預かり', c > 0 ? num3(c) : 'ちょうど', ['ちょうど', for (final n in [1000, 2000, 5000, 10000].where((n) => n >= t).take(3)) num3(n)], (x, v) => x.cash = int.tryParse(v.replaceAll(',', '')) ?? 0, said: (v) => v == 'ちょうど' ? 'ちょうど受け取る' : 'お預かりを $v 円にした')],
          acts: [Km2Act('会計する', said: '$no 番、${yen(t)}を会計した', wall: 'お金を受け取ったあとなので、会計は戻せません。', back: _refund(no, t, {...s.n}, name: '$no 番の会計を取り消す', note: '${yen(t)}を返した記録が残ります'), set: (x) { x.sales.insert(0, Sale(no, clock(), {...x.n}, t)); x.n.clear(); x.cash = 0; })]);
      }),
    Km2List<Shop, Sale>(
      id: 'sales', name: '売上', icon: Km2Icons.receipt, hint: '会計を押すと、取り消せます', of: (s, _) => s.sales, idOf: (x) => 'n${x.no}', call: (x) => '${x.no} 番の会計',
      show: (x, _) => Km2Cell(_items(x.l), no: '${x.no}', b: x.t, e: x.off ? '取り消し' : yen(x.a), off: x.off),
      vals: (x, _) => [Km2Value.info('時刻', x.t), Km2Value.info('金額', yen(x.a)), Km2Value.info('品物', _items(x.l))], acts: (x, _) => [if (!x.off) _refund(x.no, x.a, x.l)],
      rows: (s, _) {
        final h = <int, int>{};
        for (final x in s.sales) { if (!x.off) h.update(int.parse(x.t.split(':')[0]), (n) => n + x.a, ifAbsent: () => x.a); }
        final m = h.values.fold(1, (a, b) => a > b ? a : b);
        return [const Km2Row.head('時間ごと'), for (final k in h.keys.toList()..sort()) Km2Row('$k 時台', e: yen(h[k]!), bar: h[k]! / m * 100)];
      },
      top: (s, _, _) { final l = s.sales.where((x) => !x.off), o = s.sales.length - l.length; return Km2Now('今日は ${yen(l.fold(0, (a, x) => a + x.a))}', sub: '${l.length} 組${o > 0 ? '、取り消し $o 件' : ''}'); }),
  ]);
