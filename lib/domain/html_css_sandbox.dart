import 'dart:js_interop';

import 'package:web/web.dart' as web;

const sandboxedHtmlPreviewDocument = '''
<!doctype html>
<html>
  <head>
    <meta charset="utf-8">
    <meta http-equiv="Content-Security-Policy"
      content="default-src 'none'; script-src 'none'; style-src 'unsafe-inline'; img-src data:; form-action 'none'; frame-src 'none';">
    <style id="student-styles"></style>
  </head>
  <body></body>
</html>
''';

void applyHtmlCssToDocument(
  web.Document document, {
  required String html,
  required String css,
}) {
  final body = document.querySelector('body');
  final style =
      document.querySelector('#student-styles') as web.HTMLStyleElement?;
  if (body == null || style == null) {
    throw StateError('The sandbox preview document is not ready.');
  }

  body.innerHTML = html.toJS;
  style.textContent = css;

  final scripts = document.querySelectorAll('script');
  for (var index = scripts.length - 1; index >= 0; index--) {
    final script = scripts.item(index);
    if (script != null) {
      script.parentNode?.removeChild(script);
    }
  }
}
