import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';
import 'scenes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics(); // 読み上げを最初から使えるようにする
  runApp(const DemoApp());
}

class DemoApp extends StatefulWidget {
  const DemoApp({super.key, this.scene = Scene.usual, this.dark, this.scale, this.page = 0, this.now = 12 + 5 / 60});
  final Scene scene;
  final bool? dark;
  final double? scale;
  final int page;
  final double now;
  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  late Scene scene = widget.scene;
  late bool? dark = widget.dark;
  late double? scale = widget.scale;
  late int page = widget.page;
  late double now = widget.now;
  late List<Km2Event> events = today(scene);
  bool past = false;
  String? selected, message;
  List<Km2Event>? more, undo;

  void go(VoidCallback f) => setState(() { message = null; undo = null; more = null; f(); });
  void change(List<Km2Event> to, String text) => setState(() { undo = events; events = to; message = text; more = null; });

  void addAt(double a, double b) {
    final end = min(b, a + 1);
    final id = 'n${events.length}${a.toStringAsFixed(2)}';
    change([...events, Km2Event(id, '新しい予定', a, end, Km2Category.other)], '${km2Time(a)}〜${km2Time(end)} に「新しい予定」を入れました。');
    selected = id; // 入れた予定をそのまま動かせるようにする
  }

  void addFirst() {
    var t = (now * 4).ceil() / 4;
    for (final e in [...events]..sort((a, b) => a.start.compareTo(b.start))) {
      if (e.end <= t) continue;
      if (e.start - t >= 1) break;
      t = e.end;
    }
    t + 1 <= 24 ? addAt(t, 24) : setState(() => message = '今日はもう 1 時間の空きがありません。');
  }

  void shift(double d) {
    final e = events.firstWhere((x) => x.id == selected), n = e.shift(d);
    if (n.start < 0 || n.end > 24) return;
    change([for (final x in events) x.id == e.id ? n : x], '「${e.title}」を ${km2Time(n.start)}〜${km2Time(n.end)} に移しました。');
  }

