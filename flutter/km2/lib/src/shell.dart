import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'controls.dart';
import 'feedback.dart';
import 'tabs.dart';
import 'tap.dart';
import 'theme.dart';

/// アプリの外枠。色の帯のメニュー・作業面・操作欄・横に開く画面・確認の画面の置き場所を決める。
/// アプリが自由に作るのは body の中だけ
class Km2Shell extends StatefulWidget {
  const Km2Shell({super.key, required this.colors, required this.title, required this.tabs, required this.index, required this.onTab, this.tools = const [], this.action, this.onAction, this.strip, required this.body, this.panel, this.side, this.dialog, this.focus = false, this.onBack});
  final Km2Colors colors;
  final String title;
  final List<Km2TabItem> tabs;
  final int index;
  final ValueChanged<int> onTab;

  /// PC の帯の右に置くもの（検索・アカウントなど）。帯の上なので onField の部品を使う
  final List<Widget> tools;

  /// 主な操作。PC では帯の右に出す（スマホでは Km2PageBar に置く）
  final String? action;
  final VoidCallback? onAction;
  final Widget? strip;
  final Km2Panel? panel;
  final WidgetBuilder body;

  /// 項目の多い入力。PC では作業面の右、スマホでは全画面に開く
  final Km2Side? side;
  final Km2Dialog? dialog;

  /// 読む・書くなど、1 つの仕事に集中する画面。メニューを隠し、Km2PageBar を色の面に置く
  final bool focus;

  /// 奥の画面にいるときの戻り方。画面の「戻る」のほか、端末やブラウザの戻る操作と Esc で呼ばれる
  final VoidCallback? onBack;
  @override
  State<Km2Shell> createState() => _Km2ShellState();
}

class _Km2ShellState extends State<Km2Shell> with WidgetsBindingObserver {
  FocusNode? _before;
  List<int>? _more; // 「ほか」に入っている画面。開いているときだけ
  bool _handles = false;

  /// 戻る操作で閉じるもの。手前にあるものから順に 1 つずつ
  VoidCallback? get _back => widget.dialog?.onCancel ?? (_more == null ? null : () => setState(() => _more = null)) ?? widget.side?.onClose ?? widget.panel?.onClose ?? widget.onBack;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  Future<bool> didPopRoute() async { final f = _back; f?.call(); return f != null; }

  @override
  void didUpdateWidget(Km2Shell old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index || old.tabs.length != widget.tabs.length) _more = null;
    final was = old.dialog != null || old.side != null, now = widget.dialog != null || widget.side != null;
    if (!was && now) _before = FocusManager.instance.primaryFocus;
    if (was && !now) {
      final n = _before; // 確認や入力の画面を閉じたら、開く前にいた所へ戻す
      WidgetsBinding.instance.addPostFrameCallback((_) { if (n?.context != null) n!.requestFocus(); });
    }
  }

  void _tab(int i) { setState(() => _more = null); widget.onTab(i); }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = widget.colors, phone = box.maxWidth / context.textScale < 720, side = widget.side, full = phone && side != null, open = _more != null;
    final mobile = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
    final keys = MediaQuery.viewInsetsOf(context).bottom; // 画面のキーボードの高さ
    if (_handles != (_back != null)) {
      SystemNavigator.setFrameworkHandlesBack(_handles = _back != null); // Android の戻る操作を受け取る
      if (kIsWeb && _handles) SystemNavigator.selectSingleEntryHistory(); // ブラウザの戻るを受け取る。戻る所がないときは、ふつうに前のページへ出る
    }
    void more(List<int> rest) => setState(() => _more = open ? null : rest);
    // 「ほか」の一覧。後ろを覆わず、メニューにつなげて開く
    final others = !open ? null : FocusTraversalGroup(child: Container(
      padding: EdgeInsets.symmetric(horizontal: phone ? 12 : 16, vertical: 10), decoration: BoxDecoration(color: c.surface, border: phone ? Border(top: BorderSide(color: c.edge)) : Border(bottom: BorderSide(color: c.edge))),
      child: Km2Chips(labels: [for (final i in _more!) widget.tabs[i].say], index: null, onChanged: (k) => _tab(_more![k])),
    ));
    return Km2Theme(colors: c, touch: phone || mobile, phone: phone, focus: widget.focus, child: Builder(builder: (context) => Actions(
      actions: {DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) { _back?.call(); return null; })},
      child: ColoredBox(color: c.field, child: Stack(children: [
        Positioned.fill(child: ExcludeFocus(excluding: widget.dialog != null, child: Padding(padding: EdgeInsets.only(bottom: keys), child: SafeArea(child: FocusScope(autofocus: true, // 開いた直後から Tab キーで動けるようにする
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!phone && !widget.focus) ...[Km2TopTabs(title: widget.title, items: widget.tabs, index: widget.index, onChanged: _tab, open: open, onMore: more, action: widget.action == null && widget.tools.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, children: [for (final t in widget.tools) Padding(padding: const EdgeInsets.only(right: 8), child: t), if (widget.action != null) Km2Button(widget.action!, primary: true, onField: true, onTap: widget.onAction)])), ?others],
            Expanded(child: ColoredBox(color: c.surface, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: Stack(children: [
                // 全画面の入力の後ろでも作業面は残し、閉じたら同じ所に戻れるようにする
                Positioned.fill(child: ExcludeFocus(excluding: full, child: ExcludeSemantics(excluding: full, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (!phone) ?widget.strip, Expanded(child: FocusTraversalGroup(child: widget.body(context))), ?widget.panel,
                ])))),
                if (full) Positioned.fill(child: ColoredBox(color: c.surface, child: side)),
              ])),
              if (side != null && !phone) Container(width: 360 * context.textScale, decoration: BoxDecoration(border: Border(left: BorderSide(color: c.edge))), child: side),
            ]))),
            if (phone && keys == 0 && !full && !widget.focus) ...[?others, Km2BottomTabs(items: widget.tabs, index: widget.index, onChanged: _tab, open: open, onMore: more)],
          ])))))),
        if (widget.dialog != null) Positioned.fill(child: SafeArea(top: false, child: widget.dialog!)),
      ])),
    )));
  });
}

