// 「ぱらぱらPDF」の本棚。
// オリジナルにしたのは本棚の並びだけ: 本が色の棚板に立ち、小口（右の紙の束）の厚みがページ数になる。
// 題名の帯・探す欄・操作欄・帯・確認の画面は、すべて KM2 の部品
import 'dart:async';
import 'dart:math';
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';
import 'pages.dart';

/// 本棚の様子
enum ShelfScene {
  usual('ふつう'), empty('空'), failed('開けなかった'), offline('通信なし');
  const ShelfScene(this.label);
  final String label;
}

/// 表紙の絵の種類（本物では PDF の 1 ページ目になる）
enum Face { slide, handout, paper, form }

class Doc {
  const Doc(this.id, this.title, this.folder, this.pages, this.face, this.opened, {int notes = 0, List<int>? stuck, this.pinned = false}) : _notes = notes, _stuck = stuck;
  final String id, title, folder;
  final int pages, _notes;

  /// 付箋を貼ったページ。試作では、はじめの枚数だけ決めておき、等間隔に置く
  final List<int>? _stuck;
  List<int> get marks => _stuck ?? [for (var i = 1; i <= _notes; i++) i * pages ~/ (_notes + 1)];
  int get notes => _stuck?.length ?? _notes;
  final Face face;

  /// 開いた順（大きいほど最近）
  final int opened;
  final bool pinned;
  Doc copy({String? id, String? title, String? folder, int? opened, bool? pinned, List<int>? stuck}) => Doc(id ?? this.id, title ?? this.title, folder ?? this.folder, pages, face, opened ?? this.opened, notes: _notes, stuck: stuck ?? _stuck, pinned: pinned ?? this.pinned);
}

const _docs = [
  Doc('1', '気象学 第 9 回 前線と低気圧', '授業', 34, Face.slide, 20, notes: 4, pinned: true),
  Doc('2', '地球化学実験 手引き', '授業', 128, Face.handout, 19, notes: 12, pinned: true),
  Doc('3', '統計演習 レポート 3 の課題', '授業', 4, Face.handout, 18, notes: 1),
  Doc('4', '湖の氷と気温の長期変化', '論文', 18, Face.paper, 17, notes: 6),
  Doc('5', '水圏環境学 教科書 第 2 部', '授業', 214, Face.handout, 16, notes: 3),
  Doc('6', '環境分析学 レポート 2 下書き', '授業', 9, Face.handout, 15),
  Doc('7', '労働条件の書類', '書類', 6, Face.form, 14),
  Doc('8', '積雪の多い年と少ない年の比較', '論文', 26, Face.paper, 13, notes: 2),
  Doc('9', '定期券の申込書', '書類', 2, Face.form, 12),
  Doc('10', 'プリンターの取扱説明書', '書類', 96, Face.handout, 11),
  Doc('11', '説明会の資料', '書類', 42, Face.slide, 10),
];

enum _Mode { menu, name, folder, newFolder }

class ShelfModel extends ChangeNotifier {
  ShelfScene scene = ShelfScene.usual;
  List<Doc> docs = _docs;
  String query = '', draft = '';
  bool byName = false;
  String? folder, selected, message, error;
  List<Doc>? undo;
  _Mode mode = _Mode.menu;
  Doc? confirm;

  /// 取り込みの進み（0〜1）。null は取り込んでいない
  double? work;
  Timer? _timer;
  static const seconds = 12;

  /// 読んでいる書類とページ。at は、前に読んだ所
  String? book;
  int page = 0;
  final at = <String, int>{};
  Doc? get reading => docs.where((d) => d.id == book).firstOrNull;
  void read(Doc d, [int? p]) => go(() { book = d.id; page = p ?? at[d.id] ?? 0; });
  void turn(int p) { if (p != page) set(() { page = p; at[book!] = p; }); }

