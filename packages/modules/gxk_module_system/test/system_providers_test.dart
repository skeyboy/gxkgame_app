import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_system/src/presentation/state/system_providers.dart';

class _FakeSystemRepository implements SystemRepository {
  _FakeSystemRepository({this.links = const <String>[], this.fail = false});

  final List<String> links;
  final bool fail;
  int linkCalls = 0;
  int clearCalls = 0;

  @override
  Future<List<String>> fetchBoxDownloadLinks() async {
    linkCalls++;
    if (fail) throw StateError('offline');
    return links;
  }

  @override
  Future<void> clearCache() async {
    clearCalls++;
    if (fail) throw StateError('disk busy');
  }
}

void main() {
  test('download links provider degrades to empty when repository is missing or failing', () async {
    final ProviderContainer empty = ProviderContainer();
    addTearDown(empty.dispose);
    expect(await empty.read(systemBoxDownloadLinksProvider.future), isEmpty);

    final ProviderContainer failing = ProviderContainer(
      overrides: [systemRepositoryProvider.overrideWithValue(_FakeSystemRepository(fail: true))],
    );
    addTearDown(failing.dispose);
    expect(await failing.read(systemBoxDownloadLinksProvider.future), isEmpty);

    final ProviderContainer ok = ProviderContainer(
      overrides: [
        systemRepositoryProvider.overrideWithValue(
          _FakeSystemRepository(links: <String>['https://example.com/box.exe']),
        ),
      ],
    );
    addTearDown(ok.dispose);
    expect(await ok.read(systemBoxDownloadLinksProvider.future), <String>[
      'https://example.com/box.exe',
    ]);
  });

  test('theme and language controllers hold local selections', () {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(systemThemeModeProvider), ThemeMode.system);
    container.read(systemThemeModeProvider.notifier).select(ThemeMode.dark);
    expect(container.read(systemThemeModeProvider), ThemeMode.dark);

    expect(container.read(systemLanguageProvider), 'zh-CN');
    container.read(systemLanguageProvider.notifier).select('en');
    expect(container.read(systemLanguageProvider), 'en');
    container.read(systemLanguageProvider.notifier).select('fr');
    expect(container.read(systemLanguageProvider), 'zh-CN');
  });

  test('cache controller reports unavailable, cleared and failed states', () async {
    final ProviderContainer unavailable = ProviderContainer();
    addTearDown(unavailable.dispose);
    expect(await unavailable.read(systemCacheClearControllerProvider.notifier).clear(), isFalse);
    expect(
      unavailable.read(systemCacheClearControllerProvider).status,
      SystemCacheClearStatus.unavailable,
    );

    final _FakeSystemRepository ok = _FakeSystemRepository();
    final ProviderContainer cleared = ProviderContainer(
      overrides: [systemRepositoryProvider.overrideWithValue(ok)],
    );
    addTearDown(cleared.dispose);
    expect(await cleared.read(systemCacheClearControllerProvider.notifier).clear(), isTrue);
    expect(cleared.read(systemCacheClearControllerProvider).succeeded, isTrue);
    expect(ok.clearCalls, 1);

    final ProviderContainer failed = ProviderContainer(
      overrides: [systemRepositoryProvider.overrideWithValue(_FakeSystemRepository(fail: true))],
    );
    addTearDown(failed.dispose);
    expect(await failed.read(systemCacheClearControllerProvider.notifier).clear(), isFalse);
    expect(failed.read(systemCacheClearControllerProvider).status, SystemCacheClearStatus.failed);
  });
}
