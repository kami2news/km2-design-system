import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'package:km2_demo/common.dart';
import 'package:km2_demo/form.dart';
import 'package:km2_demo/mail.dart';
import 'package:km2_demo/pan.dart';
import 'package:km2_demo/shop.dart';
import 'kit.dart';

/// 実際に押して・書いて、KM2 の約束どおりに動くか
const pc = Size(1280, 800), sp = Size(390, 844);
Finder tap(String label) => find.byWidgetPredicate((w) => w is Km2Tap && w.label == label);
Finder tapHas(String label) => find.byWidgetPredicate((w) => w is Km2Tap && w.label.contains(label));
Future<void> rest(WidgetTester t) async { for (var i = 0; i < 4; i++) { await t.pump(const Duration(milliseconds: 160)); } }
Future<void> press(WidgetTester t, Finder f) async { await t.tap(f.first, warnIfMissed: true); await rest(t); }
Future<void> chord(WidgetTester t, LogicalKeyboardKey k, {bool ctrl = false}) async { if (ctrl) await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft); await t.sendKeyEvent(k); if (ctrl) await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft); await rest(t); }
String status(Km2Core c) => c.screen.now(c.shown, c.arg).name;
int solid(WidgetTester t) => t.widgetList<Km2Button>(find.byType(Km2Button)).where((b) => b.go && b.onTap != null).length;
void main() {
  setUpAll(fonts);
  testWidgets('会計: 押すと足せて、戻せて、会計したら代わりを出す', (t) async {
    final c = await open(t, 'pan', pc) as Km2Core<Shop>;
    await press(t, tapHas('食パン、'));
    expect(status(c), '合計 1,220 円');
    expect(c.here.said, '食パンを 1 つにした');
    await press(t, tapHas('食パン、'));
    expect(c.now.n['shoku'], 2);
    await press(t, tap('戻す'));
    expect(c.now.n['shoku'], null, reason: '続けて押した分は、1 回で戻る');
    await press(t, tap('やり直す'));
    expect(c.now.n['shoku'], 2);
    await press(t, tap('会計する'));
    expect(c.now.sales.length, 24);
    expect(status(c), '合計 0 円');
    await press(t, tap('戻す'));
    expect(c.open, '*wall');
    expect(find.textContaining('会計は戻せません'), findsOneWidget);
    await press(t, tap('24 番の会計を取り消す'));
    expect(c.ask, isNotNull);
    expect(solid(t), 0, reason: '戻せないことの確かめでは、紺は出さない');
    await press(t, tap('1,540 円を返す'));
    expect(c.now.sales.first.off, true);
  });
  testWidgets('会計: 内訳の − で減らせて、お預かりを変えるとおつりが変わる', (t) async {
    final c = await open(t, 'pan', pc) as Km2Core<Shop>;
    await press(t, tap('クロワッサンの数を減らす'));
    expect(c.now.n['kuro'], null);
    await press(t, tap('2,000'));
    expect(c.now.cash, 2000);
    expect(find.text('1,340 円'), findsOneWidget);
  });
  testWidgets('重ねると先に見せて、離すと元に戻る', (t) async {
    final c = await open(t, 'pan', pc) as Km2Core<Shop>;
    final m = await t.createGesture(kind: PointerDeviceKind.mouse);
    await m.addPointer(location: Offset.zero);
    await m.moveTo(t.getCenter(tap('5,000').first));
    await rest(t);
    expect(c.pv, isNotNull);
    expect(c.now.cash, 1000);
    expect(find.text('4,100 円'), findsOneWidget);
    expect(find.text('試し見'), findsOneWidget);
    await m.moveTo(const Offset(700, 700));
    await rest(t);
    expect(c.pv, null);
    await m.removePointer();
  });
  testWidgets('メール: 開いても一覧は動かず、もう一度押すと次へ', (t) async {
    final c = await open(t, 'mail', pc) as Km2Core<Box>;
    final row = tapHas('森、');
    final y = t.getCenter(row.first);
    await press(t, row);
    expect(c.arg, 'm6');
    expect(c.two, true);
    final r = t.getRect(tapHas('森、').first);
    expect(r.top <= y.dy && r.bottom >= y.dy, true, reason: '押した行が、押した所の下に残る（$r、$y）');
    for (final id in ['m7', 'm8', 'm9', 'm10']) {
      await t.tapAt(Offset(r.center.dx, y.dy));
      await rest(t);
      expect(c.arg, id);
    }
    await press(t, tapHas('閉じて、'));
    expect(c.path, isEmpty);
  });
  testWidgets('メール: 続けて 2 回押しても、1 通だけ開く', (t) async {
    final c = await open(t, 'mail', pc);
    final y = t.getCenter(tapHas('丸川図書室、').first);
    await t.tapAt(y);
    await t.pump(const Duration(milliseconds: 60));
    await t.pump(const Duration(milliseconds: 60));
    await t.tapAt(y);
    await rest(t);
    expect(c.arg, 'm1');
  });
  testWidgets('メール: 返事を書いて送る。待つあいだはやめられる', (t) async {
    final c = await open(t, 'mail', pc, core: mail(pace: .1)) as Km2Core<Box>;
    await press(t, tap('石井さんに返事を書く'));
    expect(c.arg, 'm4');
    expect(c.fields['pen']!.hasFocus, true);
    expect(solid(t), 0);
    await t.enterText(find.byType(EditableText), 'あとで教えます');
    await rest(t);
    final field = t.state(find.byType(EditableText));
    await t.enterText(find.byType(EditableText), 'あとで教えます。');
    await rest(t);
    expect(identical(field, t.state(find.byType(EditableText))), true, reason: '書いている途中で、欄を作り直さない');
    await t.enterText(find.byType(EditableText), 'あとで教えます');
    await rest(t);
    expect(solid(t), 1);
    expect(tap('送る'), findsOneWidget);
    await t.tap(tap('送る'));
    await t.pump(const Duration(milliseconds: 10));
    expect(tap('やめて直す'), findsOneWidget);
    await t.tap(tap('やめて直す'));
    await rest(t);
    expect(find.text('あとで教えます'), findsOneWidget, reason: 'やめたら、書いたものが残る');
    await t.tap(tap('送る'));
    await t.pump(const Duration(milliseconds: 10));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(seconds: 1));
    await rest(t);
    expect(c.now.of('m4').re?.$1, 'あとで教えます');
    expect(c.here.wall, isNotNull);
    expect(find.text('あなたの返事'), findsOneWidget);
  });
  testWidgets('メール: 書きかけは、ほかを見ても残る', (t) async {
    final c = await open(t, 'mail', pc);
    c.enter('read', 'm0');
    await rest(t);
    await t.enterText(find.byType(EditableText), '書きかけ');
    c.visit('late');
    await rest(t);
    c.visit('in');
    c.enter('read', 'm0');
    await rest(t);
    expect(find.text('書きかけ'), findsOneWidget);
  });
  testWidgets('メール: 出ていく操作は、薄く見せて残す', (t) async {
    final c = await open(t, 'mail', pc);
    c.enter('read', 'm0');
    await rest(t);
    final m = await t.createGesture(kind: PointerDeviceKind.mouse);
    await m.addPointer(location: Offset.zero);
    await m.moveTo(t.getCenter(tap('しまう').first));
    await t.pump(const Duration(milliseconds: 400));
    await rest(t);
    expect(c.leaving, true);
    expect(find.text('ここから出ます'), findsOneWidget);
    expect(find.textContaining('部屋割りの案を作りました'), findsWidgets);
    await m.removePointer();
    await press(t, tap('しまう'));
    expect(c.path, isEmpty);
    expect(c.canUndo, true);
  });
  testWidgets('メール: 絞る・選ぶ・まとめてしまう・1 回で戻す', (t) async {
    final c = await open(t, 'mail', pc) as Km2Core<Box>;
    await press(t, tap('お知らせ'));
    expect(status(c), '3 通に絞りました');
    expect(c.canUndo, false, reason: '絞るのは、記録しない');
    await press(t, tap('絞りをやめる'));
    await press(t, tap('原を選ぶ'));
    await press(t, tap('北川を選ぶ'));
    expect(c.many!.length, 2);
    expect(solid(t), 1);
    await press(t, tap('しまう'));
    expect(c.now.m.where((m) => m.box == 'done').length, 2);
    await press(t, tap('戻す'));
    expect(c.now.m.where((m) => m.box == 'done').length, 0);
  });
  testWidgets('メール: 外から届いたものは、戻しても消えない', (t) async {
    final c = await open(t, 'mail', pc) as Km2Core<Box>;
    c.enter('read', 'm1');
    await rest(t);
    await press(t, tap('しまう'));
    come(c);
    await rest(t);
    await press(t, tap('戻す'));
    expect(c.now.m.first.id, 'n1');
    expect(c.now.of('m1').box, 'in');
  });
  testWidgets('メール: 11 月のメールを読む', (t) async {
    final c = await open(t, 'mail', pc) as Km2Core<Box>;
    await t.scrollUntilVisible(tap('11 月のメールを読む'), 300, scrollable: find.byType(Scrollable).last);
    await t.tap(tap('11 月のメールを読む'));
    await t.pump(const Duration(seconds: 1));
    await rest(t);
    expect(c.now.m.length, 18);
    expect(tap('11 月のメールを読む'), findsNothing);
  });
  testWidgets('キー: Ctrl+Enter・Ctrl+Z・/・矢印・Esc', (t) async {
    final c = await open(t, 'pan', pc) as Km2Core<Shop>;
    await chord(t, LogicalKeyboardKey.enter, ctrl: true);
    expect(c.now.sales.length, 24);
    await chord(t, LogicalKeyboardKey.slash);
    expect(c.open, '*find');
    await t.enterText(find.byType(EditableText), 'めろん');
    await rest(t);
    expect(tapHas('メロンパン、'), findsWidgets);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await rest(t);
    await chord(t, LogicalKeyboardKey.escape);
    expect(c.open, null);
    final m = await open(t, 'mail', pc);
    m.enter('read', 'm0');
    await rest(t);
    await press(t, tapHas('原、'));
    expect(m.arg, 'm1');
    await chord(t, LogicalKeyboardKey.arrowDown);
    expect(m.arg, 'm2');
    await chord(t, LogicalKeyboardKey.arrowUp);
    expect(m.arg, 'm1');
    await chord(t, LogicalKeyboardKey.escape);
    expect(m.path, isEmpty);
  });
  testWidgets('キーボードだけで、手元を開いて直して閉じる', (t) async {
    final c = await open(t, 'shop', pc) as Km2Core<Cart>;
    final n = Focus.of(t.element(find.descendant(of: tapHas('格子・土'), matching: find.byType(CustomPaint)).first));
    n.requestFocus();
    await rest(t);
    await chord(t, LogicalKeyboardKey.enter);
    expect(c.sel, 'f3');
    final l = t.widgetList<Semantics>(find.byType(Semantics)).where((s) => s.properties.focused ?? false).map((s) => s.properties.label).toList();
    expect(l, isNot(contains('格子・土')), reason: '$l');
    await chord(t, LogicalKeyboardKey.escape);
    expect(c.sel, null);
    expect(n.hasFocus, true, reason: '閉じたら、元の所に戻る');
  });
  testWidgets('布の店: 手元で長さを決め、かごで直し、確かめてから払う', (t) async {
    final c = await open(t, 'shop', pc) as Km2Core<Cart>;
    await press(t, tapHas('格子・土'));
    final card = find.bySemanticsLabel('手元');
    expect(card, findsWidgets);
    await press(t, tap('長さを増やす'));
    await press(t, tap('長さを増やす'));
    expect(c.now.n['f3'], 1);
    expect(c.sel, 'f3', reason: '直しても、手元は閉じない');
    await press(t, tap('閉じる'));
    await press(t, tap('かごを見る'));
    expect(c.view, 'cart');
    await press(t, tap('店で受け取る'));
    await press(t, tap('注文する'));
    expect(c.ask, isNotNull);
    await t.tap(tap('6,020 円を払う'));
    await t.pump(const Duration(seconds: 1));
    await rest(t);
    expect(c.now.no, 1041);
    expect(find.text('注文を受け付けました'), findsOneWidget);
  });
  testWidgets('手元は、触ったものを隠さない', (t) async {
    for (final size in const [Size(1280, 800), Size(1024, 700), Size(1600, 900), Size(390, 844)]) {
      final c = await open(t, 'shop', size, core: shop(pace: 0));
      for (final id in ['f0', 'f1', 'f2', 'f3', 'f5', 'f7']) {
        c.pick(null);
        await rest(t);
        c.main.jumpTo(0);
        await rest(t);
        c.pick(id);
        await rest(t);
        final a = t.getRect(find.byKey(ValueKey(id)).first), b = t.getRect(find.bySemanticsLabel('手元').first), o = a.intersect(b.inflate(8));
        expect(o.width <= 0 || o.height <= 0, true, reason: '$size $id $a $b');
      }
      await t.pumpWidget(const SizedBox());
    }
  });
  testWidgets('申し込み: 書いている間も数が変わり、足りない欄へ移れる', (t) async {
    final c = await open(t, 'form', pc) as Km2Core<Entry>;
    expect(status(c), 'あと 2 つで出せます');
    await press(t, tap('名前を書く'));
    expect(c.fields['ask|name']!.hasFocus, true);
    await t.enterText(find.byType(EditableText).first, '神田');
    await rest(t);
    expect(status(c), 'あと 1 つで出せます');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await rest(t);
    expect(c.now.v['name'], '神田');
    await press(t, tap('1/16（土）'));
    expect(c.here.said, '行く日を 1/16（土）にした');
    expect(status(c), '出せます');
    expect(solid(t), 1);
    expect(tap('この内容で出す'), findsOneWidget);
  });
  testWidgets('申し込み: 読めない言葉は、残したまま理由を出す', (t) async {
    final c = await open(t, 'form', pc) as Km2Core<Entry>;
    await t.enterText(find.byType(EditableText).first, 'あ' * 21);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await rest(t);
    expect(find.textContaining('20 字までです'), findsOneWidget);
    expect(find.text('あ' * 21), findsOneWidget);
    expect(c.now.v['name'], null);
  });
  testWidgets('切れている: 理由と、残っているものを言い、もう一度できる', (t) async {
    final c = await open(t, 'shop', pc) as Km2Core<Cart>;
    c.visit('cart');
    net = Km2Net.off;
    c.setNet(Km2Net.off);
    await rest(t);
    expect(find.textContaining('つながっていません'), findsOneWidget);
    await press(t, tap('注文する'));
    await t.tap(tap('2,820 円を払う'));
    await t.pump(const Duration(seconds: 2));
    await rest(t);
    expect(find.text('注文は、まだ終わっていません'), findsWidgets);
    expect(find.byWidgetPredicate((w) => w is Km2Phrase && w.text.contains('お金は払われていません')), findsOneWidget);
    expect(c.now.list.length, 1);
    net = Km2Net.ok;
    c.setNet(Km2Net.ok);
    await rest(t);
    await t.tap(tapHas('もう一度').first);
    await t.pump(const Duration(seconds: 1));
    await rest(t);
    expect(c.now.no, 1041);
  });
  testWidgets('スマホ: 押す所は 44 以上、次に押す所は下に固定', (t) async {
    for (final a in makers.keys) {
      final c = await open(t, a, sp);
      await rest(t);
      for (final w in find.byType(Km2Tap).evaluate()) {
        final r = t.getRect(find.byWidget(w.widget)), l = (w.widget as Km2Tap).label;
        if ((w.widget as Km2Tap).onTap == null) continue;
        expect(r.height >= 43.9, true, reason: '$a $l ${r.size}');
        expect(r.width >= 39.9, true, reason: '$a $l ${r.size}');
      }
      final go = t.widgetList<Km2Button>(find.byType(Km2Button)).where((b) => b.go).toList();
      expect(go.length, 1);
      expect(t.getRect(find.byWidget(go.first)).bottom > 700, true);
      c.visit(c.screens.first.id);
      await t.pumpWidget(const SizedBox());
    }
  });
  testWidgets('スマホ: 開いて、戻る', (t) async {
    final c = await open(t, 'mail', sp) as Km2Core<Box>;
    c.main.jumpTo(200);
    await rest(t);
    await press(t, tapHas('森、'));
    expect(c.arg, 'm6');
    expect(c.two, false);
    await press(t, tap('とどいたに戻る'));
    expect(c.path, isEmpty);
    expect(c.main.offset, 200);
  });
  testWidgets('紺で塗るのは、どの画面でも 1 つまで', (t) async {
    for (final size in const [pc, sp]) {
      for (final a in makers.keys) {
        final c = await open(t, a, size);
        for (final v in c.screens.map((x) => x.id)) { c.visit(v); await rest(t); expect(solid(t) <= 1, true, reason: '$a $v'); }
        await t.pumpWidget(const SizedBox());
      }
    }
  });
  testWidgets('読み上げ: まだ見ていない・いまの行・試せない操作', (t) async {
    final h = t.ensureSemantics();
    final c = await open(t, 'mail', pc);
    expect(find.bySemanticsLabel(RegExp('^まだ見ていない、原')), findsOneWidget);
    c.enter('read', 'm0');
    await rest(t);
    expect(find.bySemanticsLabel(RegExp('もう一度押すと次へ')), findsOneWidget);
    expect(find.bySemanticsLabel('もとの一覧'), findsWidgets);
    h.dispose();
  });
}
