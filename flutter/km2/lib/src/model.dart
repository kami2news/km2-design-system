import 'package:flutter/widgets.dart';
import 'core.dart';
import 'icons.dart';
import 'look.dart';

/// 中身を変える。渡されるのは写しなので、そのまま書き換えてよい
typedef Km2Set<S> = void Function(S s);

/// 進みぐあい（いくつ目の工程か、何をしているか、あと何秒か）
class Km2Progress {
  const Km2Progress(this.step, this.of, this.text, this.left);
  final int step, of;
  final String text;
  final double left;
}

typedef Km2Report = void Function(Km2Progress p);

/// 選べる候補 1 つ
class Km2Opt<S> {
  const Km2Opt(this.t, this.set, {this.short, this.said, this.n, this.on = false});
  final String t;
  final Km2Set<S> set;

  /// 並べるときの短い書き方
  final String? short;

  /// 記録に残す言葉
  final String? said;
  final int? n;
  final bool on;
}

/// 書いた言葉を読んだ結果。読めなければ err に、どう書けばよいかを入れる
class Km2Heard<S> {
  const Km2Heard(this.t, this.set, {this.said}) : err = null;
  const Km2Heard.wrong(String this.err) : t = '', set = null, said = null;
  final String t;
  final String? err, said;
  final Km2Set<S>? set;
}

/// 直せる値。one 選ぶ、num 数、text 書く、info 見るだけ
class Km2Value<S> {
  const Km2Value._(this.k, this.v, {this.opts = const [], this.seq = false, this.turn = false, this.rare = false, this.many = false, this.read, this.raw = '', this.number = false, this.ro = false});
  final String k, v, raw;
  final List<Km2Opt<S>> opts;

  /// seq 順に増える値、turn 見る所を変えるだけ（記録しない）、rare めったに変えない、many 2 つ以上選べる、ro 見るだけ
  final bool seq, turn, rare, many, number, ro;
  final Km2Heard<S> Function(String t)? read;

  factory Km2Value.one(String k, String v, List<String> l, void Function(S s, String t) set, {String Function(String t)? said, String Function(String t)? short, bool turn = false, bool rare = false}) =>
      Km2Value._(k, v, turn: turn, rare: rare, opts: [for (final t in l) Km2Opt(t, (s) => set(s, t), said: said?.call(t), short: short?.call(t))]);
  factory Km2Value.num(String k, num v, void Function(S s, num n) set, {num min = 0, required num max, num by = 1, String u = '', String? none, String Function(num n)? said, bool turn = false}) {
    String f(num n) => n == 0 && none != null ? none : '${_n(n)}${u.isEmpty ? '' : ' $u'}';
    final count = ((max - min) / by).round() + 1;
    return Km2Value._(k, f(v), seq: true, turn: turn, opts: [for (var i = 0; i < count; i++) if (min + by * i case final n) Km2Opt(f(n), (s) => set(s, n), short: count < 9 && u.isNotEmpty && max < 100 ? _n(n) : null, said: said?.call(n))]);
  }
  static String _n(num n) => n == n.roundToDouble() ? '${n.round()}' : '$n';
  factory Km2Value.text(String k, String v, void Function(S s, String t) set, {int? max, String none = 'なし', String Function(String t)? said, bool number = false, bool turn = false}) => Km2Value._(k, v.isEmpty ? none : v, raw: v, number: number, turn: turn, read: (t) {
        final x = t.trim();
        if (number) {
          final d = x.replaceAllMapped(RegExp('[０-９]'), (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xFEE0)).replaceAll(RegExp('[^0-9]'), '');
          return d.isEmpty ? const Km2Heard.wrong('数字で書いてください') : Km2Heard(d, (s) => set(s, d), said: said?.call(d));
        }
        return max != null && x.length > max ? Km2Heard.wrong('$max 字までです（いま ${x.length} 字）') : Km2Heard(x, (s) => set(s, x), said: said?.call(x));
      });
  factory Km2Value.info(String k, String v) => Km2Value._(k, v, ro: true);

  /// 絞る言葉。押す前に、残る件数を見せる
  factory Km2Value.sift(String k, List<Km2Opt<S>> opts) => Km2Value._(k, '', opts: opts, turn: true, many: true);
}

/// 確かめ。何が起きるかを数字で見せる。押す言葉には「はい」ではなく、起きることを書く
class Km2Check {
  const Km2Check(this.q, {this.facts = const [], this.note = '', required this.yes, this.no = 'このままにする', this.red = false});
  final String q, note, yes, no;
  final List<(String, String)> facts;
  final bool red;
}

/// できること
class Km2Act<S> {
  const Km2Act(this.name, {this.set, this.said, this.did, this.key, this.sub = false, this.turn = false, this.still = false, this.open, this.view, this.focus, this.check, this.wait = 0, this.send, this.wall, this.back, this.direct = false, this.then, this.short, this.soon, this.stop = 'やめて直す', this.doing, this.failed, this.keep, this.shortcut, this.note});
  final String name;
  final Km2Set<S>? set;

  /// said 記録に残す言葉、did まとめて行ったときの言葉（「しまった状態」）
  final String? said, did, key;

