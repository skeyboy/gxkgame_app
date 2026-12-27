import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_routing/gxk_routing.dart';

class _FakeAppLinkSource implements AppLinkSource {
  _FakeAppLinkSource({this.initialLink, this.latestLink});

  final StreamController<Uri> controller = StreamController<Uri>.broadcast();
  Uri? initialLink;
  Uri? latestLink;
  Object? initialError;
  int initialReads = 0;

  @override
  Stream<Uri> get uriLinkStream => controller.stream;

  @override
  Future<Uri?> getInitialLink() async {
    initialReads++;
    final Object? error = initialError;
    if (error != null) throw error;
    return initialLink;
  }

  @override
  Future<Uri?> getLatestLink() async => latestLink;
}

class _RecordingLauncher implements DeepLinkLauncher {
  final List<String> launched = <String>[];
  final List<bool> externalFlags = <bool>[];
  Object? error;

  @override
  Future<RouteOpenResult> launch(String url, {bool fromExternal = false}) async {
    launched.add(url);
    externalFlags.add(fromExternal);
    final Object? failure = error;
    if (failure != null) throw failure;
    return RouteLoginRequired(url);
  }
}

void main() {
  test('handles the initial link and live links exactly once', () async {
    final _FakeAppLinkSource source = _FakeAppLinkSource(
      initialLink: Uri.parse('gxk://games/1'),
    );
    final _RecordingLauncher launcher = _RecordingLauncher();
    final DeepLinkService service = DeepLinkService(source: source, launcher: launcher);
    addTearDown(() async {
      await service.dispose();
      await source.controller.close();
    });

    await service.start();
    source.controller.add(Uri.parse('gxk://games/1')); // duplicate of cold start
    source.controller.add(Uri.parse('gxk://games/2'));
    await pumpEventQueue();

    expect(launcher.launched, <String>['gxk://games/1', 'gxk://games/2']);
    expect(launcher.externalFlags, <bool>[true, true]);
    expect(service.isStarted, isTrue);
  });

  test('start is idempotent and dispose stops listening', () async {
    final _FakeAppLinkSource source = _FakeAppLinkSource();
    final _RecordingLauncher launcher = _RecordingLauncher();
    final DeepLinkService service = DeepLinkService(source: source, launcher: launcher);
    addTearDown(source.controller.close);

    await service.start();
    await service.start();
    source.controller.add(Uri.parse('gxk://games/1'));
    await pumpEventQueue();
    expect(source.initialReads, 1);

    await service.dispose();
    source.controller.add(Uri.parse('gxk://games/2'));
    await pumpEventQueue();
    expect(launcher.launched, <String>['gxk://games/1']);
    expect(service.isStarted, isFalse);
  });

  test('falls back to getLatestLink when getInitialLink throws', () async {
    final _FakeAppLinkSource source = _FakeAppLinkSource(
      latestLink: Uri.parse('gxk://games/latest'),
    )..initialError = StateError('platform channel unavailable');
    final _RecordingLauncher launcher = _RecordingLauncher();
    final List<Object> errors = <Object>[];
    final DeepLinkService service = DeepLinkService(
      source: source,
      launcher: launcher,
      onError: (Object error, StackTrace _) => errors.add(error),
    );
    addTearDown(() async {
      await service.dispose();
      await source.controller.close();
    });

    await service.start();
    await pumpEventQueue();

    expect(launcher.launched, <String>['gxk://games/latest']);
    expect(errors, hasLength(1));
  });

  test('launcher errors are reported without breaking the stream', () async {
    final _FakeAppLinkSource source = _FakeAppLinkSource();
    final _RecordingLauncher launcher = _RecordingLauncher()..error = StateError('boom');
    final List<Object> errors = <Object>[];
    final DeepLinkService service = DeepLinkService(
      source: source,
      launcher: launcher,
      onError: (Object error, StackTrace _) => errors.add(error),
    );
    addTearDown(() async {
      await service.dispose();
      await source.controller.close();
    });

    await service.start();
    source.controller.add(Uri.parse('gxk://games/1'));
    await pumpEventQueue();
    source.controller.add(Uri.parse('gxk://games/2'));
    await pumpEventQueue();

    expect(launcher.launched, <String>['gxk://games/1', 'gxk://games/2']);
    expect(errors, hasLength(2));
  });
}