/// 画面の題名と、その画面の操作。スマホと集中する画面では色の面に置く
class Km2PageBar extends StatelessWidget {
  const Km2PageBar(this.title, {super.key, this.back, this.onBack, this.note, this.tools = const [], this.action, this.onAction, this.strip});
  final String title;

  /// 戻る先の名前。奥の画面のときに付ける
  final String? back;
  final VoidCallback? onBack;
  final String? note;
  final List<Widget> tools;

  /// スマホのときだけ右端に出す、主な操作
  final String? action;
  final VoidCallback? onAction;

  /// スマホのときだけ題名の下に出す帯
  final Widget? strip;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, phone = context.phone, band = context.band;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Container(
        constraints: const BoxConstraints(minHeight: 56), padding: EdgeInsets.fromLTRB(back != null ? 6 : (phone ? 12 : 16), 6, phone ? 12 : 16, 6), color: band ? c.field : null,
        child: Row(children: [
          Expanded(child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (back != null) Km2BackButton(back!, onField: band, onTap: onBack!),
            Semantics(header: true, child: T(title, back == null ? 20 : 14, bold: true, color: band ? c.onField : null, lines: back == null ? 1 : 2)), if (note != null) T(note!, 12, color: band ? c.onField : c.ink2, lines: null), ...tools,
          ])),
          if (phone && action != null) ...[const SizedBox(width: 8), Km2Button(action!, primary: true, onField: true, onTap: onAction)],
        ]),
      ),
      if (phone) ?strip,
    ]);
  }
}

/// 横に開く画面。3 つ以上の項目を入れるときに使う（1〜2 つなら操作欄で足りる）。
/// PC では作業面を押し縮めて並べるので、入れた結果を見ながら直せる
class Km2Side extends StatelessWidget {
  const Km2Side({super.key, required this.title, required this.from, required this.onClose, required this.children, required this.actions});

  /// from は、スマホで戻る先の名前
  final String title, from;
  final VoidCallback onClose;
  final List<Widget> children, actions;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, phone = context.phone, pad = phone ? 12.0 : 16.0;
    return Semantics(container: true, explicitChildNodes: true, label: title, child: FocusTraversalGroup(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (phone) Km2PageBar(title, back: from, onBack: onClose)
      else Padding(padding: const EdgeInsets.fromLTRB(16, 12, 8, 4), child: Row(children: [Expanded(child: Semantics(header: true, child: T(title, 14, bold: true, lines: null))), Km2IconButton(Km2Glyph.close, label: '閉じる', onTap: onClose)])),
      Expanded(child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(pad, phone ? 14 : 6, pad, 20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, w) in children.indexed) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 16), child: w),
      ]))),
      Container(padding: EdgeInsets.symmetric(horizontal: pad, vertical: 10), decoration: BoxDecoration(border: Border(top: BorderSide(color: c.edge))), child: Wrap(spacing: 8, runSpacing: 8, children: actions)),
    ])));
  }
}
