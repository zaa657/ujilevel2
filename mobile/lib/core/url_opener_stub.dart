import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const MethodChannel _urlChannel = MethodChannel('sportbook/url_opener');

bool openExternalUrl(String url) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    _urlChannel.invokeMethod<bool>('openUrl', {'url': url});
    return true;
  }
  return false;
}
