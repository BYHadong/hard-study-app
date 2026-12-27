import 'dart:io' show Platform, Process;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

class ExternalUrlOpener {
  static const MethodChannel _gateChannel = MethodChannel('com.hardstudy/gate');

  static bool isAllowedUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return false;
    return (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty;
  }

  static Future<bool> openUrl(String raw) async {
    final trimmed = raw.trim();
    if (!isAllowedUrl(trimmed)) return false;
    final uri = Uri.parse(trimmed);

    if (kIsWeb) return false;
    try {
      if (Platform.isWindows) {
        final res = await Process.run('rundll32', ['url.dll,FileProtocolHandler', uri.toString()]);
        return res.exitCode == 0;
      }
      if (Platform.isAndroid) {
        final ok = await _gateChannel.invokeMethod<bool>('openExternalUrl', {'url': uri.toString()});
        return ok ?? false;
      }
    } catch (_) {
      return false;
    }
    return false;
  }
}
