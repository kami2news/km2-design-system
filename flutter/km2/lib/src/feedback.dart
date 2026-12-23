import 'package:flutter/widgets.dart';
import 'tap.dart';
import 'theme.dart';

/// 操作欄。選んだものの操作・短い入力・終わったことのお知らせを、画面の下の端に出す。
/// 中身を覆わずに押し上げるので、後ろの画面もそのまま使える
class Km2Panel extends StatelessWidget {
  const Km2Panel({super.key, this.message, this.onUndo, this.title, this.note, this.children = const [], this.onClose});

  /// 終わったこと。元に戻せるなら onUndo を付ける。時間では消さない
  final String? message;
  final VoidCallback? onUndo, onClose;
  final String? title, note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.km2, close = onClose == null ? null : Km2IconButton(Km2Glyph.close, label: '閉じる', onTap: onClose), more = title != null || children.isNotEmpty;
    return Actions(actions: {DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) { onClose?.call(); return null; })}, child: Container(
      decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.edge))),
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .5), padding: EdgeInsets.symmetric(horizontal: context.phone ? 12 : 16, vertical: 10),
      child: SingleChildScrollView(child: FocusTraversalGroup(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          if (message != null) Semantics(liveRegion: true, child: _row(context, [T(message!, 14, lines: null), if (onUndo != null) Km2Button('元に戻す', onTap: onUndo)])),
          if (message != null && more) const SizedBox(height: 10),
          if (more && context.phone && title != null) ...[
            _row(context, [T(title!, 14, bold: true, lines: null), if (note != null) T(note!, 14, lines: null)]),
            if (children.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: _row(context, children)),
          ] else if (more) _row(context, [if (title != null) T(title!, 14, bold: true, lines: null), if (note != null) Padding(padding: const EdgeInsets.only(right: 8), child: T(note!, 14, lines: null)), ...children]),
        ])),
        if (close != null) ...[const SizedBox(width: 8), close],
      ]))),
    ));
  }
}

/// 1 行の高さをボタンにそろえて並べる
Widget _row(BuildContext context, List<Widget> children) => ConstrainedBox(
  constraints: BoxConstraints(minHeight: context.touch ? 44 : 32),
  child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 8, children: children)),
);

/// 帯。画面ぜんたいに関わる知らせ（通信なし・失敗）を、メニューのすぐ下に出す
class Km2Strip extends StatelessWidget {
  const Km2Strip({super.key, required this.title, required this.body, this.bad = false, this.actions = const []});
  final String title, body;
  final bool bad;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) {
    final c = context.km2;
    return Semantics(liveRegion: true, container: true, child: Container(
      padding: EdgeInsets.symmetric(horizontal: context.phone ? 12 : 16, vertical: 8), decoration: BoxDecoration(color: c.sunken, border: Border(bottom: BorderSide(color: bad ? c.danger : c.edge, width: bad ? 2 : 1))),
      child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, runSpacing: 8, children: [T(title, 14, bold: true, lines: null, color: bad ? c.danger : null), T(body, 14, lines: null), ...actions]),
    ));
  }
}

/// 中身がないとき。中身が入るはずの場所に、左寄せで、何がないかと次にできることを書く
class Km2Empty extends StatelessWidget {
  const Km2Empty({super.key, required this.title, required this.body, this.actions = const []});
  final String title, body;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
    T(title, 14, bold: true, lines: null), const SizedBox(height: 2), T(body, 14, lines: null),
    if (actions.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Wrap(spacing: 8, runSpacing: 8, children: actions)),
  ]);
}

/// 10 秒以上かかる処理。何をしているか・工程・残り時間を出し、止められるようにする
class Km2Progress extends StatelessWidget {
  const Km2Progress({super.key, required this.title, required this.steps, required this.step, required this.value, required this.left, this.stopLabel, this.onStop});
  final String title;
  final List<String> steps;
  final int step;
  final double value;

  /// 残りの見込み（秒）
  final int left;
  final String? stopLabel;
  final VoidCallback? onStop;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, rest = left <= 1 ? 'まもなく終わります' : '残り 約 $left\u00A0秒';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Semantics(liveRegion: true, label: '$title。${steps[step]}（${step + 1} / ${steps.length}）', excludeSemantics: true, child: T(title, 14, bold: true, lines: null)),
      const SizedBox(height: 6),
      ExcludeSemantics(child: SizedBox(height: 12 * s, child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: const BorderRadius.all(Km2Radius.item), border: Border.all(color: c.edge)),
        child: ClipRRect(borderRadius: const BorderRadius.all(Km2Radius.item), child: Padding(padding: const EdgeInsets.all(1), child: Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: value.clamp(0, 1), child: ColoredBox(color: c.accent, child: const SizedBox.expand()))))),
      ))),
      const SizedBox(height: 6),
      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 16, runSpacing: 6, children: [
        ExcludeSemantics(child: Wrap(spacing: 12, runSpacing: 2, children: [for (var i = 0; i < steps.length; i++) T('${i + 1}. ${steps[i]}', 12, bold: i == step, color: i == step ? c.ink : c.ink2)])),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, runSpacing: 6, children: [T(rest, 12, lines: null), if (onStop != null) Km2Button(stopLabel ?? '止める', onTap: onStop)]),
      ]),
    ]);
  }
}

/// 確認の画面。元に戻せない操作のときだけ使う。
/// 影は使わず、後ろを暗くして、アプリの色の帯を付けた小さな作業面として出す
class Km2Dialog extends StatelessWidget {
  const Km2Dialog({super.key, required this.title, required this.body, required this.action, required this.onAction, required this.onCancel, this.danger = true});
  final String title, body, action;
  final VoidCallback onAction, onCancel;
  final bool danger;
  @override
  Widget build(BuildContext context) {
    final c = context.km2, phone = context.phone, s = context.textScale;
    final r = phone ? const BorderRadius.vertical(top: Km2Radius.tab) : const BorderRadius.all(Km2Radius.tab);
    return BlockSemantics(child: Actions(actions: {DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) { onCancel(); return null; })}, child: FocusScope(autofocus: true, child: Stack(children: [
      Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTap: onCancel, child: const ColoredBox(color: Color(0x99000000)))),
      Align(alignment: phone ? Alignment.bottomCenter : Alignment.center, child: Semantics(scopesRoute: true, namesRoute: true, explicitChildNodes: true, label: title, child: Container(
        width: phone ? double.infinity : 440 * s, margin: phone ? const EdgeInsets.only(top: 24) : const EdgeInsets.all(24), clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: c.surface, borderRadius: r), foregroundDecoration: c.dark ? BoxDecoration(borderRadius: r, border: Border.all(color: c.line)) : null,
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(color: c.field, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), child: Semantics(header: true, child: T(title, 14, bold: true, lines: null, color: c.onField))),
          Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 16), child: T(body, 14, lines: null)),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: [
            Km2Button('キャンセル', onTap: onCancel, autofocus: true), Km2Button(action, primary: true, danger: danger, onTap: onAction),
          ])),
        ])),
      ))),
    ]))));
  }
}
