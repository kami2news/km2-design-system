import 'dart:js_interop';

@JS('window.addEventListener')
external void _on(String type, JSFunction f);
@JS('window.parent.postMessage')
external void _say(String m, String to);
@JS('window.location.hash')
external String get _hash;

extension type _Told(JSObject _) implements JSObject {
  external JSAny? get data;
}

/// アドレスの # のあと
String get word => _hash.replaceFirst('#', '').split('/').last;

/// 外のページからの言葉を聞く。聞けるようになったら、外へ知らせる
void listen(void Function(String m) tell) {
  _on('message', ((_Told e) { final d = e.data; if (d.isA<JSString>()) tell((d as JSString).toDart); }).toJS);
  _say('km2-ready', '*');
}
