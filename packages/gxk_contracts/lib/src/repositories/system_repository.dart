/// System-level contract for game-box downloads and local cache maintenance.
abstract interface class SystemRepository {
  /// `GET /Game/box-download-links`.
  Future<List<String>> fetchBoxDownloadLinks();

  /// Clears locally cached data.
  Future<void> clearCache();
}
