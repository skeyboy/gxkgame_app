import 'dart:async';

import 'package:app_links/app_links.dart';

import 'external_router.dart';

/// Platform link source abstraction so [DeepLinkService] can be tested
/// without platform channels.
abstract interface class AppLinkSource {
  Stream<Uri> get uriLinkStream;

  Future<Uri?> getInitialLink();

  Future<Uri?> getLatestLink();
}

/// Default [AppLinkSource] backed by the `app_links` plugin.
class AppLinksSource implements AppLinkSource {
  AppLinksSource([AppLinks? links]) : _links = links ?? AppLinks();

  final AppLinks _links;

  @override
  Stream<Uri> get uriLinkStream => _links.uriLinkStream;

  @override
  Future<Uri?> getInitialLink() => _links.getInitialLink();

  @override
  Future<Uri?> getLatestLink() => _links.getLatestLink();
}

/// Owns *when* an OS link is delivered: subscribes to platform links, reads
/// the cold-start link, de-duplicates repeated deliveries and forwards raw
/// URIs to the [DeepLinkLauncher].
///
/// It never parses URLs itself — parsing, guards and dispatch stay in
/// [ExternalRouter] so OS links and in-app launches share one pipeline.
class DeepLinkService {
  DeepLinkService({
    required AppLinkSource source,
    required DeepLinkLauncher launcher,
    void Function(Object error, StackTrace stackTrace)? onError,
  })  : _source = source,
        _launcher = launcher,
        _onError = onError;

  final AppLinkSource _source;
  final DeepLinkLauncher _launcher;
  final void Function(Object error, StackTrace stackTrace)? _onError;

  final Set<String> _handled = <String>{};
  StreamSubscription<Uri>? _subscription;
  bool _started = false;

  bool get isStarted => _started;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    _subscription = _source.uriLinkStream.listen(
      _handleUri,
      onError: (Object error, StackTrace stackTrace) => _onError?.call(error, stackTrace),
    );
    try {
      final Uri? initial = await _source.getInitialLink();
      if (initial != null) _handleUri(initial);
    } catch (error, stackTrace) {
      _onError?.call(error, stackTrace);
      try {
        final Uri? latest = await _source.getLatestLink();
        if (latest != null) _handleUri(latest);
      } catch (error, stackTrace) {
        _onError?.call(error, stackTrace);
      }
    }
  }

  void _handleUri(Uri uri) {
    final String raw = uri.toString();
    if (!_handled.add(raw)) return;
    unawaited(_dispatch(raw));
  }

  Future<void> _dispatch(String raw) async {
    try {
      await _launcher.launch(raw, fromExternal: true);
    } catch (error, stackTrace) {
      _onError?.call(error, stackTrace);
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    _started = false;
    _handled.clear();
  }
}
