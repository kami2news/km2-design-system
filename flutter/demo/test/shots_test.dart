// 崩れやすい場面を組み立てて、はみ出し・切れた文字・小さすぎる押せる範囲を調べる。
// 撮る: KM2_SHOTS=1 flutter test --update-goldens test/shots_test.dart → test/shots/
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'package:km2_demo/main.dart';
import 'package:km2_demo/scenes.dart';

const sizes = [Size(320, 720), Size(375, 812), Size(768, 1024), Size(1280, 800)];
final shots = Platform.environment['KM2_SHOTS'] == '1';

/// 途中で切れた文字（… になったもの）を集める
List<String> cut(WidgetTester t) => [
  for (final p in t.renderObjectList<RenderParagraph>(find.byType(RichText)))
    if (p.didExceedMaxLines || p.size.width + .6 < p.getMinIntrinsicWidth(double.infinity) && !p.softWrap) p.text.toPlainText(),
];

Finder tap(String label) => find.byWidgetPredicate((w) => w is Km2Tap && w.label.startsWith(label));
Future<void> press(WidgetTester t, String label) async { await t.ensureVisible(tap(label).last); await t.pumpAndSettle(); await t.tap(tap(label).last); await t.pumpAndSettle(); }

/// 開いてから操作して撮る場面
final steps = <String, (DemoApp Function(double, bool), Future<void> Function(WidgetTester))>{
  'add': ((s, d) => DemoApp(scale: s, dark: d, scene: Scene.many), (t) => press(t, tap('予定を追加').evaluate().isEmpty ? '追加' : '予定を追加')),
  'add-date': ((s, d) => DemoApp(scale: s, dark: d), (t) async { await press(t, tap('予定を追加').evaluate().isEmpty ? '追加' : '予定を追加'); await press(t, '日付'); }),
  'add-place': ((s, d) => DemoApp(scale: s, dark: d), (t) async { await press(t, tap('予定を追加').evaluate().isEmpty ? '追加' : '予定を追加'); await press(t, '場所'); await t.ensureVisible(tap('ほか').last); await t.pumpAndSettle(); }),
  'menu8-open': ((s, d) => DemoApp(scale: s, dark: d, many: true), (t) async { if (tap('ほか').evaluate().isNotEmpty) await press(t, 'ほか'); }),
};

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
    await t.pumpWidget(RepaintBoundary(key: const ValueKey('shot'), child: app));
    await t.pumpAndSettle();
  }

  for (final size in sizes) { for (final (scale, dark) in [(1.0, false), (2.0, false), if (size.width == 375 || size.width == 1280) (1.0, true)]) { for (final e in steps.entries) {
    final id = '${e.key}${dark ? '-dark' : ''}-${size.width.toInt()}-${(scale * 100).toInt()}';
    testWidgets(id, (t) async {
      if (size.width == 1280) debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await open(t, size, e.value.$1(scale, dark));
      await e.value.$2(t);
      final c = cut(t);
      if (c.isNotEmpty) debugPrint('切れた文字 $id: ${c.toSet().join(' / ')}');
      if (shots) await expectLater(find.byKey(const ValueKey('shot')), matchesGoldenFile('shots/$id.png'));
      debugDefaultTargetPlatformOverride = null;
    });
  } } }

  for (final size in sizes) {
    for (final scale in [1.0, 2.0]) {
      for (final (name, app) in [
        for (final x in Scene.values) ('week-${x.name}', DemoApp(scene: x, scale: scale, dark: false)),
        ('due', DemoApp(scene: Scene.overlap, scale: scale, dark: false, page: 1)),
        ('spending', DemoApp(scale: scale, dark: false, page: 2)),
        ('settings', DemoApp(scale: scale, dark: false, page: 3)),
        ('menu8', DemoApp(scale: scale, dark: false, many: true, page: 4)),
        if (scale == 1) ('week-many-dark', DemoApp(scene: Scene.many, scale: scale, dark: true)),
        if (scale == 1) for (final h in Km2Hue.values.skip(1)) ('hue-${h.name}', DemoApp(hue: h, scale: scale, dark: false)),
        if (scale == 1) ('week-dark', DemoApp(scene: Scene.overlap, scale: scale, dark: true)),
        if (scale == 1) ('week-running', DemoApp(scene: Scene.usual, scale: scale, dark: false, now: 13 + 50 / 60)),
        if (scale == 1) ('week-soon', DemoApp(scene: Scene.short, scale: scale, dark: false, now: 13 + 16 / 60)),
      ]) {
        final id = '$name-${size.width.toInt()}-${(scale * 100).toInt()}';
        testWidgets(id, (t) async {
          final h = t.ensureSemantics();
          if (size.width == 1280) debugDefaultTargetPlatformOverride = TargetPlatform.windows;
          await open(t, size, app);
          final c = cut(t);
          if (c.isNotEmpty) debugPrint('切れた文字 $id: ${c.toSet().join(' / ')}');
          final need = size.width == 1280 && scale == 1 ? 24.0 : 44.0;
          final small = [
            for (final e in find.byType(Km2Tap).evaluate())
              if (e.widget case final Km2Tap w) if ((e.renderObject! as RenderBox).size case final s when s.height < need - .5 || s.width < need - .5) '${w.label.split('、').take(2).join(' ')} ${s.width.round()}×${s.height.round()}',
          ];
          if (small.isNotEmpty) debugPrint('小さい的 $id: ${small.join(' / ')}');
          if (shots) await expectLater(find.byKey(const ValueKey('shot')), matchesGoldenFile('shots/$id.png'));
          h.dispose();
          debugDefaultTargetPlatformOverride = null;
        });
      }
    }
  }
}
