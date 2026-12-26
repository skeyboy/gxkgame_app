import 'dart:io';

import 'package:flutter/foundation.dart';

/// Opens a pan-download URL with the platform's default browser / handler.
///
/// No external plugin is required; unsupported platforms or launch failures
/// throw so the caller can degrade to copying the link to the clipboard.
Future<void> openExternalLink(String url) async {
  if (kIsWeb) {
    throw UnsupportedError('Web 平台不支持直接打开外链');
  }
  late final ProcessResult result;
  if (Platform.isMacOS) {
    result = await Process.run('open', <String>[url]);
  } else if (Platform.isWindows) {
    result = await Process.run('cmd', <String>['/c', 'start', '', url]);
  } else if (Platform.isLinux) {
    result = await Process.run('xdg-open', <String>[url]);
  } else {
    throw UnsupportedError('当前平台不支持直接打开外链');
  }
  if (result.exitCode != 0) {
    throw StateError('无法打开外链 (${result.exitCode})');
  }
}