  /// 本棚へ戻る。読んでいた本は選んだままにして、どこから来たかが分かるようにする
  void close() => go(() { selected = book; book = null; mode = _Mode.menu; });
  void stick() => set(() { final d = reading!, l = [...d.marks]; l.contains(page) ? l.remove(page) : l.add(page); l.sort(); docs = [for (final x in docs) x.id == d.id ? d.copy(stuck: l) : x]; });

  Doc? get picked => docs.where((d) => d.id == selected).firstOrNull;
  List<String> get folders => {for (final d in docs) if (d.folder.isNotEmpty) d.folder}.toList();
  List<Doc> get shown => [for (final d in docs) if ((folder == null || d.folder == folder) && d.title.toLowerCase().contains(query.trim().toLowerCase())) d]..sort(byName ? (a, b) => a.title.compareTo(b.title) : (a, b) => b.opened.compareTo(a.opened));

  void set(VoidCallback f) { f(); notifyListeners(); }
  void go(VoidCallback f) => set(() { message = null; undo = null; error = null; f(); });
  void change(List<Doc> to, String text) => set(() { undo = docs; docs = to; message = text; error = null; mode = _Mode.menu; });

  void show(ShelfScene s) => go(() { scene = s; docs = s == ShelfScene.empty ? const [] : _docs; query = ''; folder = null; selected = null; confirm = null; book = null; at.clear(); stop(quiet: true); });
  void select(String id) => go(() { selected = selected == id ? null : id; mode = _Mode.menu; });
  void put(Doc d, String text) => change([for (final x in docs) x.id == d.id ? d : x], text);

  void rename() {
    final d = picked!, t = draft.trim();
    if (t.isEmpty) return set(() => error = '名前を入力してください。');
    if (docs.any((x) => x.id != d.id && x.title == t)) return set(() => error = '同じ名前の書類があります。番号や日付を足してください。');
    put(d.copy(title: t), '名前を「$t」に変えました。');
  }

  void toFolder(String f) { final d = picked!; put(d.copy(folder: f), '「${d.title}」を「$f」に入れました。'); }
  void addFolder() => draft.trim().isEmpty ? set(() => error = '名前を入力してください。') : toFolder(draft.trim());
  void copyDoc() { final d = picked!; change([...docs, d.copy(id: '${d.id}c${docs.length}', title: '${d.title} の写し', opened: 99, pinned: false)], '「${d.title}」の写しを作りました。'); }
  void remove() { final d = confirm!; set(() { docs = [for (final x in docs) if (x.id != d.id) x]; confirm = null; selected = null; undo = null; message = '「${d.title}」を削除しました。'; if (folder != null && !folders.contains(folder)) folder = null; }); }

  /// PDF を開く。試作なので、200 ページの書類を読み込むふりをする
  void open() {
    if (work != null) return;
    go(() { work = 0; selected = null; if (scene == ShelfScene.failed) scene = ShelfScene.usual; });
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final w = work! + .2 / seconds;
      if (w < 1) return set(() => work = w);
      _timer?.cancel();
      work = null;
      change([...docs, Doc('new${docs.length}', '気象学 教科書', '授業', 200, Face.handout, 100 + docs.length)], '「気象学 教科書」を本棚に入れました。');
    });
  }

  void stop({bool quiet = false}) { _timer?.cancel(); if (work == null) return; work = null; if (!quiet) go(() => message = '取り込みを止めました。本棚は前のままです。'); }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }
}

/// 主な操作。本棚が空のときは、棚の上のボタンに任せて 1 つだけにする
String? shelfAction(ShelfModel m) => m.docs.isEmpty && m.work == null ? null : 'PDF を開く';

/// 本棚の画面の上に出す帯
Widget? shelfStrip(ShelfModel m) => switch (m.scene) {
  ShelfScene.offline => Km2Strip(title: '通信できません', body: '本棚の書類はこのまま読めます。つながったら同期します。', actions: [Km2Button('もう一度つなぐ', onTap: () => m.show(ShelfScene.usual))]),
  ShelfScene.failed => Km2Strip(bad: true, title: '「スキャン 12-03」を開けませんでした', body: 'ファイルが途中で切れています。元のファイルを保存し直してから開いてください。', actions: [Km2Button('閉じる', onTap: () => m.set(() => m.scene = ShelfScene.usual))]),
  _ => null,
};

