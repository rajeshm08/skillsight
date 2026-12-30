import 'package:web/web.dart';

void openInCurrentTab(String url) => window.open(url, '_self');

void openInNewTab(String url) => window.open(url, '_blank');
