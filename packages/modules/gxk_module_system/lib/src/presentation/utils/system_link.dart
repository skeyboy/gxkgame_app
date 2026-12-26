import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Opens a download URL in the desktop browser; returns `false` on platforms
/// without a launcher so the caller can fall back to copying the link.
Future<bool> openSystemDownloadLink(String url) async {
  final String trimmed = url.trim();
  if (trimmed.isEmpty || kIsWeb) return false;
  final Uri? uri = Uri.tryParse(trimmed);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return false;
  try {
    late final ProcessResult result;
    if (Platform.isMacOS) {
      result = await Process.run('open', <String>[trimmed]);
    } else if (Platform.isWindows) {
      result = await Process.run('cmd', <String>['/c', 'start', '', trimmed]);
    } else if (Platform.isLinux) {
      result = await Process.run('xdg-open', <String>[trimmed]);
    } else {
      return false;
    }
    return result.exitCode == 0;
  } catch (_) {
    return false;
  }
}

/// Copies [url] to the system clipboard; returns `false` when unavailable.
Future<bool> copySystemDownloadLink(String url) async {
  if (url.trim().isEmpty) return false;
  try {
    await Clipboard.setData(ClipboardData(text: url.trim()));
    return true;
  } catch (_) {
    return false;
  }
}
