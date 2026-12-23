import 'package:km2/km2.dart';

/// 試す場面。崩れやすい日を最初から選べるようにしておく
enum Scene {
  usual('いつもの日'), overlap('予定が重なる日'), short('短い予定の日'), free('予定のない日');
  const Scene(this.label);
  final String label;
}

const _s = Km2Category.study, _w = Km2Category.work, _o = Km2Category.other;

List<Km2Event> today(Scene s) => switch (s) {
  Scene.usual => const [
    Km2Event('a', '統計演習', 13, 14.5, _s, place: 'W2-101'),
    Km2Event('b', 'アルバイト', 17.5, 21.5, _w),
  ],
  Scene.overlap => const [
    Km2Event('a', '統計演習', 13, 14.5, _s, place: 'W2-101'),
    Km2Event('c', '研究室の見学', 13, 13 + 50 / 60, _o, place: '3 号館'),
    Km2Event('d', '実験の打ち合わせ', 13.5, 15, _s, place: '実験棟 2F'),
    Km2Event('e', '図書館の返却', 14, 14.5, _o),
    Km2Event('b', 'アルバイト', 17.5, 21.5, _w),
    Km2Event('f', 'オンライン説明会', 18, 19, _o),
  ],
  Scene.short => const [
    Km2Event('g', '気象学', 9, 9 + 50 / 60, _s, place: 'W5-201'),
    Km2Event('h', '水圏環境学', 10, 10 + 50 / 60, _s, place: 'W5-201'),
    Km2Event('i', 'ゼミの連絡', 12.5, 13, _o),
    Km2Event('j', '荷物の受け取り', 13, 13.25, _o),
    Km2Event('k', '地球化学 小テスト', 13 + 20 / 60, 14 + 10 / 60, _s, place: 'W2-101'),
    Km2Event('l', '統計演習', 14 + 20 / 60, 15 + 10 / 60, _s, place: 'W2-101'),
    Km2Event('m', '面談', 15.5, 16, _o, place: '3 号館'),
    Km2Event('b', 'アルバイト', 17.5, 21.5, _w),
  ],
  Scene.free => const [],
};

const tomorrow = [
  Km2Event('t1', '気象学', 9, 10.5, _s, place: 'W5-201'),
  Km2Event('t2', '地球化学実験', 13, 16 + 10 / 60, _s, place: '実験棟 2F'),
  Km2Event('t3', 'アルバイト', 18, 22, _w),
];

List<Km2Deadline> deadlines(Scene s) => switch (s) {
  Scene.overlap || Scene.short => const [
    Km2Deadline('統計演習 レポート 3', 1, '12/3', '17:00 まで'),
    Km2Deadline('気象学 受講確認テスト', 1, '12/3', '23:59 まで'),
    Km2Deadline('履修の変更届（学生課の窓口に出す）', 2, '12/4', '16:30 まで'),
    Km2Deadline('地球化学 小テスト', 3, '12/5', '終日'),
    Km2Deadline('サークル 会計報告', 10, '12/12', '23:59 まで'),
  ],
  Scene.free => const [Km2Deadline('サークル 会計報告', 10, '12/12', '23:59 まで')],
  _ => const [
    Km2Deadline('統計演習 レポート 3', 1, '12/3', '17:00 まで'),
    Km2Deadline('地球化学 小テスト', 3, '12/5', '終日'),
    Km2Deadline('サークル 会計報告', 10, '12/12', '23:59 まで'),
  ],
};

const spending = [
  (Km2Category.food, 28400, 40000), (Km2Category.daily, 20600, 30000), (Km2Category.social, 12800, 10000), (Km2Category.traffic, 9600, 15000),
];
const records = [
  ('12/2', '学食 昼', Km2Category.food, 520), ('12/2', 'サークルの打ち上げ', Km2Category.social, 4800),
  ('12/1', 'IC カードのチャージ', Km2Category.traffic, 3000), ('12/1', 'ドラッグストア', Km2Category.daily, 2140),
];
