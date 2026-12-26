import 'dart:js_interop';

import 'package:flutter/foundation.dart';

@JS('__hubIsIosStandalone')
external JSBoolean? _hubIsIosStandalone();

bool get shouldShowIosInstallHintImpl {
  if (!kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
    return false;
  }
  try {
    final standalone = _hubIsIosStandalone();
    if (standalone != null && standalone.toDart) {
      return false;
    }
  } catch (_) {}
  return true;
}
