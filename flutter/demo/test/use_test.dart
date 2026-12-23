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
      expect(tap('15:00 から 16:00、新しい予定'), findsOneWidget);
      await t.tap(tap('元に戻す')); await t.pumpAndSettle();
      expect(tap('15:00 から 16:00、新しい予定'), findsNothing);
      await t.tap(tap(n == 320 ? '追加' : '予定を追加')); await t.pumpAndSettle();
      expect(tap('14:30 から 15:30、新しい予定'), findsOneWidget);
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
    const e = Km2Category.study;
    double hh(double hours, bool touch) => km2HourHeight([Km2Event('a', 'a', 0, 9, 9 + hours, e)], touch: touch, base: 42);
    expect(hh(1.5, true), 42); expect(hh(50 / 60, true), 42); expect(hh(.5, true), 64); expect(hh(.25, true), 96); expect(hh(.5, false), 48);
  });

  test('どの色・どの強さでも、黒い文字とのコントラストが 7 以上', () {
    for (final h in Km2Hue.values) {
      for (final x in Km2Strength.values) {
        final r = (h.color(x).computeLuminance() + .05) / (Km2Colors.black.computeLuminance() + .05);
        // ignore: avoid_print
        print('${h.label} ${x.label} #${h.color(x).toARGB32().toRadixString(16).substring(2).toUpperCase()} ${r.toStringAsFixed(1)}');
        expect(r, greaterThanOrEqualTo(7));
      }
    }
  });
}
