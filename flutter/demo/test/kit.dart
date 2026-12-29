import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:km2/km2.dart';
import 'package:km2_demo/common.dart';
import 'package:km2_demo/form.dart';
import 'package:km2_demo/mail.dart';
import 'package:km2_demo/pan.dart';
import 'package:km2_demo/shop.dart';

final makers = <String, Km2Core Function()>{'pan': () => pan(pace: 0), 'mail': () => mail(pace: 0), 'shop': () => shop(pace: 0), 'form': () => form(pace: 0)};
Widget appOf(Km2Core c, {bool? touch}) => switch (c) { Km2Core<Shop> c => Km2App(c, touch: touch), Km2Core<Box> c => Km2App(c, touch: touch), Km2Core<Cart> c => Km2App(c, touch: touch), Km2Core<Entry> c => Km2App(c, touch: touch), _ => throw c };
Future<void> fonts() async {
  final f = FontLoader('packages/km2/KM2Sans');
  for (final n in ['Regular', 'SemiBold']) { f.addFont(File('../km2/fonts/KM2Sans-$n.ttf').readAsBytes().then((b) => ByteData.view(b.buffer))); }
  await f.load();
}

final box = GlobalKey();
Future<Km2Core> open(WidgetTester t, String app, Size size, {bool big = false, bool dark = false, bool? touch, double scale = 1, Km2Core? core}) async {
  t.view..physicalSize = size..devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() { t.view.reset(); t.platformDispatcher.clearAllTestValues(); });
  FocusManager.instance.highlightStrategy = (touch ?? size.width <= 900) ? FocusHighlightStrategy.alwaysTouch : FocusHighlightStrategy.alwaysTraditional;
  final c = core ?? makers[app]!();
  c..big = big..darkSet = dark..used = false;
  net = Km2Net.ok;
  await t.pumpWidget(RepaintBoundary(key: box, child: WidgetsApp(color: const Color(0xFF10218B), debugShowCheckedModeBanner: false, pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)), home: appOf(c, touch: touch ?? size.width <= 900))));
  await t.pumpAndSettle();
  return c;
}

Future<void> shot(WidgetTester t, String name) async {
  final dir = Platform.environment['KM2_SHOT'];
  if (dir == null) return;
  await t.runAsync(() async {
    final i = await (box.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
    final b = await i.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png')..createSync(recursive: true)..writeAsBytesSync(b!.buffer.asUint8List());
    i.dispose();
  });
}
