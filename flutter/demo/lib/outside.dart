/// 外のページとのやりとり（ブラウザ以外では何もしない）
export 'outside_none.dart' if (dart.library.js_interop) 'outside_web.dart';
