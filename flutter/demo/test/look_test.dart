import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'kit.dart';

/// 目で見るための書き出し。KM2_SHOT に置き場所を書いて実行する
void main() {
  setUpAll(fonts);
  for (final (n, s) in const [('pc', Size(1280, 800)), ('sp', Size(390, 844))]) {
    for (final a in makers.keys) {
      testWidgets('$a $n', (t) async { await open(t, a, s); await shot(t, '$a-$n'); });
    }
    testWidgets('場面 $n', (t) async {
      Future<void> go(String name, String app, Future<void> Function(Km2Core c) f, {bool big = false, bool dark = false}) async { await t.pumpWidget(const SizedBox()); final c = await open(t, app, s, big: big, dark: dark); await f(c); await t.pump(const Duration(milliseconds: 50)); await t.pump(const Duration(seconds: 1)); await shot(t, '$name-$n'); await t.pumpWidget(const SizedBox()); }
      await go('read', 'mail', (c) async { c.enter('read', 'm0'); await t.pump(); await t.pump(); });
      await go('card', 'shop', (c) async => c.pick('f3'));
      await go('sales', 'pan', (c) async { c.visit('sales'); await t.pump(); c.pick('n21'); });
      await go('ask', 'pan', (c) async { c.visit('sales'); await t.pump(); c.pick('n21'); await t.pump(); c.run(c.ctx, 'n21', c.thing(c.ctx, c.now, 'n21')!.acts.first); });
      await go('cart', 'shop', (c) async => c.visit('cart'));
      await go('cloth', 'shop', (c) async => c.enter('cloth', 'f2'));
      await go('set', 'pan', (c) async => c.visit('set'));
      await go('list', 'pan', (c) async => c.visit('list'));
      await go('log', 'pan', (c) async { c.open = '*log'; c.redraw(); });
      await go('find', 'mail', (c) async { c.open = '*find'; c.word = '原'; c.redraw(); });
      await go('many', 'mail', (c) async { c.mark('m1'); c.mark('m3'); });
      await go('sift', 'mail', (c) async { c.turn((s) => s.who.add('人')); if (n == 'sp') { c.open = '*sift'; c.redraw(); } });
      await go('night', 'mail', (c) async { c.enter('read', 'm0'); await t.pump(); await t.pump(); }, dark: true);
      await go('big', 'pan', (c) async {}, big: true);
      await go('empty', 'mail', (c) async => c.visit('late'));
      await go('pay', 'shop', (c) async { c.visit('cart'); await t.pump(); c.run(c.ctx, '*', c.screen.now(c.now, null).acts.first); });
      await go('fold', 'mail', (c) async => c.pane = Km2Pane.line);
    });
  }
  testWidgets('とても大きい字', (t) async {
    for (final (n, a) in const [('x1', 'pan'), ('x2', 'mail'), ('x3', 'shop'), ('x4', 'form')]) { await t.pumpWidget(const SizedBox()); await open(t, a, const Size(390, 844), scale: 2); await shot(t, n); }
    await t.pumpWidget(const SizedBox());
  });
}
