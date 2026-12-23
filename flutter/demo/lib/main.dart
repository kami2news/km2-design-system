import 'dart:math';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';
import 'edit.dart';
import 'marks.dart';
import 'reader.dart';
import 'scenes.dart' as data;
import 'scenes.dart' show Scene, Due;
import 'shelf.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics(); // 読み上げを最初から使えるようにする
  runApp(const DemoApp());
}

/// 同じ KM2 で組んだ 2 つのアプリ。色と主役の画面だけが違う
enum App {
  schedule('スケジュール', Km2Hue.green, scheduleMark), pdf('ぱらぱらPDF', Km2Hue.brown, pdfMark);
  const App(this.label, this.hue, this.mark);
  final String label;
  final Km2Hue hue;
  final Km2MarkDraw mark;
}

class DemoApp extends StatefulWidget {
  const DemoApp({super.key, this.app = App.schedule, this.hue, this.shelf = ShelfScene.usual, this.scene = Scene.usual, this.dark, this.scale, this.page = 0, this.now = 12 + 5 / 60, this.many = false});
  final App app;
  final Km2Hue? hue;
  final ShelfScene shelf;
  final Scene scene;
  final bool? dark;
  final double? scale;
  final int page;
  final double now;

  /// メニューを 8 つにして試す
  final bool many;
  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  late App app = widget.app;
  late final hues = {for (final a in App.values) a: a == widget.app ? widget.hue ?? a.hue : a.hue};
  late final shelf = ShelfModel()..show(widget.shelf)..addListener(() => setState(() {}));
  Km2Hue get hue => hues[app]!;
  Km2Strength strength = Km2Strength.soft;
  late Scene scene = widget.scene;
  late bool? dark = widget.dark;
  late double? scale = widget.scale;
  late int page = widget.page;
  late double now = widget.now;
  late List<Km2Event> events = data.events(scene);
  final done = <String>{};
  int first = 0; // 日を並べるときの左端（1 週間が入るときは、その週の月曜から）
  String? selected, message;
  List<Km2Event>? more;
  VoidCallback? undo;
  Draft? draft;
  late bool many = widget.many;
  (int, int) view = (0, 7); // 予定表に出ている日（左端と日数）
  final scroll = ScrollController();
  bool placed = false;

  @override
  void dispose() { scroll.dispose(); shelf.dispose(); super.dispose(); }

  List<Due> get open => [for (final d in data.dues(scene)) if (!done.contains(d.id)) d];
  void go(VoidCallback f) => setState(() { message = null; undo = null; more = null; f(); });
  void change(List<Km2Event> to, String text) { final before = events; setState(() { undo = () => events = before; events = to; message = text; more = null; }); }
  void check(Due d) => setState(() => done.contains(d.id) ? done.remove(d.id) : done.add(d.id));

  /// 空いている所を押したとき。入力の途中なら、その予定をそこへ動かす
  void addAt(int day, double a) { final t = min(a, 21.0); draft == null ? write(Draft.add(day, t)) : setState(() => draft!.moveTo(day, t)); }

  void write(Draft d) => go(() {
    draft = d; selected = null;
    if (view.$2 == 7 || d.day < view.$1 || d.day >= view.$1 + view.$2) first = d.day; // 横に開いて日数が減っても、その日が見えるようにする
  });

  /// 入力した中身を変える。日付が予定表の外に出たら、予定表もその日へ動かす
  void edit(VoidCallback f) => setState(() { f(); final d = draft!.day; if (d < view.$1 || d >= view.$1 + view.$2) first = d; });

  void save() {
    final d = draft!;
    if (d.title.trim().isEmpty) return setState(() => d.error = '題名を入れてください。');
    if (d.late || d.unread.isNotEmpty) return; // 直す所は、欄の下に出ている
    final id = d.id ?? 'n${DateTime.now().microsecondsSinceEpoch}', when = '${data.mdw(d.day)} ${km2Time(d.start)}〜${km2Time(d.end)}';
    change([for (final e in events) if (e.id != d.id) e, d.event(id)], d.id == null ? '$when に「${d.name}」を入れました。' : '「${d.name}」を保存しました。');
    setState(() { draft = null; selected = id; });
  }

