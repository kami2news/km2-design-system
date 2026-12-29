import 'dart:async';
import 'package:km2/km2.dart';

/// 見本の通信。上の帯の外から「ふつう・遅い・切れている」を切り替える
Km2Net net = Km2Net.ok;

/// 確かめのときに、待つ時間を縮める倍率
double fast = 1;
Future<void> Function(Km2Report rep) wire(List<String> st) => (rep) async {
      Future<void> w(double s) => Future.delayed(Duration(milliseconds: (1000 * s * fast).round()));
      if (net == Km2Net.off) { await w(.9); throw Exception('インターネットにつながっていません'); }
      if (net == Km2Net.ok) return w(.3);
      const n = 12;
      for (var t = 0; t < n; t++) {
        if (net == Km2Net.off) throw Exception('とちゅうで、つながらなくなりました');
        final i = (t / n * st.length).floor();
        rep(Km2Progress(i + 1, st.length, st[i], (n - t).toDouble()));
        await w(1);
      }
    };
Future<Km2Set<S>?> Function(Km2Report rep) opening<S>(List<String> st) => (rep) async { await wire(st)(rep); return null; };
String num3(num n) => '${n.round()}'.replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+$)'), (_) => ',');
String yen(num n) => '${num3(n)} 円';
String half(num n) => n == n.roundToDouble() ? '${n.round()}' : '$n';
String clock() { final d = DateTime.now(); return '${d.hour}:${d.minute.toString().padLeft(2, '0')}'; }
T by<T>(Iterable<T> l, bool Function(T x) f) => l.firstWhere(f);
