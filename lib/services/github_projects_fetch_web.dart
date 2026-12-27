import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<(int, String)> fetchGitHub(Uri url) async {
  final response = await web.window.fetch(url.toString().toJS).toDart;
  final body = (await response.text().toDart).toDart;
  return (response.status, body);
}
