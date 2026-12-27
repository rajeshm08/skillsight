@JS()
library;

import 'dart:js_interop';

import 'package:web/web.dart' as web;

@JS('skillSightProctor.start')
external JSPromise<JSBoolean> startProctoring(
  web.HTMLVideoElement video,
  JSFunction onEvent,
);

@JS('skillSightProctor.retryModels')
external JSPromise<JSBoolean> retryProctoringModels();

@JS('skillSightProctor.continueWithTabOnly')
external void continueWithTabOnly();

@JS('skillSightProctor.stop')
external void stopProctoring();
