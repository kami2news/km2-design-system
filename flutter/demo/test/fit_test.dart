import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'kit.dart';

/// どの幅・字の大きさ・明るさでも、はみ出さないか
typedef Scene = (String, String, Future<void> Function(WidgetTester t, Km2Core c));
Future<void> _two(WidgetTester t) async { await t.pump(); await t.pump(const Duration(milliseconds: 300)); }
final scenes = <Scene>[
  ('会計', 'pan', (t, c) async {}),
  ('会計の手元', 'pan', (t, c) async => c.pick('an')),
  ('売上', 'pan', (t, c) async => c.visit('sales')),
  ('確かめ', 'pan', (t, c) async { c.visit('sales'); await _two(t); c.pick('n21'); await _two(t); c.run(c.ctx, 'n21', c.thing(c.ctx, c.now, 'n21')!.acts.first); }),
  ('一覧', 'pan', (t, c) async => c.visit('list')),
  ('設定', 'pan', (t, c) async => c.visit('set')),
  ('記録', 'pan', (t, c) async { c.open = '*log'; c.redraw(); }),
  ('ほか', 'pan', (t, c) async { c.open = '*more'; c.redraw(); }),
  ('たたむ', 'pan', (t, c) async => c.pane = Km2Pane.line),
  ('メール', 'mail', (t, c) async {}),
  ('読む', 'mail', (t, c) async => c.enter('read', 'm0')),
  ('あとでを開く', 'mail', (t, c) async { c.enter('read', 'm0'); await _two(t); c.open = '*|あとで'; c.redraw(); }),
  ('探す', 'mail', (t, c) async { c.open = '*find'; c.word = '本'; c.redraw(); }),
  ('絞る', 'mail', (t, c) async { c.open = '*sift'; c.redraw(); }),
  ('絞った', 'mail', (t, c) async => c.turn((s) { s.who.add('人'); s.left.add('返事まち'); })),
  ('選ぶ', 'mail', (t, c) async { for (final i in ['m0', 'm3', 'm5']) { c.mark(i); } }),
  ('空', 'mail', (t, c) async => c.visit('late')),
  ('つながらない', 'mail', (t, c) async => c.setNet(Km2Net.off)),
  ('開けない', 'mail', (t, c) async { c.loading['*'] = (show: true, why: 'インターネットにつながっていません', first: true, p: null); c.redraw(); }),
  ('開いている', 'mail', (t, c) async { c.loading['*'] = (show: true, why: null, first: true, p: const Km2Progress(2, 3, '新しいメールを読んでいます', 8)); c.redraw(); }),
  ('布', 'shop', (t, c) async {}),
  ('布の手元', 'shop', (t, c) async => c.pick('f3')),
  ('布の手元の候補', 'shop', (t, c) async { c.pick('f3'); await _two(t); c.open = 'f3|長さ'; c.redraw(); }),
  ('かご', 'shop', (t, c) async { c.change((s) => s.n['f7'] = 2.5, '足した'); c.visit('cart'); }),
  ('注文の確かめ', 'shop', (t, c) async { c.visit('cart'); await _two(t); c.run(c.ctx, '*', c.screen.now(c.now, null).acts.first); }),
  ('実物の大きさ', 'shop', (t, c) async => c.enter('cloth', 'f2')),
  ('主役だけ', 'shop', (t, c) async { c.enter('cloth', 'f2'); await _two(t); c.pane = Km2Pane.full; }),
  ('申し込み', 'form', (t, c) async {}),
  ('長すぎる名前', 'form', (t, c) async { c.err = (key: 'name|名前', text: 'とても長い名前を書いてしまったので入りません', why: '20 字までです（いま 21 字）'); c.redraw(); }),
];
void main() {
  setUpAll(fonts);
  for (final dark in [false, true]) {
    for (final big in [false, true]) {
      for (final scale in dark ? [1.0] : [1.0, 1.3, 2.0]) {
        testWidgets('はみ出さない 暗い$dark 大きい字$big 拡大$scale', (t) async {
          final bad = <String>{}, old = FlutterError.onError;
          var n = 0;
          for (final (name, app, f) in scenes) {
            for (final w in [320.0, 360.0, 390.0, 600.0, 768.0, 900.0, 960.0, 1024.0, 1180.0, 1280.0, 1440.0, 1920.0]) {
              FlutterError.onError = (d) => bad.add('$name $w: ${d.exceptionAsString().split('\n').first} ${d.toDiagnosticsNode().toStringDeep().split('\n').where((l) => l.contains('.dart:') && l.contains('km2')).firstOrNull?.trim().split('/').last ?? ''}');
              await t.pumpWidget(const SizedBox());
              final c = await open(t, app, Size(w, w <= 900 ? 700 : 720), big: big, dark: dark, scale: scale);
              await f(t, c);
              await _two(t);
              n++;
              final e = t.takeException();
              if (e != null) bad.add('$name $w: $e');
              await t.pumpWidget(const SizedBox());
            }
          }
          FlutterError.onError = old;
          debugPrint('$n 画面');
          for (final b in bad.take(60)) { debugPrint('だめ $b'); }
          expect(bad.length, 0);
        });
      }
    }
  }
}
