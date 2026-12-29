import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'kit.dart';

/// README の「はじめ方」と同じもの。書いてあるとおりに動くかを確かめる
class Todo {
  Todo(this.id, this.t, {this.ok = false});
  final String id;
  String t;
  bool ok;
}

Km2Core<List<Todo>> todo() => Km2Core(
  name: 'やること', first: [Todo('a', '部屋の本を返す'), Todo('b', '灯油を買う')], copy: (s) => [for (final x in s) Todo(x.id, x.t, ok: x.ok)],
  screens: [
    Km2List<List<Todo>, Todo>(
      id: 'main', name: 'やること', unit: 'つ', many: true,
      of: (s, _) => [for (final x in s) if (!x.ok) x], idOf: (x) => x.id, show: (x, _) => Km2Cell(x.t),
      vals: (x, _) => [Km2Value.text('言葉', x.t, (s, t) => s.firstWhere((y) => y.id == x.id).t = t, max: 30)],
      acts: (x, _) => [Km2Act('済ませる', said: '「${x.t}」を済ませた', set: (s) => s.firstWhere((y) => y.id == x.id).ok = true)],
      top: (s, l, _) => Km2Now('きょうは ${l.length} つ'))
  ]);
void main() {
  setUpAll(fonts);
  testWidgets('README の例が動く', (t) async {
    final c = todo();
    t.view..physicalSize = const Size(1280, 800)..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(key: box, child: WidgetsApp(color: const Color(0xFF10218B), onGenerateRoute: (_) => PageRouteBuilder<void>(pageBuilder: (_, _, _) => Km2App(c)))));
    await t.pumpAndSettle();
    await t.tap(find.text('灯油を買う'));
    await t.pumpAndSettle();
    await shot(t, 'start');
    await t.tap(find.text('済ませる'));
    await t.pumpAndSettle();
    expect(c.now.last.ok, true);
    await t.tap(find.text('戻す'));
    await t.pumpAndSettle();
    expect(c.now.last.ok, false);
  });
}
