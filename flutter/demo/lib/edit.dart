// 予定の追加と編集。部品はすべて KM2 のもので、入れた姿は予定表の側に出る
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';
import 'scenes.dart' as data;

/// 入力の途中の予定
class Draft {
  Draft.add(this.day, this.start) : id = null, title = '', end = start + 1, category = data.other, place = '';
  Draft.edit(Km2Event e) : id = e.id, title = e.title, day = e.day, start = e.start, end = e.end, category = e.category, place = e.place;
  static const mark = 'draft';

  /// 直しているもとの予定。新しい予定なら null
  final String? id;
  String title, place;
  int day;
  double start, end;
  Km2Category category;

  /// 開いている欄（day・place）
  String? open;
  String? error;

  /// 時刻として読めない文字が入っている欄
  final unread = <String>{};
  bool touched = false;

  String get name => title.trim().isEmpty ? '新しい予定' : title.trim();
  bool get late => end <= start;
  Km2Event event(String id) => Km2Event(id, name, day, start, late ? start + .25 : end, category, place: place);
  void moveTo(int d, double t) { final n = end - start; day = d; start = t; end = (t + n).clamp(t + .25, 24); touched = true; }
}

/// 日の呼び方。近い日だけ
String? near(int day) => switch (day) { -1 => '昨日', 0 => '今日', 1 => '明日', 2 => 'あさって', _ => null };

Km2Side editor(Draft d, List<Km2Event> events, List<Km2Category> categories, {required void Function(VoidCallback) set, required VoidCallback onSave, required VoidCallback onClose}) {
  void put(VoidCallback f) => set(() { d.touched = true; d.error = null; f(); });
  void time(String key, double? v, void Function(double) f) => put(() { if (v == null) { d.unread.add(key); } else { d.unread.remove(key); f(v); } });
  final same = [for (final e in events) if (e.day == d.day && e.id != d.id) e]..sort((a, b) => a.start.compareTo(b.start));
  final hit = [for (final e in same) if (!d.late && e.start < d.end && d.start < e.end) e];
  return Km2Side(
    title: d.id == null ? '予定を追加' : '予定を編集', from: '予定', onClose: onClose,
    actions: [Km2Button(d.id == null ? '追加' : '保存', primary: true, onTap: onSave), Km2Button('キャンセル', onTap: onClose)],
    children: [
      Km2Input(label: '題名', value: d.title, autofocus: d.id == null, error: d.error, onChanged: (v) => put(() => d.title = v), onSubmitted: (_) => onSave()),
      Km2Drop(
        label: '日付', value: km2Date(data.date(d.day)), note: near(d.day), open: d.open == 'day', onToggle: () => set(() => d.open = d.open == 'day' ? null : 'day'),
        child: Km2Calendar(value: data.date(d.day), today: data.date(0), first: data.date(-9), last: data.date(18), onChanged: (v) => put(() { d.day = DateTime.utc(v.year, v.month, v.day).difference(DateTime.utc(data.base.year, data.base.month, data.base.day)).inDays; d.open = null; })),
      ),
      Builder(builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, box) {
          final a = Km2TimeInput(label: '始まり', value: d.start, onChanged: (v) => time('a', v, (v) { final n = d.end - d.start; d.start = v; if (n > 0) d.end = (v + n).clamp(0, 24); }));
          final b = Km2TimeInput(label: '終わり', value: d.end, error: d.late ? '始まりより後の時刻にしてください。' : null, onChanged: (v) => time('b', v, (v) => d.end = v));
          return box.maxWidth / context.textScale < 300 ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 12), b]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 8), Expanded(child: b)]);
        }),
        if (!d.late) Padding(padding: const EdgeInsets.only(top: 4), child: T('長さ ${km2Span(d.end - d.start)}', 12, color: context.km2.ink2)),
        if (hit.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Semantics(liveRegion: true, child: T([for (final e in hit) '「${e.title}」（${km2Time(e.start)}〜${km2Time(e.end)}）'].join('、').replaceFirst(RegExp(r'$'), 'と重なります。'), 12, lines: null))),
        // スマホでは予定表が見えないので、その日のほかの予定を書いておく
        if (context.phone && same.isNotEmpty && hit.isEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: T('この日の予定: ${[for (final e in same) '${km2Time(e.start)}〜${km2Time(e.end)}\u00A0${e.title}'].join('、')}', 12, color: context.km2.ink2, lines: null)),
      ])),
      Builder(builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(bottom: 4), child: T('分類', 14)),
        Km2Segments(labels: [for (final x in categories) x.name], marks: [for (final x in categories) Km2Swatch(x.fill)], index: categories.indexOf(d.category), onChanged: (i) => put(() => d.category = categories[i])),
      ])),
      Km2Drop(
        label: '場所', value: d.place.isEmpty ? 'なし' : d.place, open: d.open == 'place', onToggle: () => set(() => d.open = d.open == 'place' ? null : 'place'),
        child: Km2Options(options: data.places, value: d.place, none: 'なし', free: true, onChanged: (v) => put(() { d.place = v; d.open = null; })),
      ),
    ],
  );
}
