import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Opens an external music-site URL with the platform's default browser.
///
/// Returns `true` when launched, `false` when the platform cannot open a
/// browser (the caller can then show the URL / copy it to the clipboard).
Future<bool> openMusicSiteLink(String url) async {
  final String trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  if (kIsWeb) return false;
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
Future<bool> copyMusicSiteLink(String url) async {
  if (url.trim().isEmpty) return false;
  try {
    await Clipboard.setData(ClipboardData(text: url.trim()));
    return true;
  } catch (_) {
    return false;
  }
}
