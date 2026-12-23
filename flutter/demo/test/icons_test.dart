// アプリの印を画像に書き出す: KM2_ICONS=1 flutter test test/icons_test.dart → web/icons/ と web/favicon.png
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'package:km2_demo/main.dart';

void main() {
  final write = Platform.environment['KM2_ICONS'] == '1';
  for (final a in App.values) {
    for (final (name, size, square) in [('192', 192.0, false), ('512', 512.0, false), ('square-512', 512.0, true), if (a == App.schedule) ('favicon', 48.0, false)]) {
      testWidgets('${a.name}-$name', (t) async {
        t.view.physicalSize = const Size(600, 600);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(Center(child: RepaintBoundary(child: Km2AppMark(a.mark, field: a.hue.color(), size: size, square: square))));
        final box = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).last);
        final bytes = await t.runAsync(() async => (await (await box.toImage()).toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        expect(bytes, isNotEmpty);
        if (write) (File(name == 'favicon' ? 'web/favicon.png' : 'web/icons/${a.name}-$name.png')..parent.createSync(recursive: true)).writeAsBytesSync(bytes!);
      });
    }
  }
}