  void remove() {
    final e = events.firstWhere((x) => x.id == selected);
    change([for (final x in events) if (x.id != e.id) x], '「${e.title}」を削除しました。');
    selected = null;
  }

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'KM2 試作', color: Km2Colors.light.brand, debugShowCheckedModeBanner: false,
    builder: (context, _) {
      final mq = MediaQuery.of(context);
      final c = (dark ?? mq.platformBrightness == Brightness.dark) ? Km2Colors.night : Km2Colors.light;
      return MediaQuery(
        data: mq.copyWith(textScaler: scale == null ? mq.textScaler : TextScaler.linear(scale!)),
        child: LayoutBuilder(builder: (context, box) {
          final s = context.textScale, phone = box.maxWidth / s < 720;
          final mobile = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
          final left = events.where((e) => e.start > now).length, near = deadlines(scene).where((d) => d.day <= 1).firstOrNull;
          final items = [
            Km2NavItem('今日', value: left == 0 ? null : 'あと $left 件'),
            Km2NavItem('締め切り', value: near == null ? null : '明日 ${near.note.split(' ').first}', shortValue: '明日', urgent: near != null),
            const Km2NavItem('支出', value: '残り 47,600 円'),
            const Km2NavItem('設定'),
          ];
          final body = switch (page) { 0 => _today(phone), 1 => _deadlines(phone), 2 => _spending(phone), _ => _settings(phone) };
          final main = FocusTraversalGroup(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: body), if (page == 0) _panel(phone)]));
          return Km2Theme(colors: c, touch: phone || mobile, child: ColoredBox(color: c.surface, child: SafeArea(child: FocusScope(autofocus: true, // 開いた直後から Tab キーで動けるようにする
            child: phone
              ? Column(children: [Expanded(child: main), Km2NeedleBar(items: items, index: page, onChanged: (i) => go(() => page = i))])
              : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Km2NeedleRail(title: 'KM2 試作', items: items, index: page, onChanged: (i) => go(() => page = i)), Expanded(child: main)]),
          ))));
        }),
      );
    },
  );

  Widget _h(String s) => Semantics(header: true, child: T(s, 28, bold: true, lines: 2));
  Widget _h2(String s, {int? n}) => Builder(builder: (context) => Semantics(header: true, child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
    Flexible(child: T(s, 16, bold: true)), if (n != null) ...[const SizedBox(width: 8), T('$n\u00A0件', 12, color: context.km2.ink2)],
  ])));
  Widget _page(bool phone, List<Widget> children) => SingleChildScrollView(
    padding: phone ? const EdgeInsets.fromLTRB(16, 16, 16, 24) : const EdgeInsets.fromLTRB(28, 24, 32, 32),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );

  Widget _today(bool phone) => LayoutBuilder(builder: (context, box) {
    final s = context.textScale, m = (box.maxWidth - 60) / s, three = !phone && m >= 880, two = !phone && !three && m >= 560;
    final all = [...events, if (three || two) ...tomorrow], dl = deadlines(scene);
    final first = all.isEmpty ? 9.0 : all.map((e) => e.start.floorToDouble()).reduce(min), last = all.isEmpty ? 22.0 : all.map((e) => e.end.ceilToDouble()).reduce(max);
    // せまい画面では、過ぎた時間をたたんでおく
    final fold = phone && !past, from = fold ? now.floorToDouble() : min(9.0, first), to = max(22.0, last);
    final base = phone ? 42.0 : ((MediaQuery.sizeOf(context).height - 140) / (to - from) / s).clamp(42.0, 64.0);
    final hh = km2HourHeight(all, touch: context.touch, base: base, textScale: s);
    final done = events.where((e) => e.end <= from).length;
    final ax = Km2DayAxis.axisX(s) + 12;
    Widget day(List<Km2Event> ev, {bool main = true}) => Km2DayAxis(
      events: [for (final e in ev) if (e.end > from) e], from: from, to: to, hourHeight: hh, now: main ? now : null, labels: main, selected: main ? selected : null,
      onSelect: main ? (e) => go(() => selected = selected == e.id ? null : e.id) : null,
      onMore: main ? (l) => go(() { selected = null; more = l; }) : null, onAdd: main ? addAt : null,
    );
    return _page(phone, [
      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 16, runSpacing: 8, children: [_h('12/2（水）'), Km2Button('予定を追加', primary: true, onTap: addFirst)]),
      const SizedBox(height: 16),
      if (three || two) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Padding(padding: EdgeInsets.only(left: ax), child: _h2('今日', n: events.length)), const SizedBox(height: 12), day(events)])),
        const SizedBox(width: 16),
        SizedBox(width: (two ? 200 : 232) * s, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_h2('明日 12/3（木）'), const SizedBox(height: 12), day(tomorrow, main: false)])),
        if (three) ...[
          const SizedBox(width: 24),
          SizedBox(width: 260 * s, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: EdgeInsets.only(left: 68 * s), child: _h2('締め切り', n: dl.length)), const SizedBox(height: 12), Km2DeadlineAxis(items: dl, height: (to - from) * hh + 24 * s)])),
        ],
      ]) else ...[
        if (phone && events.any((e) => e.end <= now.floorToDouble())) Padding(padding: const EdgeInsets.only(bottom: 8), child: Align(alignment: Alignment.centerLeft,
          child: Km2Button(past ? '過ぎた予定をたたむ' : '過ぎた予定 $done 件を出す', onTap: () => go(() => past = !past)))),
        day(events),
      ],
      if (!three) ...[const SizedBox(height: 20), _h2('締め切り', n: dl.length), Km2DeadlineList(items: dl)],
    ]);
  });

  Widget _panel(bool phone) => Builder(builder: (context) {
    final c = context.km2, e = events.where((x) => x.id == selected).firstOrNull;
    if (e == null && more == null && message == null) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.strong))),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .5),
      padding: EdgeInsets.symmetric(horizontal: phone ? 16 : 28, vertical: 12),
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        if (message != null) Semantics(liveRegion: true, child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, runSpacing: 8, children: [
          T(message!, 14, lines: null),
          if (undo != null) Km2Button('元に戻す', onTap: () => setState(() { events = undo!; undo = null; message = null; })),
        ])),
        if (message != null && e != null) const SizedBox(height: 12),
        if (e != null) Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 8, children: [
          Padding(padding: const EdgeInsets.only(right: 8), child: T('${km2Time(e.start)}〜${km2Time(e.end)}　${e.title}　${e.category.name}${e.place.isEmpty ? '' : '　${e.place}'}', 14, bold: true, lines: null)),
          Km2Button('−30\u00A0分', onTap: () => shift(-.5)), Km2Button('＋30\u00A0分', onTap: () => shift(.5)), Km2Button('削除', danger: true, onTap: remove),
          Km2IconButton(Km2Glyph.close, label: '閉じる', onTap: () => go(() => selected = null)),
        ]),
        if (more != null) Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 8, children: [
          for (final x in more!) Km2Button('${km2Time(x.start)}〜${km2Time(x.end)}　${x.title}', onTap: () => go(() => selected = x.id)),
          Km2IconButton(Km2Glyph.close, label: '閉じる', onTap: () => go(() {})),
        ]),
      ])),
    );
  });

  Widget _deadlines(bool phone) => LayoutBuilder(builder: (context, box) {
    final dl = deadlines(scene), s = context.textScale;
    return _page(phone, [
      _h('締め切り'), const SizedBox(height: 16),
      if (phone) Km2DeadlineList(items: dl)
      else Align(alignment: Alignment.centerLeft, child: SizedBox(width: min(560 * s, box.maxWidth - 60), child: Km2DeadlineAxis(items: dl, height: max(420 * s, box.maxHeight - 140)))),
    ]);
  });

  Widget _spending(bool phone) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, wide = !phone && (box.maxWidth - 60) / s >= 860;
    final main = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Km2AmountTotal(used: 71400, budget: 119000, pace: 7677), const SizedBox(height: 28),
      _h2('分類ごとの予算'), const SizedBox(height: 8), const Km2AmountRows(rows: spending),
    ]);
    final list = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _h2('最近の記録', n: records.length), const SizedBox(height: 4),
      for (final (d, t, k, v) in records) Container(
        padding: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hair))),
        child: MergeSemantics(child: box.maxWidth / s < 240 ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: T(d, 14, bold: true)), T(km2Yen(v), 14)]),
          T(t, 14, lines: null),
          Row(children: [CustomPaint(size: Size(8, 14 * s), painter: Km2PatternPainter(k.pattern, k.color)), const SizedBox(width: 10), T(k.name, 12, color: c.ink2)]),
        ]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 44 * s, child: T(d, 14, bold: true)),
          CustomPaint(size: Size(8, 20 * s), painter: Km2PatternPainter(k.pattern, k.color)), const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [T(t, 14, lines: 3), T(k.name, 12, color: c.ink2)])),
          const SizedBox(width: 8), T(km2Yen(v), 14),
        ])),
      ),
    ]);
    return _page(phone, [
      _h('12\u00A0月の支出'), const SizedBox(height: 12),
      if (wide) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: main), const SizedBox(width: 48), SizedBox(width: 300 * s, child: list)])
      else ...[main, const SizedBox(height: 28), list],
    ]);
  });

  Widget _settings(bool phone) => Builder(builder: (context) {
    final c = context.km2, s = context.textScale;
    Widget row(String title, String note, List<Widget> controls) => Container(
      padding: const EdgeInsets.symmetric(vertical: 16), decoration: BoxDecoration(border: Border(top: BorderSide(color: c.strong))),
      child: Flex(direction: phone ? Axis.vertical : Axis.horizontal, crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: phone ? null : 240 * s, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Semantics(header: true, child: T(title, 16, bold: true)), T(note, 12, color: c.ink2, lines: null)])),
        SizedBox(width: phone ? 0 : 24, height: phone ? 10 : 0),
        Flexible(flex: phone ? 0 : 1, child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: controls)),
      ]),
    );
    void time(double d) => go(() => now = (now + d).clamp(9.0, 21.9));
    return _page(phone, [
      _h('設定'), const SizedBox(height: 4), T('試作なので、変更はページを閉じると消えます。', 14, color: c.ink2, lines: null), const SizedBox(height: 16),
      row('試す日', '「今日」と「締め切り」の中身が変わります。', [for (final x in Scene.values) Km2Button(x.label, selected: scene == x, onTap: () => go(() { scene = x; events = today(x); selected = null; past = false; }))]),
      row('いまの時刻', '時刻を動かすと、紺の線と「次まで」が動きます。', [Km2Button('−30\u00A0分', onTap: () => time(-.5)), T(km2Time(now), 20, bold: true), Km2Button('＋30\u00A0分', onTap: () => time(.5))]),
      row('画面の明るさ', '端末に合わせると、端末の設定に従います。', [for (final (l, v) in const [('端末に合わせる', null), ('ライト', false), ('ダーク', true)]) Km2Button(l, selected: dark == v, onTap: () => go(() => dark = v))]),
      row('文字の大きさ', '200% でも読めるかを試せます。', [for (final (l, v) in const [('端末に合わせる', null), ('100%', 1.0), ('150%', 1.5), ('200%', 2.0)]) Km2Button(l, selected: scale == v, onTap: () => go(() => scale = v))]),
    ]);
  });
}