/// 選んだ本の操作欄
Km2Panel? shelfPanel(ShelfModel m) {
  final d = m.picked;
  if (d == null && m.message == null) return null;
  final close = Km2Button('キャンセル', onTap: () => m.set(() { m.mode = _Mode.menu; m.error = null; }));
  void to(_Mode x, [String draft = '']) => m.go(() { m.mode = x; m.draft = draft; });
  Widget input(String label, String? hint, VoidCallback done) => Builder(builder: (context) => SizedBox(width: 300 * context.textScale, child: Km2Input(
      key: ValueKey(m.mode), label: label, hint: hint, value: m.draft, error: m.error, autofocus: true, onChanged: (v) => m.set(() { m.draft = v; m.error = null; }), onSubmitted: (_) => done())));
  return Km2Panel(
    message: m.message, onUndo: m.undo == null ? null : () => m.set(() { m.docs = m.undo!; m.undo = null; m.message = null; }),
    title: d == null || m.mode != _Mode.menu ? null : d.title, note: d == null || m.mode != _Mode.menu ? null : '${d.pages}\u00A0ページ${d.notes > 0 ? '・付箋 ${d.notes}\u00A0枚' : ''}${d.folder.isEmpty ? '' : '　${d.folder}'}',
    onClose: m.mode == _Mode.menu || d == null ? () => m.go(() => m.selected = null) : null,
    children: d == null ? const [] : switch (m.mode) {
      _Mode.menu => [
        Km2Button((m.at[d.id] ?? 0) > 0 ? '続きから開く（${m.at[d.id]! + 1}\u00A0ページ）' : '開く', primary: true, onTap: () => m.read(d)),
        Km2Button(d.pinned ? 'ピン留めを外す' : 'ピン留め', onTap: () => m.put(d.copy(pinned: !d.pinned), d.pinned ? 'ピン留めを外しました。' : 'いちばん上の棚に置きました。')),
        Km2Button('名前を変える', onTap: () => to(_Mode.name, d.title)), Km2Button('フォルダーに入れる', onTap: () => to(_Mode.folder)), Km2Button('写しを作る', onTap: m.copyDoc),
        Km2Button('削除', danger: true, onTap: () => m.go(() => m.confirm = d)),
      ],
      _Mode.name => [input('書類の名前', null, m.rename), Km2Button('保存', primary: true, onTap: m.rename), close],
      _Mode.folder => [T('「${d.title}」を入れるフォルダー', 14, lines: null), Km2Chips(labels: m.folders, index: m.folders.indexOf(d.folder), onChanged: (i) => m.toFolder(m.folders[i])), Km2Button('新しいフォルダー', onTap: () => to(_Mode.newFolder)), close],
      _Mode.newFolder => [input('フォルダーの名前', '例: 気象学', m.addFolder), Km2Button('作って入れる', primary: true, onTap: m.addFolder), close],
    },
  );
}

Km2Dialog? shelfDialog(ShelfModel m) => m.confirm == null ? null : Km2Dialog(
  title: '「${m.confirm!.title}」を削除しますか', body: '${m.confirm!.pages}\u00A0ページと、書き込み・付箋が消えます。元に戻せません。', action: '削除',
  onAction: m.remove, onCancel: () => m.set(() => m.confirm = null),
);

