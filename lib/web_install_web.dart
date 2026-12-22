import 'dart:js_interop';

import 'package:web/web.dart' as web;

@JS('__fitnessIsStandalone')
external bool get _isStandalone;

@JS('__fitnessPromptInstall')
external JSPromise<JSString> _promptInstall();

bool get isWebApp => true;

bool get isAppInstalled => _isStandalone;

Future<String> promptInstall() async {
  try {
    final result = await _promptInstall().toDart;
    return result.toDart;
  } catch (_) {
    return 'unavailable';
  }
}

void openDownload(String path) {
  web.window.open(path, '_blank');
}
