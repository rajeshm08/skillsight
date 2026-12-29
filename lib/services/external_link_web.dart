import 'package:web/web.dart' as web;

Future<void> openExternalLink(Uri uri) async {
  if (web.window.open(uri.toString(), '_blank') == null) {
    throw StateError('The browser blocked the new window.');
  }
}
