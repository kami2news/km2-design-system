import 'package:km2/km2.dart';
import 'common.dart';

/// 申し込み。書き込む
class Entry {
  Entry([Map<String, String>? v, this.sent = false]) : v = {...?v};
  final Map<String, String> v;
  bool sent;
  int get people => int.parse(v['num']!.split(' ').first);
}

const _bed = {'部屋': 6000, 'テント': 3500}, _meal = {'朝と夜': 1800, '朝だけ': 700, 'いらない': 0};
Km2Core<Entry> form({double pace = 1}) => Km2Core(
  name: '冬の合宿', title: '申し込み', pace: pace, copy: (s) => Entry(s.v, s.sent), first: Entry({'num': '1 人', 'bed': '部屋'}), seed: [((s) => s.v['num'] = '3 人', '人数を 3 人にした'), ((s) => s.v['meal'] = '朝と夜', '食事を朝と夜にした')],
  screens: [
    Km2Form(id: 'main', name: '申し込み', icon: Km2Icons.exam, title: '冬の合宿', note: '1 月 6 日までに出してください', noteSent: '届きました', of: (s, id) => s.v[id] ?? '', put: (s, id, v) => s.v[id] = v, sent: (s) => s.sent, after: (_) => const Km2Now('出しました', sub: '返事は 1 月 8 日までに来ます'),
      asks: [const Km2Ask('name', '名前', hint: '名前を書く', max: 20), const Km2Ask('day', '行く日', opts: ['1/9（土）', '1/16（土）', '1/23（土）', '1/30（土）']), Km2Ask('num', '人数', opts: [for (var n = 1; n < 9; n++) '$n 人']), const Km2Ask('bed', '泊まる所', opts: ['部屋', 'テント']), const Km2Ask('meal', '食事', opts: ['朝と夜', '朝だけ', 'いらない']), const Km2Ask('memo', '伝えること', hint: 'なくてもよい', need: false)],
      rows: (s) { final n = s.people, bed = s.v['bed']!, meal = s.v['meal'] ?? '', b = _bed[bed]! * n, m = (_meal[meal] ?? 0) * n; return [const Km2Row.head('参加費'), Km2Row('泊まる所', b: '$bed ${yen(_bed[bed]!)} × $n 人', e: yen(b)), Km2Row('食事', b: meal.isEmpty ? 'まだ選んでいません' : '$meal ${yen(_meal[meal]!)} × $n 人', e: yen(m)), Km2Row.sum('合計', yen(b + m))]; },
      send: (s) => Km2Act('この内容で出す', short: '出す', soon: '出します', wait: 5, send: wire(const ['つないでいます', '申し込みを送っています', '届いたか確かめています']), doing: '申し込みを出しています', failed: 'まだ出せていません', keep: '書いた内容は、このまま残っています', said: '申し込みを出した', wall: '申し込みは、もう届いています。', set: (x) => x.sent = true,
        back: Km2Act('取り下げを頼む', note: '相手に、取り下げの知らせが届きます', said: '申し込みを取り下げた', wall: '取り下げたあとは、もう一度出してください。', set: (x) => x.sent = false, check: Km2Check('申し込みを取り下げますか', facts: [('行く日', s.v['day'] ?? ''), ('人数', s.v['num']!)], note: 'もう一度出すと、受け付けの順番が後ろになります。', yes: '取り下げる', red: true)))),
  ]);