class ShelfPage extends StatelessWidget {
  const ShelfPage(this.m, {super.key});
  final ShelfModel m;
  @override
  Widget build(BuildContext context) {
    final s = context.textScale, pad = context.phone ? 12.0 : 16.0, list = m.shown, folders = m.folders;
    final pinned = [for (final d in list) if (d.pinned) d], rest = [for (final d in list) if (!d.pinned) d];
    Widget inset(Widget w, {double top = 0, double bottom = 0}) => Padding(padding: EdgeInsets.fromLTRB(pad, top, pad, bottom), child: w);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Km2PageBar('本棚', note: m.docs.isEmpty ? null : '${m.docs.length}\u00A0冊・${m.docs.fold(0, (a, d) => a + d.pages)}\u00A0ページ', action: shelfAction(m), onAction: m.open, strip: shelfStrip(m)),
      Expanded(child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (m.docs.isNotEmpty) inset(top: context.phone ? 12 : 2, bottom: 8, LayoutBuilder(builder: (context, box) {
          final find = Km2Input(label: '探す', inline: true, value: m.query, onChanged: (v) => m.go(() { m.query = v; m.selected = null; }));
          final sort = Km2Segments(labels: const ['開いた順', '名前順'], index: m.byName ? 1 : 0, onChanged: (i) => m.go(() => m.byName = i == 1));
          final where = Km2Chips(labels: ['すべて', ...folders], index: m.folder == null ? 0 : folders.indexOf(m.folder!) + 1, onChanged: (i) => m.go(() { m.folder = i == 0 ? null : folders[i - 1]; m.selected = null; }));
          final side = km2Width(context, '開いた順名前順', 14, bold: true) + 60; // 並べ方の幅
          return Wrap(spacing: 16, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (box.maxWidth >= side + 130 * s) SizedBox(width: min(box.maxWidth, 280 * s + side), child: Row(children: [Expanded(child: find), const SizedBox(width: 8), SizedBox(width: side - 8, child: Align(alignment: Alignment.centerLeft, child: sort))]))
            else ...[find, sort],
            where,
          ]);
        })),
        if (m.work != null) inset(top: 8, bottom: 8, Align(alignment: Alignment.centerLeft, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: 720 * s), child: Km2Progress(
          title: '「気象学 教科書」（200\u00A0ページ）を取り込んでいます', steps: const ['ファイルを読む', '表紙を作る', '本棚に並べる'], step: m.work! < .3 ? 0 : (m.work! < .8 ? 1 : 2), value: m.work!, left: ((1 - m.work!) * ShelfModel.seconds).ceil(), stopLabel: '取り込みを止める', onStop: m.stop)))),
        if (m.docs.isEmpty && m.work == null) _Shelf(const [], m, empty: Km2Empty(title: '書類はまだありません', body: 'PDF を開くと、ここに表紙が並びます。', actions: [Km2Button('PDF を開く', primary: true, onTap: m.open), Km2Button('使い方の書類で試す', onTap: () => m.show(ShelfScene.usual))]))
        else if (list.isEmpty && m.work == null) inset(top: 16, Km2Empty(title: '「${m.query}」に合う書類はありません', body: '名前の一部だけでも探せます。', actions: [Km2Button('検索を消す', onTap: () => m.go(() => m.query = ''))])),
        if (pinned.isNotEmpty) ...[inset(top: 8, _head('ピン留め')), _Shelf(pinned, m)],
        if (rest.isNotEmpty) ...[inset(top: 8, _head(pinned.isEmpty ? (m.folder ?? 'すべての書類') : 'ほかの書類')), _Shelf(rest, m)],
        const SizedBox(height: 24),
      ]))),
    ]);
  }

  Widget _head(String t) => Semantics(header: true, child: T(t, 14, bold: true));
}