  /// 閉じる。書きかけでも確認はせず、元に戻せるようにする
  void leave() {
    final d = draft!;
    go(() { draft = null; selected = d.id; if (d.touched) { message = '入力を閉じました。予定は変わっていません。'; undo = () { draft = d; selected = null; }; } });
  }

  /// いまより後で最初に 1 時間空いている所（9 時から 22 時まで）を入れておく
  void addFirst() {
    for (var day = 0; ; day++) {
      var t = day == 0 ? max(9.0, (now * 2).ceil() / 2) : 9.0;
      for (final e in [for (final e in events) if (e.day == day) e]..sort((a, b) => a.start.compareTo(b.start))) {
        if (e.end <= t) continue;
        if (e.start - t >= 1) break;
        t = (e.end * 2).ceil() / 2;
      }
      if (t + 1 <= 22) return write(Draft.add(day, t));
    }
  }

  void shift(double d) {
    final e = events.firstWhere((x) => x.id == selected), n = e.shift(d);
    if (n.start < 8 || n.end > 22) return;
    change([for (final x in events) x.id == e.id ? n : x], '「${e.title}」を ${km2Time(n.start)}〜${km2Time(n.end)} に移しました。');
  }

  void remove() {
    final e = events.firstWhere((x) => x.id == selected);
    change([for (final x in events) if (x.id != e.id) x], '「${e.title}」を削除しました。');
    selected = null;
  }

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'KM2 試作', color: hue.color(strength), debugShowCheckedModeBanner: false,
    builder: (context, _) {
      final mq = MediaQuery.of(context);
      final c = (dark ?? mq.platformBrightness == Brightness.dark) ? Km2Colors.night(hue, strength) : Km2Colors.light(hue, strength);
      final tabs = [const Km2TabItem('予定'), Km2TabItem('締め切り', count: open.length), const Km2TabItem('支出'), if (many) for (final x in extra) Km2TabItem(x), const Km2TabItem('設定')], reading = shelf.reading;
      final settings = page == (app == App.pdf ? 1 : tabs.length - 1);
      return MediaQuery(
        data: mq.copyWith(textScaler: scale == null ? mq.textScaler : TextScaler.linear(scale!)),
        child: Overlay.wrap(child: switch (app) {
          App.schedule => Km2Shell(
            colors: c, title: app.label, tabs: tabs, index: page, onTab: (i) => go(() => page = i),
            action: page == 0 && draft == null ? '予定を追加' : null, onAction: addFirst, panel: page == 0 && draft == null ? _panel() : null,
            side: page != 0 || draft == null ? null : editor(draft!, events, data.categories(scene), set: edit, onSave: save, onClose: leave),
            onBack: page == 0 ? null : () => go(() => page = 0),
            body: (context) => settings ? _settings(context.phone) : switch (page) { 0 => _week(context.phone), 1 => _dues(context.phone), 2 => _spending(context.phone), _ => _blank(context.phone, extra[page - 3]) },
          ),
          App.pdf => Km2Shell(
            colors: c, title: app.label, tabs: const [Km2TabItem('本棚'), Km2TabItem('設定')], index: page, onTab: (i) => shelf.go(() { page = i; shelf.selected = null; }),
            action: settings ? null : shelfAction(shelf), onAction: shelf.open, strip: settings || reading != null ? null : shelfStrip(shelf), panel: settings || reading != null ? null : shelfPanel(shelf), dialog: shelfDialog(shelf),
            focus: reading != null, onBack: reading != null ? shelf.close : (settings ? () => shelf.go(() => page = 0) : null),
            body: (context) => settings ? _settings(context.phone) : (reading != null ? ReaderPage(shelf) : ShelfPage(shelf)),
          ),
        }),
      );
    },
  );

  static const extra = ['授業', '成績', '持ち物', '連絡先'];
  Widget _blank(bool phone, String name) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Km2PageBar(name),
    _scroll(phone, 560, [const SizedBox(height: 16), Km2Empty(title: '「$name」はこの試作にはありません', body: 'メニューが 6 つ以上のときの動きを試すための項目です。', actions: [Km2Button('予定に戻る', onTap: () => go(() => page = 0))])]),
  ]);

  Widget _week(bool phone) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, g = Km2WeekGrid.gutter(s), n = Km2WeekGrid.fit(box.maxWidth, s);
    final monday = first - (data.date(first).weekday - 1), start = n == 7 ? monday : first;
    final all = draft == null ? events : [for (final e in events) if (e.id != draft!.id) e, draft!.event(Draft.mark)], kinds = data.categories(scene);
    final days = [for (var i = 0; i < n; i++) start + i], shown = [for (final e in all) if (days.contains(e.day)) e];
    view = (start, n);
    final hh = km2HourHeight(shown, touch: context.touch, base: context.touch ? 44 : ((MediaQuery.sizeOf(context).height - 190) / 14 / s).clamp(40, 60), textScale: s);
    if (!placed) {
      placed = true;
      // 開いたときは、いまの少し前から見せる
      WidgetsBinding.instance.addPostFrameCallback((_) { 
        if (!scroll.hasClients) return;
        final p = scroll.position, y = (now - 8) * hh; // もう見えているなら動かさない。動かすときは時刻の線にそろえる
        scroll.jumpTo(y < p.viewportDimension * .7 ? 0 : ((now.floor() - 1 - 8) * hh).clamp(0, p.maxScrollExtent));
      });
    }
    final due = [for (final d in days) [for (final x in data.dues(scene)) if (x.day == d) x]], a = data.date(start), b = data.date(days.last);
    void move(int d) => go(() { first = (n == 7 ? monday : first) + d; selected = null; });
    Widget cell(int i, Widget child) => Expanded(child: Container(decoration: BoxDecoration(border: Border(left: BorderSide(color: c.line))), child: child));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Km2PageBar(a.month == b.month ? '${a.month}月' : '${a.month}月〜${b.month}月', action: '追加', onAction: addFirst, tools: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          Km2IconButton(Km2Glyph.left, label: n == 7 ? '前の週' : '前の $n 日', onField: phone, onTap: start - n < -9 ? null : () => move(-n)),
          Km2IconButton(Km2Glyph.right, label: n == 7 ? '次の週' : '次の $n 日', onField: phone, onTap: start + n > 18 ? null : () => move(n)),
        ]),
        if (!days.contains(0)) Km2Button('今日', onField: phone, onTap: () => go(() { first = 0; selected = null; })),
        if (!phone && kinds.length > 3) Padding(padding: const EdgeInsets.only(left: 12), child: Km2Legend(kinds)),
      ]),
      if (phone && kinds.length > 3) Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 4), child: Km2Legend(kinds)),
      Container(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.edge))),
        child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(width: g, child: Align(alignment: Alignment.bottomRight, child: due.every((x) => x.isEmpty) ? null : Padding(padding: EdgeInsets.only(right: 8 * s, bottom: phone ? 14 : 6), child: T('締切', 12, color: c.ink2)))),
          for (var i = 0; i < n; i++) cell(i, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6), child: Semantics(label: '${data.mdw(days[i])}${days[i] == 0 ? '、今日' : ''}', excludeSemantics: true, header: true, child: Row(children: [
              Container(padding: EdgeInsets.symmetric(horizontal: days[i] == 0 ? 6 : 0), decoration: days[i] == 0 ? BoxDecoration(color: c.accent, borderRadius: const BorderRadius.all(Km2Radius.item)) : null, child: T('${data.date(days[i]).day}', 14, bold: true, color: days[i] == 0 ? c.onAccent : c.ink)),
              SizedBox(width: 6 * s), Flexible(child: T(data.wday(days[i]), 12, color: c.ink2)),
            ]))),
            for (final d in due[i]) _dueChip(d),
            const SizedBox(height: 4),
          ])),
        ])),
      ),
      Expanded(child: SingleChildScrollView(controller: scroll, child: Km2WeekGrid(
        days: days, events: all, now: now, hourHeight: hh, selected: draft == null ? selected : Draft.mark,
        onSelect: draft != null ? null : (e) => go(() => selected = selected == e.id ? null : e.id), onMore: (l) => go(() { selected = null; more = l; }), onAdd: addAt,
      ))),
    ]);
  });

  Widget _dueChip(Due d) => Builder(builder: (context) {
    final c = context.km2, s = context.textScale, on = done.contains(d.id);
    return Km2Tap(
      label: '締め切り、${data.mdw(d.day)} ${d.time}、${d.title}', selected: on, onTap: () => check(d), radius: 4,
      builder: (_, hover, _) => Container(
        constraints: BoxConstraints(minHeight: context.touch ? 44 : 24), color: hover ? c.sunken : null, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), alignment: Alignment.centerLeft,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: EdgeInsets.only(top: 1.5 * s), child: Km2Check(on)), const SizedBox(width: 6),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [T(d.title, 12, lines: 4, color: on ? c.ink2 : c.ink), T(d.time, 12, color: c.ink2)])),
        ]),
      ),
    );
  });

  Km2Panel? _panel() {
    final e = events.where((x) => x.id == selected).firstOrNull;
    if (e == null && more == null && message == null) return null;
    return Km2Panel(
      message: message, onUndo: undo == null ? null : () => setState(() { final f = undo!; undo = null; message = null; f(); }),
      title: e?.title, note: e == null ? null : '${data.mdw(e.day)} ${km2Time(e.start)}〜${km2Time(e.end)}　${e.category.name}${e.place.isEmpty ? '' : '　${e.place}'}',
      onClose: () => go(() => selected = null),
      children: [
        if (e != null) ...[Km2Button('−30\u00A0分', onTap: () => shift(-.5)), Km2Button('＋30\u00A0分', onTap: () => shift(.5)), Km2Button('編集', onTap: () => write(Draft.edit(e))), Km2Button('削除', danger: true, onTap: remove)],
        if (more != null) for (final x in more!) Km2Button('${km2Time(x.start)}〜${km2Time(x.end)}　${x.title}', onTap: () => go(() => selected = x.id)),
      ],
    );
  }

  Widget _scroll(bool phone, double max, List<Widget> children) => Expanded(child: SingleChildScrollView(child: Align(alignment: Alignment.topLeft, child: ConstrainedBox(
    constraints: BoxConstraints(maxWidth: max), child: Padding(padding: EdgeInsets.fromLTRB(phone ? 12 : 16, 0, phone ? 12 : 16, 32), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
  ))));

  Widget _group(String t) => Padding(padding: const EdgeInsets.only(top: 20, bottom: 4), child: Semantics(header: true, child: T(t, 14, bold: true)));

  Widget _dues(bool phone) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, slim = box.maxWidth / s < 260, all = data.dues(scene), sunday = 7 - data.date(0).weekday;
    Widget row(Due d) {
      final on = done.contains(d.id), left = d.day == 0 ? '今日' : 'あと ${d.day} 日', near = d.day <= 1 && !on, when = '${data.mdw(d.day)} ${d.time}';
      final title = T(d.title, 14, lines: null, color: on ? c.ink2 : c.ink), rest = T(left, 14, color: near ? c.danger : c.ink2, align: TextAlign.right);
      return Km2Tap(
        label: '${d.title}、$when まで、$left', selected: on, onTap: () => check(d), radius: 4,
        builder: (_, hover, _) => Container(
          constraints: BoxConstraints(minHeight: context.touch ? 48 : 36), padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(color: hover ? c.sunken : null, border: Border(bottom: BorderSide(color: c.hair))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: EdgeInsets.only(top: 3 * s, left: 2), child: Km2Check(on)), const SizedBox(width: 10),
            if (phone) Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, T(slim ? when.replaceAll('（', '\u2060（\u2060') : when, 12, color: c.ink2, lines: null), if (slim) T(left, 12, color: near ? c.danger : c.ink2)]))
            else ...[Expanded(child: title), SizedBox(width: 160 * s, child: T(when, 14, color: on ? c.ink2 : c.ink))],
            if (!slim) ...[SizedBox(width: 12 * s), SizedBox(width: phone ? null : 80 * s, child: rest)],
          ]),
        ),
      );
    }
    final groups = [('今週', [for (final d in all) if (d.day <= sunday) d]), ('来週', [for (final d in all) if (d.day > sunday && d.day <= sunday + 7) d]), ('それ以降', [for (final d in all) if (d.day > sunday + 7) d])];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Km2PageBar('締め切り'),
      _scroll(phone, 760 * s, [for (final (t, l) in groups) if (l.isNotEmpty) ...[_group(t), Container(height: 1, color: c.edge), for (final d in l) row(d)]]),
    ]);
  });

  Widget _spending(bool phone) => Builder(builder: (context) {
    final c = context.km2, s = context.textScale, top = [for (final (_, v, l) in data.spending) max(v, l)].reduce(max);
    final used = data.spending.fold(0, (a, x) => a + x.$2), limit = data.spending.fold(0, (a, x) => a + x.$3);
    Widget num(String t, double w, {bool bold = false, Color? color}) => SizedBox(width: w * s, child: T(t, 14, bold: bold, color: color, align: TextAlign.right));
    Widget line(List<Widget> cells, {Color? under, double h = 36}) => MergeSemantics(child: Container(
      constraints: BoxConstraints(minHeight: h * s), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: under ?? c.hair))), child: Row(children: cells)));
    Widget head(String t, {double? w}) => w == null ? T(t, 12, color: c.ink2) : SizedBox(width: w * s, child: T(t, 12, color: c.ink2, align: TextAlign.right));
    String rest(int v, int l) => v > l ? '${data.yen(v - l)} 超過' : data.yen(l - v);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Km2PageBar('11月の支出'),
      _scroll(phone, 1100 * s, [
        const SizedBox(height: 8),
        if (phone) ...[
          for (final (t, v, l) in [('合計', used, limit), ...data.spending]) MergeSemantics(child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t == '合計' ? c.ink : c.hair))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(alignment: WrapAlignment.spaceBetween, children: [T(t, 14, bold: t == '合計'), T('${data.yen(v)}\u00A0円', 14, bold: t == '合計')]),
              if (t != '合計') Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Km2Bar(value: v, limit: l, max: top)),
              Wrap(alignment: WrapAlignment.spaceBetween, children: [T('予算 ${data.yen(l)}\u00A0円', 12, color: c.ink2), T(v > l ? '${data.yen(v - l)}\u00A0円 超過' : '残り ${data.yen(l - v)}\u00A0円', 12, color: v > l ? c.danger : c.ink2)]),
            ]),
          )),
        ] else ...[
          line([Expanded(child: head('分類')), head('使った額（円）', w: 110), head('予算', w: 90), head('残り', w: 110), SizedBox(width: 24 * s), Expanded(flex: 3, child: head('予算の範囲と使った額'))], under: c.edge, h: 32),
          for (final (t, v, l) in data.spending) line([Expanded(child: T(t, 14)), num(data.yen(v), 110), num(data.yen(l), 90, color: c.ink2), num(rest(v, l), 110, color: v > l ? c.danger : null), SizedBox(width: 24 * s), Expanded(flex: 3, child: Km2Bar(value: v, limit: l, max: top))]),
          line([Expanded(child: T('合計', 14, bold: true)), num(data.yen(used), 110, bold: true), num(data.yen(limit), 90, color: c.ink2), num(rest(used, limit), 110, bold: true), SizedBox(width: 24 * s), const Expanded(flex: 3, child: SizedBox())], under: c.surface),
        ],
        _group('明細'),
        Container(height: 1, color: c.edge),
        for (final (d, t, k, v) in data.records) phone
          ? MergeSemantics(child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hair))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [T(t, 14, lines: null), T('$d　$k', 12, color: c.ink2, lines: null)])), const SizedBox(width: 8), T('${data.yen(v)}\u00A0円', 14)]),
            ))
          : line([SizedBox(width: 110 * s, child: T(d, 14)), Expanded(child: T(t, 14)), SizedBox(width: 90 * s, child: T(k, 14, color: c.ink2)), num(data.yen(v), 90)], h: 32),
      ]),
    ]);
  });

  Widget _settings(bool phone) => Builder(builder: (context) {
    final c = context.km2, s = context.textScale;
    Widget row(String title, String? note, Widget control) => Container(
      padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.hair))),
      child: Flex(direction: phone ? Axis.vertical : Axis.horizontal, crossAxisAlignment: phone ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
        SizedBox(width: phone ? null : 260 * s, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [T(title, 14, lines: null), if (note != null) T(note, 12, color: c.ink2, lines: null)])),
        SizedBox(width: phone ? 0 : 16, height: phone ? 8 : 0),
        phone ? control : Expanded(child: Align(alignment: Alignment.centerRight, child: control)),
      ]),
    );
    void time(double d) => go(() { now = (now + d).clamp(8.5, 21.9); placed = false; });
    const lights = <bool?>[null, false, true], sizes = <double?>[null, 1.0, 1.5, 2.0];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Km2PageBar('設定'),
      _scroll(phone, 760 * s, [
        _group('表示'),
        Container(height: 1, color: c.edge),
        row('アプリの色', 'アプリごとに 1 色を選ぶ', Km2Segments(labels: [for (final h in Km2Hue.values) h.label], index: hue.index, onChanged: (i) => go(() => hues[app] = Km2Hue.values[i]))),
        row('色の強さ', null, Km2Segments(labels: [for (final x in Km2Strength.values) x.label], index: strength.index, onChanged: (i) => go(() => strength = Km2Strength.values[i]))),
        row('明るさ', null, Km2Segments(labels: const ['端末に合わせる', 'ライト', 'ダーク'], index: lights.indexOf(dark), onChanged: (i) => go(() => dark = lights[i]))),
        row('文字の大きさ', null, Km2Segments(labels: const ['端末に合わせる', '100%', '150%', '200%'], index: sizes.indexOf(scale), onChanged: (i) => go(() { scale = sizes[i]; placed = false; }))),
        _group('試作の中身'),
        Container(height: 1, color: c.edge),
        row('試すアプリ', '同じ KM2 で、色と主役の画面だけが違う', Km2Segments(labels: [for (final a in App.values) a.label], marks: [for (final a in App.values) Container(foregroundDecoration: BoxDecoration(border: Border.all(color: Km2Colors.white), borderRadius: BorderRadius.circular(5 * s)), child: Km2AppMark(a.mark, hue: hues[a]!, size: 22 * s))], index: app.index, onChanged: (i) => go(() { app = App.values[i]; page = 0; placed = false; draft = null; }))),
        if (app == App.pdf) row('本棚の様子', '変更はページを閉じると消える', Km2Segments(labels: [for (final x in ShelfScene.values) x.label], index: shelf.scene.index, onChanged: (i) { shelf.show(ShelfScene.values[i]); go(() => page = 0); })),
        if (app == App.schedule) ...[row('メニューの数', '6 つ以上は「ほか」にまとめる', Km2Segments(labels: const ['4\u00A0つ', '8\u00A0つ'], index: many ? 1 : 0, onChanged: (i) => go(() { many = i == 1; page = many ? 7 : 3; }))),
        row('予定の場面', '変更はページを閉じると消える', Km2Segments(labels: [for (final x in Scene.values) x.label], index: scene.index, onChanged: (i) => go(() { scene = Scene.values[i]; events = data.events(scene); selected = null; draft = null; first = 0; done.clear(); placed = false; }))),
        row('いまの時刻', null, Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [Km2Button('−30\u00A0分', onTap: () => time(-.5)), T(km2Time(now), 14, bold: true), Km2Button('＋30\u00A0分', onTap: () => time(.5))]))],
      ]),
    ]);
  });
}
