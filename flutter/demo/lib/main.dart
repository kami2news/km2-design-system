import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:km2/km2.dart';
import 'common.dart';
import 'form.dart';
import 'mail.dart';
import 'outside.dart' as outside;
import 'pan.dart';
import 'shop.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics();
  runApp(const Demo());
}

class Demo extends StatefulWidget {
  const Demo({super.key});
  @override
  State<Demo> createState() => _DemoState();
}

class _DemoState extends State<Demo> with WidgetsBindingObserver {
  late Km2Core core;
  late final app = ValueNotifier(_make(outside.word));
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); outside.listen(_tell); }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }

  /// アドレスが変わっても、画面を重ねない
  @override
  Future<bool> didPushRouteInformation(RouteInformation r) async => true;

  /// どの見本を開くかは、アドレスの # のあとに書く。pan・mail・shop・form と、奥の画面（mail:read:m0 など）
  Widget _make(String w) {
    final [app, ...deep] = w.split(':');
    Widget at<S>(Km2Core<S> c) {
      core = c..setNet(net);
      if (deep case [final d, final i] when c.deep.containsKey(d)) WidgetsBinding.instance.addPostFrameCallback((_) => WidgetsBinding.instance.addPostFrameCallback((_) => c.enter(d, i)));
      return Km2App(c, key: ValueKey(w));
    }

    return switch (app) { 'mail' => at(mail()), 'shop' => at(shop()), 'form' => at(form()), _ => at(pan()) };
  }

  /// 外のページの、見本の入れ替え・「つながり」・「1 通届く」
  void _tell(String m) {
    if (m.startsWith('open:')) { app.value = _make(m.substring(5)); return; }
    if (m == 'come') { if (core case final Km2Core<Box> c) come(c); return; }
    final n = Km2Net.values.where((n) => m == 'net:${n.name}').firstOrNull;
    if (n != null) core.setNet(net = n);
  }

  @override
  Widget build(BuildContext context) => WidgetsApp(title: 'KM2', color: const Color(0xFF10218B), debugShowCheckedModeBanner: false, locale: const Locale('ja'), supportedLocales: const [Locale('ja')], onGenerateRoute: (s) => PageRouteBuilder<void>(settings: s, pageBuilder: (_, _, _) => ValueListenableBuilder(valueListenable: app, builder: (_, w, _) => w)));
}