/// 棚。本の下の端をそろえ、画面の端から端まで色の棚板を通す
class _Shelf extends StatelessWidget {
  const _Shelf(this.docs, this.m, {this.empty});
  final List<Doc> docs;
  final ShelfModel m;
  final Widget? empty;
  static const board = 12.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = context.km2, s = context.textScale, pad = context.phone ? 6.0 : 10.0, w = box.maxWidth - pad * 2;
    final plank = DecoratedBox(decoration: BoxDecoration(color: c.field, border: Border(top: BorderSide(color: c.ink))));
    if (empty != null) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Container(constraints: const BoxConstraints(minHeight: 180), padding: EdgeInsets.fromLTRB(pad + 6, 24, pad + 6, 20), alignment: Alignment.bottomLeft, child: empty), SizedBox(height: board, child: plank)]);
    final cols = max(2, w ~/ (max(104, 116 * (s > 1 ? 1 + (s - 1) * .5 : 1)))), cell = min(172.0, w / cols), face = cell - 12 - 24, h = face * 1.38 + 14;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < docs.length; i += cols) Stack(children: [
        Positioned(left: 0, right: 0, top: h, height: board, child: plank),
        Padding(padding: EdgeInsets.symmetric(horizontal: pad), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final d in docs.skip(i).take(cols)) SizedBox(width: cell, child: _Book(key: ValueKey(d.id), d, face: face, height: h, selected: m.selected == d.id, trigger: (m.selected, m.mode, m.message), onTap: () => m.select(d.id))),
        ])),
      ]),
    ]);
  });
}

/// 本 1 冊。表紙を横になぞると、開かずに中が見える
class _Book extends StatefulWidget {
  const _Book(this.d, {super.key, required this.face, required this.height, required this.selected, required this.trigger, required this.onTap});
  final Doc d;
  final double face, height;
  final bool selected;
  final Object trigger;
  final VoidCallback onTap;
  @override
  State<_Book> createState() => _BookState();
}

class _BookState extends State<_Book> {
  int? peek;
  void _at(double x) { final p = ((x - 6) / widget.face * widget.d.pages).floor().clamp(0, widget.d.pages - 1); if (p != peek) setState(() => peek = p); }
  void _end() => setState(() => peek = null);

  @override
  Widget build(BuildContext context) {
    final d = widget.d, c = context.km2, w = widget.face, thick = (2 + d.pages / 10).clamp(3.0, 22.0), h = d.face == Face.slide ? w * .75 : w * 1.38;
    return MouseRegion(onHover: (e) => _at(e.localPosition.dx), onExit: (_) => _end(), child: GestureDetector(
      onHorizontalDragUpdate: (e) => _at(e.localPosition.dx), onHorizontalDragEnd: (_) => _end(), onHorizontalDragCancel: _end, excludeFromSemantics: true,
      child: Stack(children: [
        if (widget.selected) Positioned.fill(child: Km2Reveal(widget.trigger)),
        Km2Tap(
          label: '${d.title}、${d.pages} ページ${d.notes > 0 ? '、付箋 ${d.notes} 枚' : ''}', selected: widget.selected ? true : null, radius: 4, onTap: widget.onTap,
          builder: (_, hover, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(height: widget.height, child: Align(alignment: Alignment.bottomLeft, child: Padding(padding: const EdgeInsets.only(left: 6), child: CustomPaint(
              size: Size(w + thick, h), painter: _Cover(d, c, thick, peek ?? 0, widget.selected ? 3 : (hover ? 2 : 1)))))),
            const SizedBox(height: _Shelf.board),
            Padding(padding: const EdgeInsets.fromLTRB(6, 6, 6, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              T(d.title, 12, bold: true, lines: 3),
              T(peek == null ? '${d.pages}\u00A0ページ' : '${peek! + 1} / ${d.pages}', 12, color: c.ink2),
            ])),
          ]),
        ),
      ]),
    ));
  }
}

