import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'look.dart';

/// 書く欄。Enter か、ほかへ移ると決まる。読めなかったときは、書いたものを残して、すぐ下に理由を出す
class Km2Field extends StatefulWidget {
  const Km2Field({super.key, required this.label, required this.value, this.onChanged, this.onDone, this.onEnter, this.hint, this.error, this.node, this.autofocus = false, this.secret = false, this.number = false, this.lines = 1, this.width, this.height, this.bold = false, this.mark = false, this.icon});
  final String label, value;
  final ValueChanged<String>? onChanged;

  /// 欄を離れたとき・Enter のとき。読めなければ false
  final bool Function(String t)? onDone;

  /// Enter で送る（書く所）
  final ValueChanged<String>? onEnter;
  final String? hint, error;
  final FocusNode? node;
  final bool autofocus, secret, number, bold;

  /// 次に書く欄として、太い枠で示す
  final bool mark;
  final int lines;
  final double? width, height;
  final Widget? icon;
  @override
  State<Km2Field> createState() => _Km2FieldState();
}

class _Km2FieldState extends State<Km2Field> implements TextSelectionGestureDetectorBuilderDelegate {
  late final text = TextEditingController(text: widget.value);
  FocusNode? _own;
  FocusNode get node => widget.node ?? (_own ??= FocusNode());
  late final gestures = TextSelectionGestureDetectorBuilder(delegate: this);
  bool typed = false;
  @override
  final editableTextKey = GlobalKey<EditableTextState>();
  @override
  bool get forcePressEnabled => false;
  @override
  bool get selectionEnabled => true;
  @override
  void initState() {
    super.initState();
    node.addListener(_moved);
    if (widget.autofocus) text.selection = TextSelection(baseOffset: 0, extentOffset: text.text.length);
  }

  void _moved() { if (!node.hasFocus) _done(); if (mounted) setState(() {}); }
  bool _done() { if (!typed) return true; typed = false; return widget.onDone?.call(text.text) ?? true; }
  @override
  void didUpdateWidget(Km2Field o) {
    super.didUpdateWidget(o);
    if (o.node != widget.node) { (o.node ?? _own)?.removeListener(_moved); node.addListener(_moved); }
    if (!typed && widget.error == null && widget.value != text.text) text.text = widget.value;
  }

  @override
  void dispose() { node.removeListener(_moved); text.dispose(); _own?.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final k = context.km2, c = k.c, bad = widget.error != null, focus = node.hasFocus, st = k.text(1, b: widget.bold);
    final h = widget.height ?? k.h, edge = bad ? c.redText : (focus ? c.ink : (widget.mark ? c.acc : c.ln)), thick = bad || focus || widget.mark;
    final box = MouseRegion(cursor: SystemMouseCursors.text, child: Container(
      width: widget.width, constraints: BoxConstraints(minHeight: h), padding: EdgeInsets.symmetric(horizontal: 12, vertical: widget.lines == 1 ? 0 : 6), alignment: widget.lines == 1 ? Alignment.centerLeft : null,
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(4)), foregroundDecoration: BoxDecoration(border: Border.all(color: edge, width: thick ? 2 : 1), borderRadius: BorderRadius.circular(4)),
      child: Row(children: [
        if (widget.icon != null) Padding(padding: const EdgeInsets.only(right: 10), child: widget.icon),
        Expanded(child: Stack(alignment: Alignment.centerLeft, children: [
          if (text.text.isEmpty && widget.hint != null) ExcludeSemantics(child: IgnorePointer(child: T(widget.hint!, color: c.ink2))),
          // 読み上げの名前は欄だけに付ける。enabled がないと、ブラウザが欄を無効にして文字が入らない
          MergeSemantics(child: Semantics(label: [widget.label, ?widget.error].join('、'), enabled: true, hint: kIsWeb && !focus && text.text.isNotEmpty && !widget.secret ? 'いまの値は ${text.text}' : null,
            child: gestures.buildGestureDetector(behavior: HitTestBehavior.translucent, child: EditableText(
              key: editableTextKey, controller: text, focusNode: node, autofocus: widget.autofocus, style: st, cursorColor: c.ink, backgroundCursorColor: c.line, selectionColor: c.mid.withValues(alpha: .4), rendererIgnoresPointer: true, selectionControls: emptyTextSelectionControls, cursorWidth: 2,
              obscureText: widget.secret, keyboardType: widget.number ? TextInputType.number : (widget.lines == 1 ? TextInputType.text : TextInputType.multiline), minLines: 1, maxLines: widget.lines, textInputAction: widget.lines == 1 ? TextInputAction.done : TextInputAction.newline,
              onChanged: (v) { typed = true; setState(() {}); widget.onChanged?.call(v); }, onTapOutside: (_) {},
              onSubmitted: (v) { if (widget.onEnter != null) { if (widget.lines == 1) widget.onEnter!(v); } else if (_done()) { node.unfocus(); } })))),
        ])),
      ])));
    final field = widget.onEnter == null || widget.lines == 1 ? box : Focus(canRequestFocus: false, skipTraversal: true, onKeyEvent: (_, e) {
      if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.enter && !HardwareKeyboard.instance.isShiftPressed && !k.touch && !text.value.composing.isValid) { widget.onEnter!(text.text); return KeyEventResult.handled; }
      return KeyEventResult.ignored;
    }, child: box);
    if (!bad) return field;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [field, Padding(padding: const EdgeInsets.only(top: 4), child: Semantics(liveRegion: true, child: T(widget.error!, em: .875, b: true, color: c.redText, lines: null)))]);
  }
}
