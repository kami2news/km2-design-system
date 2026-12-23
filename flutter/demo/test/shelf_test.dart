// 本棚: 崩れやすい場面の組み立てと、入力・確認・取り込み・失敗の流れ
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'package:km2_demo/main.dart';
import 'package:km2_demo/shelf.dart';

final shots = Platform.environment['KM2_SHOTS'] == '1';
Finder tap(String label) => find.byWidgetPredicate((w) => w is Km2Tap && w.label.startsWith(label));

void main() {
  setUpAll(() async {
    final l = FontLoader('packages/km2/KM2Gothic');
    for (final w in ['Regular', 'Bold']) { l.addFont(rootBundle.load('packages/km2/fonts/KM2Gothic-$w.ttf')); }
    await l.load();
  });
  Future<void> open(WidgetTester t, Size size, {ShelfScene scene = ShelfScene.usual, double scale = 1, bool dark = false, int page = 0}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: DemoApp(app: App.pdf, shelf: scene, scale: scale, dark: dark, page: page)));
    await t.pumpAndSettle();
  }
  Future<void> press(WidgetTester t, String label) async { await t.ensureVisible(tap(label).first); await t.pumpAndSettle(); await t.tap(tap(label).first); await t.pumpAndSettle(); }

  final steps = <String, (ShelfScene, Future<void> Function(WidgetTester))>{
    for (final x in ShelfScene.values) x.name: (x, (t) async {}),
    'picked': (ShelfScene.usual, (t) => press(t, '地球化学実験')),
    'rename': (ShelfScene.usual, (t) async { await press(t, '統計演習'); await press(t, '名前を変える'); await t.enterText(find.byType(EditableText).last, ''); await t.pumpAndSettle(); await press(t, '保存'); }),
    'folder': (ShelfScene.usual, (t) async { await press(t, '定期券'); await press(t, 'フォルダーに入れる'); }),
    'delete': (ShelfScene.usual, (t) async { await press(t, '地球化学実験'); await press(t, '削除'); }),
    'work': (ShelfScene.usual, (t) async { await t.tap(tap('PDF を開く').first); await t.pump(const Duration(seconds: 5)); }),
    'none': (ShelfScene.usual, (t) async { await t.enterText(find.byType(EditableText).first, '物理'); await t.pumpAndSettle(); }),
    'read': (ShelfScene.usual, (t) async { await press(t, '気象学'); await press(t, '開く'); await press(t, '次のページ'); await press(t, '次のページ'); }),
    'read-book': (ShelfScene.usual, (t) async { await press(t, '地球化学実験'); await press(t, '開く'); for (var i = 0; i < 4; i++) { await press(t, '次のページ'); } }),
    'read-paper': (ShelfScene.usual, (t) async { await press(t, '湖の氷'); await press(t, '開く'); }),
    'settings': (ShelfScene.usual, (t) => press(t, '設定')),
  };
  for (final size in const [Size(320, 720), Size(375, 812), Size(768, 1024), Size(1280, 800)]) {
    for (final (scale, dark) in [(1.0, false), (2.0, false), if (size.width == 375 || size.width == 1280) (1.0, true)]) {
      for (final e in steps.entries) {
        final id = 'pdf-${e.key}${dark ? '-dark' : ''}-${size.width.toInt()}-${(scale * 100).toInt()}';
        testWidgets(id, (t) async {
          if (size.width == 1280) debugDefaultTargetPlatformOverride = TargetPlatform.windows;
          await open(t, size, scene: e.value.$1, scale: scale, dark: dark);
          await e.value.$2(t);
          final cut = {for (final p in t.renderObjectList<RenderParagraph>(find.byType(RichText))) if (p.didExceedMaxLines) p.text.toPlainText()};
          if (cut.isNotEmpty) debugPrint('切れた文字 $id: ${cut.join(' / ')}');
          final need = size.width == 1280 && scale == 1 ? 24.0 : 44.0;
          final small = {for (final e in find.byType(Km2Tap).evaluate()) if ((e.renderObject! as RenderBox).size case final s when s.height < need - .5 || s.width < need - .5) '${(e.widget as Km2Tap).label} ${s.width.round()}×${s.height.round()}'};
          if (small.isNotEmpty) debugPrint('小さい的 $id: ${small.join(' / ')}');
          if (shots) await expectLater(find.byKey(const ValueKey('shot')), matchesGoldenFile('shots/$id.png'));
          if (e.key == 'work') { await t.pump(const Duration(seconds: 13)); await t.pumpAndSettle(); }
          debugDefaultTargetPlatformOverride = null;
        });
      }
    }
  }

  testWidgets('読み上げで入力欄と消すボタンが別々に使える', (t) async {
    final h = t.ensureSemantics();
    await open(t, const Size(1280, 700));
    // enabled の印がないと、ブラウザでは文字が入らない
    expect(t.getSemantics(find.bySemanticsLabel('探す')), isSemantics(isTextField: true, isEnabled: true, hasEnabledState: true));
    await t.enterText(find.byType(EditableText).first, '気象'); await t.pumpAndSettle();
    expect(find.bySemanticsLabel('探すの文字を消す'), findsOneWidget);
    h.dispose();
  });

  for (final size in const [Size(320, 640), Size(1280, 700)]) {
    final n = size.width.toInt();
    testWidgets('名前を変える: 空と重複を止め、元に戻せる $n', (t) async {
      await open(t, size);
      await press(t, '統計演習'); await press(t, '名前を変える');
      await t.enterText(find.byType(EditableText).last, ' '); await press(t, '保存');
      expect(find.text('名前を入力してください。'), findsOneWidget);
      await t.enterText(find.byType(EditableText).last, '説明会の資料'); await t.pumpAndSettle();
      expect(find.text('名前を入力してください。'), findsNothing);
      await press(t, '保存');
      expect(find.textContaining('同じ名前の書類があります'), findsOneWidget);
      await t.enterText(find.byType(EditableText).last, '統計 課題 3'); await t.testTextInput.receiveAction(TextInputAction.done); await t.pumpAndSettle();
      expect(tap('統計 課題 3'), findsOneWidget);
      await press(t, '元に戻す');
      expect(tap('統計演習 レポート 3 の課題'), findsOneWidget);
    });
    testWidgets('削除: キャンセルと Esc で残り、削除で消える $n', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await open(t, size);
      await press(t, '定期券'); await press(t, '削除');
      expect(find.byType(Km2Dialog), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.enter); await t.pumpAndSettle(); // 最初に選ばれているのはキャンセル
      expect(find.byType(Km2Dialog), findsNothing);
      expect(tap('定期券'), findsOneWidget);
      await press(t, '削除');
      await t.sendKeyEvent(LogicalKeyboardKey.escape); await t.pumpAndSettle();
      expect(find.byType(Km2Dialog), findsNothing);
      await press(t, '削除');
      for (var i = 0; i < 6; i++) { // Tab で後ろの画面へ抜けない
        await t.sendKeyEvent(LogicalKeyboardKey.tab); await t.pump();
        expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<Km2Dialog>(), isNotNull);
      }
      await t.tap(find.descendant(of: find.byType(Km2Dialog), matching: tap('削除'))); await t.pumpAndSettle();
      expect(tap('定期券'), findsNothing);
      expect(find.textContaining('を削除しました'), findsOneWidget);
      expect(tap('元に戻す'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
    testWidgets('取り込み: 残り時間が減り、止められ、終わると並ぶ $n', (t) async {
      await open(t, size);
      await t.tap(tap('PDF を開く').first); await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('残り 約 1'), findsOneWidget);
      await t.tap(tap('取り込みを止める')); await t.pumpAndSettle();
      expect(find.textContaining('取り込みを止めました'), findsOneWidget);
      await t.tap(tap('PDF を開く').first); await t.pump(const Duration(seconds: 13)); await t.pumpAndSettle();
      expect(tap('気象学 教科書'), findsOneWidget);
    });
    testWidgets('探す: なければその場で言い、消せば戻る $n', (t) async {
      await open(t, size);
      await t.enterText(find.byType(EditableText).first, '論'); await t.pumpAndSettle();
      expect(find.textContaining('合う書類はありません'), findsOneWidget);
      await press(t, '探すの文字を消す');
      expect(tap('定期券'), findsOneWidget);
    });
    testWidgets('読む: めくる・付箋・戻ると続きから開ける $n', (t) async {
      if (n == 1280) debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await open(t, size);
      await press(t, '気象学'); await press(t, '開く');
      expect(find.byType(Km2TopTabs), findsNothing); expect(find.byType(Km2BottomTabs), findsNothing); // 読むあいだはメニューを隠す
      expect(tap('前のページ'), findsOneWidget); expect(t.widget<Km2Tap>(tap('前のページ')).onTap, isNull);
      await press(t, '次のページ'); await t.sendKeyEvent(LogicalKeyboardKey.arrowRight); await t.pumpAndSettle();
      expect(find.text('3 / 34'), findsOneWidget);
      await press(t, '付箋を貼る'); expect(tap('付箋をはがす'), findsOneWidget);
      await press(t, '次のページ'); await press(t, '前のページ');
      await t.sendKeyEvent(LogicalKeyboardKey.home); await t.pumpAndSettle(); await press(t, '次のページ'); await press(t, '前のページ'); // 端でボタンが押せなくなる
      await t.sendKeyEvent(LogicalKeyboardKey.end); await t.pumpAndSettle(); expect(find.text('34 / 34'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft); await t.pumpAndSettle();
      if (n == 1280) { await t.sendKeyEvent(LogicalKeyboardKey.escape); } else { await t.binding.handlePopRoute(); }
      await t.pumpAndSettle();
      expect(tap('気象学 第 9 回 前線と低気圧、34 ページ、付箋 5 枚'), findsOneWidget);
      await press(t, '続きから開く（33'); expect(find.text('33 / 34'), findsOneWidget);
      await press(t, '本棚に戻る'); expect(find.byType(ShelfPage), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
    testWidgets('選んだ本は操作欄に隠れない $n', (t) async {
      await open(t, size);
      await t.ensureVisible(tap('プリンター')); await t.pumpAndSettle();
      await t.tap(tap('プリンター')); await t.pumpAndSettle();
      expect(t.getRect(tap('プリンター')).top + 60, lessThan(t.getRect(find.byType(Km2Panel)).top));
    });
  }
}