  /// sub いちばんに押してほしいものではない、turn 記録しない、still 重ねても先に見せない、direct 「戻す」1 回で行ってよい
  final bool sub, turn, still, direct;

  /// 奥の画面を開く（画面, id）、ほかの画面へ移る、欄へ移る
  final (String, String)? open;
  final String? view, focus;
  final Km2Check? check;

  /// 行うまで待つ秒数。そのあいだはやめられる
  final int wait;
  final Future<void> Function(Km2Report rep)? send;

  /// 戻せない理由と、代わりにできること
  final String? wall, note;
  final Km2Act<S>? back;

  /// 行ったあとに選ぶもの
  final String? Function(S s)? then;

  /// 待つ・送る・失敗したときの言葉
  final String? short, soon, doing, failed, keep;
  final String stop;

  /// 押すキー
  final String? shortcut;
}

/// いまの状態と、次に押す所。数と単位のあいだには空白を入れる（数が大きく出る）
class Km2Now<S> {
  const Km2Now(this.name, {this.sub = '', this.vals = const [], this.acts = const [], this.sum});
  final String name, sub;
  final List<Km2Value<S>> vals;
  final List<Km2Act<S>> acts;

  /// 押す所の上に出す金額など（名前, 値）
  final (String, String)? sum;
}

/// 触れるもの 1 つ
class Km2Thing<S> {
  const Km2Thing(this.id, this.name, {this.vals = const [], this.acts = const [], this.into});
  final String id, name;
  final List<Km2Value<S>> vals;
  final List<Km2Act<S>> acts;

  /// 押すと開く奥の画面
  final String? into;
}

/// 内訳の 1 行
class Km2Row {
  const Km2Row(this.t, {this.b, this.e, this.id, this.edit, this.bar, this.barColor, this.into, this.n = 0, this.on = false, this.pick = false}) : kind = 0;
  const Km2Row.head(this.t, {this.b}) : kind = 1, e = null, id = null, edit = null, bar = null, barColor = null, into = null, n = 0, on = false, pick = false;
  const Km2Row.note(this.t) : kind = 2, b = null, e = null, id = null, edit = null, bar = null, barColor = null, into = null, n = 0, on = false, pick = false;
  const Km2Row.sum(this.t, this.e) : kind = 3, b = null, id = null, edit = null, bar = null, barColor = null, into = null, n = 0, on = false, pick = false;
  final int kind, n;
  final String t;
  final String? b, e, id;

  /// ここで直す値の名前
  final String? edit;

  /// 割合（0〜100）
  final double? bar;
  final Color? barColor;

  /// 押すと開く（画面, id）
  final (String, String)? into;
  final bool on, pick;
}

/// 何もないとき。何がないかと、次にすることを書く
class Km2Empty<S> {
  const Km2Empty(this.title, {this.text = '', this.act});
  final String title, text;
  final Km2Act<S>? act;
}

/// 書く所
class Km2Pen<S> {
  const Km2Pen({required this.hint, required this.yes, required this.act});
  final String hint, yes;
  final Km2Act<S> Function(String t) act;
}

/// 主役の置き場所の広さ。two は、隣に残した一覧で、いま開いているもの
class Km2Box {
  const Km2Box(this.w, this.h, {this.low = false, this.thin = false, this.current});
  final double w, h;
  final bool low, thin;
  final String? current;
}

/// 画面 1 つ。型（Km2List など）が、これを受け継ぐ。主役だけを自分の絵に替えるときは、型の draw を上書きする
abstract class Km2Screen<S> {
  Km2Screen({this.id = '', required this.name, this.icon = Km2Icons.list, this.badge, this.hint, this.pane = Km2Pane.open, this.unit = '件', this.many = false, this.solo = false});
  final String id, name, unit;
  final Km2IconData icon;
  final int Function(S s)? badge;

  /// はじめの 1 回だけ出す、触ると何ができるか
  final String? hint;
  final Km2Pane pane;

  /// many まとめて選べる、solo 主役だけにもできる
  final bool many, solo;

  /// 広い画面で、開いた中身の隣にこの一覧を残すか
  bool get split => false;

  /// 新しいものが下に付く画面
  bool get stick => false;
  Km2Now<S> now(S s, String? i);
  List<Km2Thing<S>> things(S s, String? i) => const [];
  List<Km2Row> side(S s, String? i, {bool low = false, bool two = false}) => const [];
  Km2Empty<S>? empty(S s, String? i) => null;
  bool has(S s, String? i) => true;
  Km2Set<S>? seen(String? i) => null;
  List<Km2Value<S>> sift(S s, String? i) => const [];
  Km2Pen<S>? pen(S s, String? i) => null;

  /// 押して足す（札）
  Km2Act<S>? tap(S s, String? i, String k) => null;

  /// 主役を描く
  List<Widget> draw(BuildContext context, Km2Core<S> core, S s, String? i, Km2Box box);

  /// 並びの中での、上からの位置と高さ（隣に残すときに、押した行を動かさないため）
  /// 空の名前は、見出しの高さ
  Map<String, (double, double)> spots(S s, String? i, Km2Look look, {required bool thin}) => const {};

  /// 並びの順（次へ進むため）
  List<String> order(S s, String? i) => const [];
}

enum Km2Pane { open, line, full }
