import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'tabs.dart';
import 'tap.dart';
import 'theme.dart';

/// アプリの外枠。色の帯のメニュー・作業面・操作欄・確認の画面の置き場所を決める。
/// アプリが自由に作るのは body の中だけ
class Km2Shell extends StatefulWidget {
  const Km2Shell({super.key, required this.colors, required this.title, required this.tabs, required this.index, required this.onTab, this.action, this.onAction, this.strip, required this.body, this.panel, this.dialog});
  final Km2Colors colors;
  final String title;
  final List<Km2TabItem> tabs;
  final int index;
  final ValueChanged<int> onTab;

  /// 主な操作。PC では帯の右に出す（スマホでは Km2PageBar に置く）
  final String? action;
  final VoidCallback? onAction;
  final Widget? strip, panel, dialog;
  final WidgetBuilder body;
  @override
  State<Km2Shell> createState() => _Km2ShellState();
}

class _Km2ShellState extends State<Km2Shell> {
  FocusNode? _before;

  @override
  void didUpdateWidget(Km2Shell old) {
    super.didUpdateWidget(old);
    if (old.dialog == null && widget.dialog != null) _before = FocusManager.instance.primaryFocus;
    if (old.dialog != null && widget.dialog == null) {
      final n = _before; // 確認の画面を閉じたら、開く前にいた所へ戻す
      WidgetsBinding.instance.addPostFrameCallback((_) { if (n?.context != null) n!.requestFocus(); });
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final c = widget.colors, phone = box.maxWidth / context.textScale < 720;
    final mobile = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
    final keys = MediaQuery.viewInsetsOf(context).bottom; // 画面のキーボードの高さ
    return Km2Theme(colors: c, touch: phone || mobile, phone: phone, child: Builder(builder: (context) => ColoredBox(color: c.field, child: Stack(children: [
      Positioned.fill(child: ExcludeFocus(excluding: widget.dialog != null, child: Padding(padding: EdgeInsets.only(bottom: keys), child: SafeArea(child: FocusScope(autofocus: true, // 開いた直後から Tab キーで動けるようにする
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!phone) Km2TopTabs(title: widget.title, items: widget.tabs, index: widget.index, onChanged: widget.onTab, action: widget.action == null ? null : Km2Button(widget.action!, primary: true, onField: true, onTap: widget.onAction)),
          Expanded(child: ColoredBox(color: c.surface, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!phone) ?widget.strip, Expanded(child: FocusTraversalGroup(child: widget.body(context))), ?widget.panel,
          ]))),
          if (phone && keys == 0) Km2BottomTabs(items: widget.tabs, index: widget.index, onChanged: widget.onTab),
        ])))))),
      if (widget.dialog != null) Positioned.fill(child: SafeArea(top: false, child: widget.dialog!)),
    ]))));
  });
}

/// 画面の題名と、その画面の操作。スマホでは色の面に置く
class Km2PageBar extends StatelessWidget {
  const Km2PageBar(this.title, {super.key, this.note, this.tools = const [], this.action, this.onAction, this.strip});
  final String title;
  final String? note;
  final List<Widget> tools;

  /// スマホのときだけ右端に出す、主な操作
  final String? action;
  final VoidCallback? onAction;

  /// スマホのときだけ題名の下に出す帯
  final Widget? strip;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, phone = context.phone;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Container(
        constraints: const BoxConstraints(minHeight: 56), padding: EdgeInsets.symmetric(horizontal: phone ? 12 : 16, vertical: 6), color: phone ? c.field : null,
        child: Row(children: [
          Expanded(child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Semantics(header: true, child: T(title, 20, bold: true, color: phone ? c.onField : null)), if (note != null) T(note!, 12, color: phone ? c.onField : c.ink2, lines: null), ...tools,
          ])),
          if (phone && action != null) ...[const SizedBox(width: 8), Km2Button(action!, primary: true, onField: true, onTap: onAction)],
        ]),
      ),
      if (phone) ?strip,
    ]);
  }
}
