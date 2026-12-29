import 'package:km2/km2.dart';
import 'common.dart';
import 'data.dart';

/// メール。並べる（行）と、読む
class Box {
  Box(this.m, {this.old = false, this.nx = 0, Set<String>? who, Set<String>? left}) : who = {...?who}, left = {...?left};
  final List<Mail> m;
  bool old;
  int nx;
  final Set<String> who, left;
  Box copy() => Box([for (final x in m) x.copy()], old: old, nx: nx, who: who, left: left);
  Mail of(String id) => m.firstWhere((x) => x.id == id);
  Mail? find(String? id) => m.where((x) => x.id == id).firstOrNull;
}

Km2Value<Box> _later(Mail m) => Km2Value.one('あとで', m.box == 'late' ? m.late : '', ['今夜', 'あす', '来週'], (x, t) => x.of(m.id)..box = 'late'..late = t, said: (t) => '${m.f}さんのメールを$tもう一度出す');
Km2Act<Box> _stow(Mail m, {bool sub = false}) => m.box == 'done' ? Km2Act('とどいたに戻す', sub: sub, said: '「${m.t}」を戻した', set: (x) => x.of(m.id).box = 'in') : Km2Act('しまう', sub: sub, did: 'しまった状態', said: '「${m.t}」をしまった', set: (x) => x.of(m.id).box = 'done');
Km2List<Box, Mail> _list(String b, String name, Km2IconData icon, Km2Empty<Box> none, {required Km2Now<Box> Function(Box s, List<Mail> l) top, List<Km2Sift<Box, Mail>> sifts = const [], int Function(Box s)? badge, Km2Act<Box>? Function(Box s)? tail}) => Km2List(
      id: b, name: name, icon: icon, many: true, unit: '通', sifts: sifts, badge: badge, tail: tail, of: (s, _) => [for (final m in s.m) if (m.box == b) m], idOf: (m) => m.id, group: (m) => m.d, on: const Km2On.open('read'), call: (m) => '${m.f}「${m.t}」',
      show: (m, _) => Km2Cell(m.f, b: m.t, d: m.b[0], e: b == 'late' ? m.late : m.h, m: m.rp ? '返事まち' : (m.re != null ? '返事ずみ' : ''), unread: m.un), none: (s, _) => s.m.any((m) => m.box == b) ? null : none, top: (s, l, _) => top(s, l),
      vals: (m, _) => [_later(m)], acts: (m, _) => [_stow(m), if (m.un) Km2Act('読んだことにする', sub: true, did: '読んだ状態', said: '「${m.t}」を読んだことにした', set: (x) => x.of(m.id).un = false)]);

/// 外から 1 通届く
void come(Km2Core<Box> core) => core.arrive((x) => x.m.insert(0, Mail('n${++x.nx}', '森', '畑の帰りに寄れますか', 'きょう', clock(), '人', const ['日曜の畑のあと、うちに寄れますか。', '大根がたくさんとれたので、持って帰ってください。'], un: true, rp: true)), '森さんから 1 通届いた');

Km2Core<Box> mail({double pace = 1}) {
  late final Km2Core<Box> core;
  return core = Km2Core(
    name: 'メール', pace: pace, list: false, copy: (s) => s.copy(), first: Box(mails()), load: opening(const ['つないでいます', '新しいメールを読んでいます']),
    screens: [
      _list('in', 'とどいた', Km2Icons.mail, const Km2Empty('ぜんぶ片づきました', text: '新しいメールが届くと、ここに出ます。'), badge: (s) => s.m.where((m) => m.box == 'in' && m.un).length,
        sifts: [Km2Sift('だれから', at: (s) => s.who, opts: ['人', 'お店', 'お知らせ'], match: (m, t) => m.k == t), Km2Sift('まだのもの', at: (s) => s.left, opts: ['読んでいない', '返事まち'], match: (m, t) => t == '返事まち' ? m.rp : m.un)],
        top: (s, l) {
          final a = s.m.where((m) => m.box == 'in').toList(), r = a.where((m) => m.rp).toList(), u = a.where((m) => m.un).length;
          if (l.length < a.length) return Km2Now('${l.length} 通に絞りました', sub: 'とどいた ${a.length} 通から');
          return Km2Now(r.isNotEmpty ? '返事まちが ${r.length} 通' : (u > 0 ? '読んでいない $u 通' : 'ぜんぶ読みました'), sub: '読んでいないのは $u 通、ぜんぶで ${a.length} 通', acts: [if (r.isNotEmpty) Km2Act('${r.last.f}さんに返事を書く', open: ('read', r.last.id), focus: 'pen')]);
        },
        tail: (s) => s.old ? null : Km2Act('11 月のメールを読む', turn: true, short: '読む', doing: '11 月のメールを読んでいます', failed: '読めませんでした', keep: 'いまあるメールは、このまま見られます', send: wire(const ['つないでいます', '11 月のメールを読んでいます']), set: (x) { if (!x.old) { x.m.addAll(older()); x.old = true; } })),
      _list('late', 'あとで', Km2Icons.waiting, const Km2Empty('あとで見るものはありません', text: 'メールの「あとで」を押すと、ここに入ります。'), top: (_, l) => Km2Now('${l.length} 通', sub: 'その時になったら、とどいたに出ます')),
      _list('done', 'しまった', Km2Icons.archive, const Km2Empty('しまったものはありません', text: '用のすんだメールを「しまう」と、ここに入ります。'), top: (_, l) => Km2Now('${l.length} 通', sub: '探せば、いつでも出てきます')),
    ],
    deep: {
      'read': Km2Read(name: '読む', pane: Km2Pane.open, exists: (s, i) { final m = s.find(i); return m != null && (core.view != 'in' || m.box == 'in'); }, onSeen: (x, i) => x.find(i)?.un = false,
        show: (s, i) { final m = s.of(i!); return Km2Page(by: m.f, at: '${m.d} ${m.h}', text: m.b, more: [if (m.re case (final t, final h)?) Km2Page(by: 'あなたの返事', at: h, text: [t])]); },
        rows: (s, i) { final m = s.of(i!), l = s.m.where((x) => x.f == m.f && x.id != i); return l.isEmpty ? const [] : [Km2Row.head('${m.f}さんとのやりとり'), for (final x in l) Km2Row(x.t, id: x.id, into: ('read', x.id))]; },
        top: (s, i) { final m = s.of(i!); return Km2Now(m.t, sub: '${m.f}、${m.d} ${m.h}', vals: [_later(m)], acts: [_stow(m, sub: m.rp && m.re == null)]); },
        write: (s, i) {
          final m = s.of(i!);
          return m.k != '人' || m.re != null ? null : Km2Pen(hint: '${m.f}さんへ返事を書く', yes: '送る', act: (t) => Km2Act('送る', wait: 5, soon: '送ります', stop: 'やめて直す', send: wire(const ['つないでいます', '返事を送っています', '届いたか確かめています']), doing: '返事を送っています', failed: 'まだ送れていません', keep: '書いた返事は、このまま残っています', said: '${m.f}さんへ返事を送った', wall: '返事は、もう届いています。', set: (x) => x.of(i)..re = (t, clock())..rp = false));
        }),
    });
}
