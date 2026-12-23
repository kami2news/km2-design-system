// 実際に使う流れ: 移動・予定をずらす・元に戻す・空きに入れる・キーボード
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'package:km2_demo/main.dart';
import 'package:km2_demo/scenes.dart';

void main() {
  setUpAll(() async {
    final l = FontLoader('packages/km2/KM2Gothic');
    for (final w in ['Regular', 'Bold']) { l.addFont(rootBundle.load('packages/km2/fonts/KM2Gothic-$w.ttf')); }
    await l.load();
  });
  Future<void> open(WidgetTester t, Size size, DemoApp app) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(app);
    await t.pumpAndSettle();
  }
  Finder tap(String label) => find.byWidgetPredicate((w) => w is Km2Tap && w.label.startsWith(label));

  Finder input(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is Km2Input && w.label == label), matching: find.byType(EditableText));
  Future<void> press(WidgetTester t, String label) async { await t.ensureVisible(tap(label).last); await t.pumpAndSettle(); await t.tap(tap(label).last); await t.pumpAndSettle(); }

  test('時刻の読み取り', () {
    for (final (s, v) in [('13:30', 13.5), ('1330', 13.5), ('930', 9.5), ('9', 9.0), ('１３：３０', 13.5), ('13時半', 13.5), ('9時', 9.0), ('9時5分', 9 + 5 / 60), ('24:00', 24.0), ('0:00', 0.0)]) { expect(km2ParseTime(s), v, reason: s); }
    for (final s in ['', 'あ', '25', '1360', '24:30', '13:300', '-3']) { expect(km2ParseTime(s), isNull, reason: s); }
  });
  test('メニューの分け方: いまの画面はいつも見える', () {
    for (var n = 1; n <= 9; n++) { for (var i = 0; i < n; i++) {
      final r = km2SplitTabs(n, i, 5);
      expect(r.shown, contains(i)); expect({...r.shown, ...r.rest}.length, n); expect(r.shown.length + (r.rest.isEmpty ? 0 : 1), lessThanOrEqualTo(5));
    } }
  });
  test('塗りの上の文字は、どれもコントラスト 4.5 以上・となりの段と明るさが違う', () {
    double k(Color a, Color b) { final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05; return x > y ? x / y : y / x; }
    for (final h in Km2Hue.values) { for (final s in Km2Strength.values) { for (final c in [Km2Colors.light(h, s), Km2Colors.night(h, s)]) {
      for (final f in Km2Fill.values) { expect(k(c.paint(f).face, c.paint(f).text), greaterThanOrEqualTo(4.5), reason: '${h.label} $f ${c.dark}'); }
      final l = [for (final f in Km2Fill.values) c.paint(f).face.computeLuminance() + .05]..sort();
      for (var i = 1; i < l.length; i++) { expect(l[i] / l[i - 1], greaterThan(1.15), reason: '${h.label} ${c.dark} $i'); }
    } } }
  });

  for (final size in const [Size(320, 720), Size(1280, 800)]) {
    final n = size.width.toInt();
    testWidgets('予定をずらして元に戻す $n', (t) async {
      await open(t, size, const DemoApp(dark: false, scale: 1));
      double from13(String x) => t.getTopLeft(tap(x).first).dy - t.getTopLeft(tap('13:00').first).dy; // スクロールしても変わらない、軸の上の距離
      final before = from13('17:30');
      await t.ensureVisible(tap('17:30')); await t.pumpAndSettle();
      await t.tap(tap('17:30')); await t.pumpAndSettle();
      await t.tap(tap('＋30')); await t.pumpAndSettle();
      expect(from13('18:00 から 22:00'), greaterThan(before));
      expect(find.textContaining('18:00〜22:00 に移しました'), findsOneWidget);
      await t.tap(tap('元に戻す')); await t.pumpAndSettle();
      expect(tap('17:30 から 21:30'), findsOneWidget);
      await t.tap(tap('削除')); await t.pumpAndSettle();
      expect(tap('17:30'), findsNothing);
      await t.tap(tap('元に戻す')); await t.pumpAndSettle();
      expect(tap('17:30'), findsOneWidget);
    });
    testWidgets('空きに予定を入れる $n', (t) async {
      await open(t, size, const DemoApp(dark: false, scale: 1));
      // 今日の列の 15:00 の少し下（統計演習 13:00〜14:30 のすぐ後）を押す
      await t.ensureVisible(tap('13:00 から 14:30、統計演習')); await t.pumpAndSettle();
      final a = t.getRect(tap('13:00 から 14:30、統計演習').first), h = a.height / 1.5;
      await t.tapAt(Offset(a.center.dx, a.top + h * 2.1)); await t.pumpAndSettle();
      // 入力の画面が開き、予定表に入れた姿が出る（スマホは全画面なので後ろにある）
      expect(tap('15:00 から 16:00、新しい予定'), findsOneWidget);
      expect(find.byType(Km2Side), findsOneWidget);
      await press(t, '追加');
      expect(find.text('題名を入れてください。'), findsOneWidget);
      await t.enterText(input('題名'), '図書館で自習'); await t.pumpAndSettle();
      expect(find.text('題名を入れてください。'), findsNothing);
      await press(t, '場所、なし'); await press(t, '図書館');
      await press(t, 'バイト');
      await press(t, '追加');
      expect(find.byType(Km2Side), findsNothing);
      expect(tap('15:00 から 16:00、図書館で自習、バイト、図書館'), findsOneWidget);
      await press(t, '元に戻す');
      expect(tap('15:00 から 16:00'), findsNothing);
    });
    testWidgets('時刻は数字で打てて、始まりを動かすと長さが保たれる $n', (t) async {
      await open(t, size, const DemoApp(dark: false, scale: 1));
      await press(t, n == 320 ? '追加' : '予定を追加');
      expect(tap('14:30 から 15:30、新しい予定'), findsOneWidget); // いまより後の、最初の空き
      Future<void> type(String label, String text) async { await t.enterText(input(label), text); await t.testTextInput.receiveAction(TextInputAction.done); await t.pumpAndSettle(); }
      await type('始まり', '1815');
      expect(find.text('19:15'), findsOneWidget);
      expect(find.textContaining('「アルバイト」（17:30〜21:30）と重なります'), findsOneWidget);
      await type('終わり', 'あ');
      expect(find.textContaining('時刻を読めません'), findsOneWidget);
      await t.enterText(input('題名'), '面談'); await press(t, '追加');
      expect(find.byType(Km2Side), findsOneWidget); // 読めないままでは保存しない
      await type('終わり', '18時');
      expect(find.textContaining('始まりより後の時刻'), findsOneWidget);
      await press(t, '追加'); expect(find.byType(Km2Side), findsOneWidget);
      await press(t, '終わりを遅らせる'); // 18:15 はまだ同じ時刻
      await press(t, '終わりを遅らせる');
      expect(find.text('長さ 15\u00A0分'), findsOneWidget);
      await press(t, '追加');
      expect(find.textContaining('18:15〜18:30 に「面談」を入れました'), findsOneWidget);
    });
    testWidgets('日付を選ぶと、予定表もその日へ動く $n', (t) async {
      await open(t, size, const DemoApp(dark: false, scale: 1));
      await press(t, n == 320 ? '追加' : '予定を追加');
      await press(t, '日付、12月2日（水）、今日');
      await press(t, '次の月'); // 選べる範囲の終わりは 12/20
      expect(find.text('2026年12月'), findsOneWidget);
      await press(t, '12月15日（火）');
      expect(tap('日付、12月15日（火）'), findsOneWidget);
      expect(tap('13 日後、14:30 から 15:30、新しい予定'), findsOneWidget);
    });
    testWidgets('書きかけを閉じても元に戻せる・予定を編集できる $n', (t) async {
      await open(t, size, const DemoApp(dark: false, scale: 1));
      await press(t, n == 320 ? '追加' : '予定を追加');
      await t.enterText(input('題名'), '書きかけ'); await t.pumpAndSettle();
      await press(t, 'キャンセル');
      expect(find.textContaining('予定は変わっていません'), findsOneWidget);
      await press(t, '元に戻す');
      expect(find.text('書きかけ'), findsWidgets);
      await t.binding.handlePopRoute(); await t.pumpAndSettle(); // 端末の「戻る」でも閉じる
      expect(find.byType(Km2Side), findsNothing);
      await press(t, '閉じる');
      await press(t, '13:00 から 14:30、統計演習'); await press(t, '編集');
      await t.enterText(input('題名'), '統計演習（補講）'); await press(t, '保存');
      expect(tap('13:00 から 14:30、統計演習（補講）'), findsOneWidget);
    });
    testWidgets('メニューが 8 つあるとき、「ほか」から移れる $n', (t) async {
      await open(t, n == 320 ? size : const Size(760, 700), const DemoApp(dark: false, scale: 1, many: true));
      expect(tap('連絡先'), findsNothing);
      await press(t, 'ほか'); await press(t, '連絡先');
      expect(find.textContaining('「連絡先」はこの試作にはありません'), findsOneWidget);
      expect(t.widget<Km2Tap>(tap('連絡先')).selected, isTrue); // いまの画面は、見える側に出てくる
      await t.binding.handlePopRoute(); await t.pumpAndSettle();
      expect(find.byType(Km2WeekGrid), findsOneWidget);
    });
    testWidgets('前後へ動かして今日に戻る $n', (t) async {
      await open(t, size, const DemoApp(dark: false, scale: 1));
      expect(tap('今日'), findsNothing);
      await t.tap(tap('次の')); await t.pumpAndSettle();
      expect(tap('13:00 から 14:30、統計演習'), findsNothing);
      await t.tap(tap('今日')); await t.pumpAndSettle();
      expect(tap('13:00 から 14:30、統計演習'), findsOneWidget);
    });
    testWidgets('締め切りを済みにすると数が減る $n', (t) async {
      await open(t, size, const DemoApp(dark: false, scale: 1));
      expect(tap('締め切り、6 件'), findsOneWidget);
      await t.tap(tap('締め切り、12/3（木） 17:00').first); await t.pumpAndSettle();
      expect(tap('締め切り、5 件'), findsOneWidget);
      await t.tap(tap('締め切り、5 件')); await t.pumpAndSettle();
      await t.tap(tap('統計演習 レポート 3')); await t.pumpAndSettle();
      expect(tap('締め切り、6 件'), findsOneWidget);
    });
    testWidgets('重なりすぎた予定は一覧から選べる $n', (t) async {
      await open(t, size, DemoApp(scene: Scene.overlap, dark: false, scale: n == 320 ? 2 : 1));
      if (n != 320) return;
      await t.ensureVisible(tap('ほか').first); await t.pumpAndSettle();
      await t.tap(tap('ほか').first); await t.pumpAndSettle();
      await t.ensureVisible(tap('14:00〜14:30')); await t.pumpAndSettle();
      await t.tap(tap('14:00〜14:30')); await t.pumpAndSettle();
      expect(find.textContaining('図書館の返却'), findsWidgets);
    });
  }

  for (final size in const [Size(320, 640), Size(375, 667), Size(1280, 600)]) {
    testWidgets('選んだ予定は操作欄に隠れない ${size.width.toInt()}', (t) async {
      await open(t, size, const DemoApp(dark: false, scale: 1));
      // 自動でスクロールする ensureVisible は使わない（隠れても気づけなくなる）
      Future<void> press(String label) async { await t.tapAt(t.getTopLeft(tap(label).first) + const Offset(20, 12)); await t.pumpAndSettle(); }
      void seen(String label) {
        final r = t.getRect(tap(label).first), bar = t.getRect(tap('−30')).top - 12;
        expect(r.top, greaterThanOrEqualTo(0), reason: label);
        expect(r.top + 44, lessThanOrEqualTo(bar), reason: label);
      }
      // 操作欄が出ると隠れる位置（画面の下の端）まで持ってきてから押す
      await t.scrollUntilVisible(tap('17:30'), 40, scrollable: find.byType(Scrollable).last); await t.pumpAndSettle();
      await press('17:30'); seen('17:30');
      for (final a in ['18:00']) { await press('＋30'); seen(a); }
      for (final a in ['17:30', '17:00', '16:30', '16:00', '15:30', '15:00', '14:30']) { await press('−30'); seen(a); }
    });
  }

  testWidgets('キーボードだけで画面を移れる・読み上げの名前がある', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final h = t.ensureSemantics();
    await open(t, const Size(1280, 800), const DemoApp(dark: false, scale: 1));
    expect(find.bySemanticsLabel('締め切り、6 件'), findsOneWidget);
    expect(t.getSemantics(tap('予定').first), isSemantics(isButton: true, isSelected: true));
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('来週'), findsOneWidget);
    expect(t.getSemantics(tap('締め切り、6 件')), isSemantics(isButton: true, isSelected: true));
    h.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('マウスで押した所からキーボードで続けられ、枠はキーボードのときだけ出る', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await open(t, const Size(1280, 800), const DemoApp(dark: false, scale: 1));
    await press(t, '予定を追加'); await press(t, '日付');
    Km2Tap? here() => FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<Km2Tap>();
    bool ring() => t.widgetList<CustomPaint>(find.descendant(of: find.byWidget(here()!), matching: find.byType(CustomPaint))).first.foregroundPainter != null;
    expect(here()!.label, startsWith('日付')); expect(ring(), isFalse);
    for (var i = 0; i < 4 && !here()!.label.startsWith('12月'); i++) { await t.sendKeyEvent(LogicalKeyboardKey.tab); await t.pumpAndSettle(); expect(ring(), isTrue); }
    expect(here()!.label, '12月2日（水）、今日');
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight); await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown); await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter); await t.pumpAndSettle();
    expect(tap('日付、12月10日（木）'), findsOneWidget);
    expect(here()!.label, startsWith('日付')); // 選んだら欄へ戻る
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('「動きを減らす」ならメニューの面は滑らない', (t) async {
    await open(t, const Size(1280, 800), const DemoApp(dark: false, scale: 1));
    double y() => t.getTopLeft(find.descendant(of: find.byType(Km2TopTabs), matching: find.byType(AnimatedPositioned)).first).dx;
    final a = y();
    await t.tap(tap('支出')); await t.pump(); await t.pump(const Duration(milliseconds: 40));
    final mid = y();
    await t.pumpAndSettle();
    expect(mid, allOf(greaterThan(a), lessThan(y())));
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pump();
    await t.tap(tap('予定').first); await t.pump(); await t.pump();
    expect(y(), a);
  });

  test('1 時間の高さ: 短い予定ほど広げ、96 で止める', () {
    const e = Km2Category('授業', Km2Fill.field);
    double hh(double hours, bool touch) => km2HourHeight([Km2Event('a', 'a', 0, 9, 9 + hours, e)], touch: touch, base: 42);
    expect(hh(1.5, true), 42); expect(hh(50 / 60, true), 42); expect(hh(.5, true), 64); expect(hh(.25, true), 96); expect(hh(.5, false), 48);
  });

  test('本人が選んだ色も、文字が読める明るさに寄せる・色相は変えない', () {
    double k(Color a, Color b) { final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05; return x > y ? x / y : y / x; }
    for (final v in const [0xFF0F6CBD, 0xFF4F6BED, 0xFF038387, 0xFF13A10E, 0xFF8BBF26, 0xFFEAA300, 0xFFF7630C, 0xFFCA5010, 0xFFD13438, 0xFFE43BA6, 0xFF8764B8, 0xFF8E562E, 0xFF7A7574]) {
      final c = Color(v);
      final (_, ch, h) = km2ToOklch(c);
      for (final dark in [false, true]) {
        final t = Km2Tone.of(c, dark: dark), base = dark ? Km2Colors.night(Km2Hue.green) : Km2Colors.light(Km2Hue.green);
        expect(k(t.face, base.ink), greaterThanOrEqualTo(7), reason: '$c'); expect(k(t.edge, base.surface), greaterThanOrEqualTo(3), reason: '$c'); expect(k(t.solid, base.surface), greaterThanOrEqualTo(3), reason: '$c');
        if (ch > .05) expect((((km2ToOklch(t.solid).$3 - h) + 540) % 360 - 180).abs(), lessThan(6), reason: '$c');
      }
    }
  });

  test('どの色・どの強さでも、帯と操作の文字のコントラストが 5.5 以上・枠は 3 以上', () {
    double k(Color a, Color b) { final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05; return x > y ? x / y : y / x; }
    for (final h in Km2Hue.values) { for (final x in Km2Strength.values) { for (final c in [Km2Colors.light(h, x), Km2Colors.night(h, x)]) {
      // ignore: avoid_print
      print('${h.label} ${x.label} ${c.dark ? 'ダーク' : 'ライト'} ${[for (final v in [c.field, c.accent, c.tint, c.tintEdge, c.pale]) '#${v.toARGB32().toRadixString(16).substring(2).toUpperCase()}'].join(' ')} ${k(c.field, c.onField).toStringAsFixed(1)}');
      expect(k(c.field, c.onField), greaterThanOrEqualTo(5.5)); expect(k(c.accent, c.onAccent), greaterThanOrEqualTo(5.5));
      expect(k(c.accent, c.surface), greaterThanOrEqualTo(3)); expect(k(c.edge, c.surface), greaterThanOrEqualTo(3)); expect(k(c.tintEdge, c.surface), greaterThanOrEqualTo(3));
    } } }
  });
}