/// 表紙と小口。紙はダークでも白のまま
class _Cover extends CustomPainter {
  const _Cover(this.d, this.c, this.thick, this.page, this.line);
  final Doc d;
  final Km2Colors c;
  final double thick, line;
  final int page;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width - thick, h = s.height, paper = Offset.zero & Size(w, h), ink = Paint()..color = Km2Colors.black, gray = Paint()..color = const Color(0xFFC4C4C4), edge = Rect.fromLTWH(w, 0, thick, h);
    // 付箋は小口の上にはみ出す
    for (var i = 0; i < min(d.notes, 6); i++) {
      final x = w + 1 + (thick - 6).clamp(0, 99) * (i + .5) / min(d.notes, 6), r = Rect.fromLTWH(x, -5 - (i % 2) * 2.0, 4, 9);
      canvas.drawRect(r, Paint()..color = c.field);
      canvas.drawRect(r, Paint()..color = c.ink..style = PaintingStyle.stroke..strokeWidth = .8);
    }
    canvas.drawRect(edge, Paint()..color = Km2Colors.white);
    for (var x = w + 2.0; x < s.width - 1; x += 2) { canvas.drawRect(Rect.fromLTWH(x, 0, .8, h), Paint()..color = const Color(0xFF8A8A8A)); }
    if (page > 0) canvas.drawRect(Rect.fromLTWH(w + (thick - 2) * page / d.pages, 0, 2, h), ink);
    canvas.drawRect(paper, Paint()..color = Km2Colors.white);
    canvas.save();
    canvas.clipRect(paper);
    page == 0 ? _front(canvas, w, h, ink, gray) : paintPage(canvas, Size(w, h), d, page);
    canvas.restore();
    final frame = c.dark ? c.ink : Km2Colors.black;
    canvas.drawRect((Offset.zero & s).deflate(line / 2), Paint()..color = frame..style = PaintingStyle.stroke..strokeWidth = line);
    canvas.drawRect(Rect.fromLTWH(w, 0, 1, h), Paint()..color = frame);
  }

  void _text(Canvas canvas, String t, Offset o, double size, double width, {int lines = 4, TextAlign align = TextAlign.left}) {
    final p = TextPainter(text: TextSpan(text: t, style: km2Text(12, Km2Colors.black, bold: true).copyWith(fontSize: size, height: 1.35)), textDirection: TextDirection.ltr, textAlign: align, maxLines: lines)..layout(minWidth: width, maxWidth: width);
    p.paint(canvas, o);
    p.dispose();
  }

  void _lines(Canvas canvas, Paint p, double x, double y, double w, double bottom, int seed, {double gap = 5}) {
    for (var i = 0; y < bottom; i++, y += gap) { canvas.drawRect(Rect.fromLTWH(x, y, w * ((i + seed) % 5 == 4 ? .55 : 1 - ((i * 7 + seed) % 3) * .03), 1.4), p); }
  }

  void _front(Canvas canvas, double w, double h, Paint ink, Paint gray) {
    final m = w * .1;
    switch (d.face) {
      case Face.slide:
        _text(canvas, d.title, Offset(m, h * .26), w * .1, w - m * 2, lines: 3);
        canvas.drawRect(Rect.fromLTWH(m, h * .82, w * .3, 1.4), gray);
      case Face.handout:
        _text(canvas, d.title, Offset(m, m * 1.1), w * .1, w - m * 2, lines: 3);
        _lines(canvas, gray, m, h * .42, w - m * 2, h - m, d.pages);
      case Face.paper:
        _text(canvas, d.title, Offset(m, m), w * .085, w - m * 2, lines: 3, align: TextAlign.center);
        final cw = (w - m * 2 - 6) / 2;
        _lines(canvas, gray, m, h * .36, cw, h - m, d.pages, gap: 4);
        _lines(canvas, gray, m + cw + 6, h * .36, cw, h * .6, d.pages + 2, gap: 4);
        canvas.drawRect(Rect.fromLTWH(m + cw + 6, h * .64, cw, h * .2), Paint()..color = gray.color..style = PaintingStyle.stroke);
      case Face.form:
        _text(canvas, d.title, Offset(m, m), w * .09, w - m * 2, lines: 2, align: TextAlign.center);
        for (var i = 0; i < 6; i++) { canvas.drawRect(Rect.fromLTWH(m, h * .34 + i * h * .095, w - m * 2, h * .095), Paint()..color = gray.color..style = PaintingStyle.stroke); }
        canvas.drawRect(Rect.fromLTWH(m + w * .22, h * .34, 1, h * .57), gray);
    }
  }

  @override
  bool shouldRepaint(_Cover o) => o.d != d || o.page != page || o.line != line || o.thick != thick || o.c.field != c.field || o.c.dark != c.dark;
}
