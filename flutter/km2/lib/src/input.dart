import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'tap.dart';
import 'theme.dart';

/// 1 行の入力欄。名前（label）は必ず見える所に置き、入力しても消えない。
/// ふつうは欄の上、探す欄のように 1 語で足りるときは欄の中の左（inline）
class Km2Input extends StatefulWidget {
  const Km2Input({super.key, required this.label, this.value = '', this.onChanged, this.onSubmitted, this.hint, this.error, this.inline = false, this.autofocus = false, this.keyboard, this.trailing = const [], this.onLeave, this.pull = true});
  final String label, value;
  final ValueChanged<String>? onChanged, onSubmitted;

  /// 書き方の例や条件。欄の下に出す（欄の中には書かない）
  final String? hint;

  /// 何が起きたかと、どうすればよいか
  final String? error;
  final bool inline, autofocus;
  final TextInputType? keyboard;

  /// 欄の中の右に置くボタン
  final List<Widget> trailing;

  /// 欄を離れたとき（Enter・ほかを押した・Tab で移った）。入れた文字を確かめ、書き直すならその文字を返す
  final String? Function(String)? onLeave;

  /// エラーが出たとき、この欄へ選択を戻すか。保存を押したときのエラーでは戻し、欄を離れただけのときは戻さない
  final bool pull;
  @override
  State<Km2Input> createState() => _Km2InputState();
}

class _Km2InputState extends State<Km2Input> implements TextSelectionGestureDetectorBuilderDelegate {
  late final text = TextEditingController(text: widget.value);
  late final FocusNode focus = FocusNode()..addListener(() {
    if (!focus.hasFocus) { if (widget.onLeave?.call(text.text) case final t?) text.text = t; }
    if (mounted) setState(() {});
  });
  late final gestures = TextSelectionGestureDetectorBuilder(delegate: this);
  @override
  final editableTextKey = GlobalKey<EditableTextState>();
  @override
  bool get forcePressEnabled => false;
  @override
  bool get selectionEnabled => true;

  @override
  void initState() {
    super.initState();
    // 名前の変更のように、入っている文字を直す欄は、全部選んだ状態で始める
    if (widget.autofocus) text.selection = TextSelection(baseOffset: 0, extentOffset: text.text.length);
  }

  @override
  void didUpdateWidget(Km2Input old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value && widget.value != text.text) text.text = widget.value;
    if (widget.pull && widget.error != null && old.error == null) focus.requestFocus(); // 直す欄へ戻す
  }

  @override
  void dispose() { text.dispose(); focus.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final c = context.km2, s = context.textScale, bad = widget.error != null, h = context.touch ? 44.0 : 32.0;
    final clear = widget.inline && text.text.isNotEmpty;
    final box = MouseRegion(cursor: SystemMouseCursors.text, child: Container(
      constraints: BoxConstraints(minHeight: h > 20 * s + 10 ? h : 20 * s + 10), padding: EdgeInsets.only(left: 10, right: clear || widget.trailing.isNotEmpty ? 0 : 10),
      foregroundDecoration: BoxDecoration(border: Border.all(color: bad ? c.danger : (focus.hasFocus ? c.accent : c.edge), width: focus.hasFocus || bad ? 2 : 1), borderRadius: const BorderRadius.all(Km2Radius.control)),
      child: Row(children: [
        if (widget.inline) ExcludeSemantics(child: Padding(padding: const EdgeInsets.only(right: 10), child: T(widget.label, 14, color: c.ink2))),
        // 読み上げの名前は入力欄だけに付ける。enabled がないと、ブラウザが欄を無効にして文字が入らない
        Expanded(child: MergeSemantics(child: Semantics(label: [widget.label, ?widget.hint, ?widget.error].join('、'),
          // Web 版の Flutter は、選んでいない欄の値を読み上げに渡さない。説明として足しておく
          hint: kIsWeb && !focus.hasFocus && text.text.isNotEmpty ? 'いまの値は ${text.text}' : null, enabled: true, child: gestures.buildGestureDetector(behavior: HitTestBehavior.translucent, child: EditableText(
          key: editableTextKey, controller: text, focusNode: focus, autofocus: widget.autofocus, style: km2Text(14, c.ink), cursorColor: c.ink, backgroundCursorColor: c.line, selectionColor: c.tintEdge.withValues(alpha: .7),
          rendererIgnoresPointer: true, selectionControls: emptyTextSelectionControls, cursorWidth: 2, textInputAction: TextInputAction.done, keyboardType: widget.keyboard,
          onTapOutside: widget.onLeave == null ? null : (_) => focus.unfocus(),
          onChanged: (v) { setState(() {}); widget.onChanged?.call(v); }, onSubmitted: widget.onSubmitted,
        ))))),
        if (clear) Km2IconButton(Km2Glyph.close, label: '${widget.label}の文字を消す', onTap: () { text.clear(); widget.onChanged?.call(''); focus.requestFocus(); setState(() {}); }),
        ...widget.trailing,
      ]),
    ));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (!widget.inline) Padding(padding: const EdgeInsets.only(bottom: 4), child: ExcludeSemantics(child: T(widget.label, 14, lines: null))),
      box,
      if (bad) Padding(padding: const EdgeInsets.only(top: 4), child: Semantics(liveRegion: true, child: T(widget.error!, 12, color: c.danger, lines: null)))
      else if (widget.hint != null) Padding(padding: const EdgeInsets.only(top: 4), child: ExcludeSemantics(child: T(widget.hint!, 12, color: c.ink2, lines: null))),
    ]);
  }
}
