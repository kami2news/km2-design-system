import 'package:km2/km2.dart';

/// 試す場面。崩れやすい日を最初から選べるようにしておく
enum Scene {
  usual('いつもの週'), overlap('予定が重なる日'), short('短い予定の日'), many('分類が 5 つの週'), free('予定のない週');
  const Scene(this.label);
  final String label;
}

/// 分類は、使う順に 色・白抜き・黒・濃いめ・薄め を割り当てる
const _s = Km2Category('授業', Km2Fill.field), _w = Km2Category('バイト', Km2Fill.outline), _o = Km2Category('そのほか', Km2Fill.ink), _c = Km2Category('サークル', Km2Fill.deep), _j = Km2Category('自習', Km2Fill.pale);
const other = _o;
List<Km2Category> categories(Scene s) => [_s, _w, _o, if (s == Scene.many) ...[_c, _j]];

/// 場所の候補。よく使う順
const places = ['W5-201', 'W2-101', 'W3-302', '実験棟 2F', '図書館', '学生会館', '3 号館', '実験棟 1F', 'W1-105', 'W4-204', '情報処理室', '講堂', '体育館', '食堂'];

/// 今日は 2026/12/2（水）。day は今日を 0 とした日数
final base = DateTime(2026, 12, 2);
DateTime date(int day) => DateTime(base.year, base.month, base.day + day);
String wday(int day) => '月火水木金土日'[date(day).weekday - 1];
String mdw(int day) => '${date(day).month}/${date(day).day}（${wday(day)}）';

/// 毎週の授業とアルバイト（wd: 月 = 0）
const _weekly = [
  (0, '水圏環境学', 9.0, 10.5, _s, 'W5-201'), (0, '英語', 13.0, 14.5, _s, 'W3-302'),
  (1, '統計学', 10 + 40 / 60, 12 + 10 / 60, _s, 'W2-101'), (1, 'アルバイト', 17.5, 21.5, _w, ''),
  (3, '気象学', 9.0, 10.5, _s, 'W5-201'), (3, '地球化学実験', 13.0, 16 + 10 / 60, _s, '実験棟 2F'),
  (4, '環境分析学', 10 + 40 / 60, 12 + 10 / 60, _s, 'W5-201'),
  (5, 'アルバイト', 10.0, 18.0, _w, ''),
];

List<Km2Event> events(Scene s) => [
  if (s != Scene.free) for (var d = -9; d <= 18; d++) for (final (wd, t, a, b, k, p) in _weekly)
    if (date(d).weekday - 1 == wd) Km2Event('$d-$a', t, d, a, b, k, place: p),
  if (s != Scene.free) ...[
    const Km2Event('x1', 'ゼミの面談', -1, 15, 16, _o, place: '3 号館'), const Km2Event('x2', '図書館の返却', 2, 14, 14.5, _o), Km2Event('x3', 'サークル 打ち合わせ', 2, 16.5, 18, s == Scene.many ? _c : _o, place: '学生会館'),
    for (final d in [-7, 7, 14]) Km2Event('w$d', '統計演習', d, 13, 14.5, _s, place: 'W2-101'),
  ],
  ...switch (s) {
    Scene.usual => const [Km2Event('a', '統計演習', 0, 13, 14.5, _s, place: 'W2-101'), Km2Event('b', 'アルバイト', 0, 17.5, 21.5, _w)],
    Scene.overlap => const [
      Km2Event('a', '統計演習', 0, 13, 14.5, _s, place: 'W2-101'), Km2Event('c', '研究室の見学', 0, 13, 13 + 50 / 60, _o, place: '3 号館'),
      Km2Event('d', '実験の打ち合わせ', 0, 13.5, 15, _s, place: '実験棟 2F'), Km2Event('e', '図書館の返却', 0, 14, 14.5, _o),
      Km2Event('b', 'アルバイト', 0, 17.5, 21.5, _w), Km2Event('f', 'オンライン説明会', 0, 18, 19, _o),
    ],
    Scene.short => const [
      Km2Event('g', '気象学', 0, 9, 9 + 50 / 60, _s, place: 'W5-201'), Km2Event('h', '水圏環境学', 0, 10, 10 + 50 / 60, _s, place: 'W5-201'),
      Km2Event('i', 'ゼミの連絡', 0, 12.5, 13, _o), Km2Event('j', '荷物の受け取り', 0, 13, 13.25, _o),
      Km2Event('k', '地球化学 小テスト', 0, 13 + 20 / 60, 14 + 10 / 60, _s, place: 'W2-101'), Km2Event('l', '統計演習', 0, 14 + 20 / 60, 15 + 10 / 60, _s, place: 'W2-101'),
      Km2Event('m', '面談', 0, 15.5, 16, _o, place: '3 号館'), Km2Event('b', 'アルバイト', 0, 17.5, 21.5, _w),
    ],
    Scene.many => const [
      Km2Event('a', '統計演習', 0, 13, 14.5, _s, place: 'W2-101'), Km2Event('b', 'アルバイト', 0, 17.5, 21.5, _w), Km2Event('q1', '統計の復習', 0, 15, 17, _j, place: '図書館'),
      Km2Event('q2', '英語の予習', -2, 15, 17.5, _j, place: '図書館'), Km2Event('q3', '会計の引き継ぎ', -1, 13, 14.5, _c, place: '学生会館'), Km2Event('q4', '実験のまとめ', 1, 17, 20, _j),
      Km2Event('q5', '練習', 4, 13, 17, _c, place: '体育館'), Km2Event('q6', '電話の問い合わせ', 1, 11.5, 12, _o), Km2Event('q7', 'レポート', 4, 9, 12, _j),
    ],
    Scene.free => const [],
  },
];

typedef Due = ({String id, String title, int day, String time});
List<Due> dues(Scene s) => [
  if (s != Scene.free) (id: 'd1', title: '統計演習 レポート 3', day: 1, time: '17:00'),
  if (s == Scene.overlap || s == Scene.short) ...[(id: 'd2', title: '気象学 受講確認テスト', day: 1, time: '23:59'), (id: 'd3', title: '履修の変更届（学生課の窓口に出す）', day: 2, time: '16:30')],
  if (s != Scene.free) ...[(id: 'd4', title: '地球化学 小テスト', day: 3, time: '23:59'), (id: 'd5', title: '英語 発表の原稿', day: 5, time: '13:00'), (id: 'd6', title: '環境分析学 レポート 2', day: 9, time: '10:40')],
  (id: 'd7', title: 'サークル 会計報告', day: 10, time: '23:59'),
  if (s != Scene.free) (id: 'd8', title: '水圏環境学 期末レポート', day: 19, time: '17:00'),
];

/// 11 月の支出。合計 71,400 円
const spending = [('食費', 28400, 40000), ('日用品', 20600, 30000), ('交際', 12800, 10000), ('交通', 9600, 15000)];
const records = [
  ('11/30（月）', '学食', '食費', 520), ('11/29（日）', 'スーパー', '食費', 2860), ('11/28（土）', 'サークルの打ち上げ', '交際', 4800), ('11/28（土）', 'コンビニ', '食費', 612),
  ('11/27（金）', 'ドラッグストア', '日用品', 2140), ('11/26（木）', 'IC カードのチャージ', '交通', 3000), ('11/26（木）', '学食', '食費', 480), ('11/25（水）', '文房具', '日用品', 1320),
];
String yen(int v) => v.abs().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
