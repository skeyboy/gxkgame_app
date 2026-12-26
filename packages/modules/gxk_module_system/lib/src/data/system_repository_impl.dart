import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// [SystemRepository] backed by `GET /Game/box-download-links` and the
/// cache-maintenance contract owned by `gxk_module_game`.
///
/// Remote failures degrade to an empty link list so the game-box page stays
/// usable offline; `clearCache` is a safe no-op when [GameRepository] has not
/// been registered in DI.
@Singleton(as: SystemRepository)
class SystemRepositoryImpl implements SystemRepository {
  SystemRepositoryImpl(this._payApi);

  final PayApi _payApi;

  @override
  Future<List<String>> fetchBoxDownloadLinks() async {
    try {
      final BoxDownloadLinksEnvelopeDto dto = await guardGxkApi(_payApi.fetchBoxDownloadLinks);
      if (dto.code != 0) return const <String>[];
      return normalizeBoxDownloadLinks(dto.data);
    } catch (_) {
      return const <String>[];
    }
  }

  @override
  Future<void> clearCache() async {
    if (!GetIt.I.isRegistered<GameRepository>()) return;
    await GetIt.I<GameRepository>().clearCache();
  }
}

/// Extracts a deduplicated list of non-empty link strings from a payload that
/// may contain plain strings or structured link objects (`url` / `link` / ...).
List<String> normalizeBoxDownloadLinks(Iterable<Object?> raw) {
  final List<String> links = <String>[];
  for (final Object? entry in raw) {
    final String? link = _extractLink(entry);
    if (link == null || link.isEmpty || links.contains(link)) continue;
    links.add(link);
  }
  return List<String>.unmodifiable(links);
}

String? _extractLink(Object? value) => switch (value) {
  final String text => text.trim().isEmpty ? null : text.trim(),
  final Map<String, dynamic> map => _extractLink(
    map['url'] ?? map['link'] ?? map['downloadUrl'] ?? map['href'] ?? map['data'],
  ),
  final List<dynamic> list => list.isEmpty ? null : _extractLink(list.first),
  _ => null,
};
