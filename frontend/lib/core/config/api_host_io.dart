import 'dart:io';

String remapLocalhost(String url) {
  if (Platform.isAndroid && url.contains('localhost')) {
    return url.replaceFirst('localhost', '10.0.2.2');
  }
  return url;
}
