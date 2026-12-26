import 'package:drift/drift.dart';

/// Locally cached game entries (list summary + detail payloads merged).
class CachedGames extends Table {
  TextColumn get articleId => text()();
  TextColumn get title => text()();
  TextColumn get categoryName => text().nullable()();
  TextColumn get imglink => text().nullable()();
  DateTimeColumn get publishAt => dateTime().nullable()();
  TextColumn get code => text().nullable()();
  TextColumn get realCode => text().nullable()();
  TextColumn get downLink => text().nullable()();
  TextColumn get downLinkKQ => text().nullable()();
  TextColumn get downLinkXL => text().nullable()();
  TextColumn get author => text().nullable()();
  TextColumn get thumbnail => text().nullable()();
  TextColumn get contentsHtml => text().nullable()();
  BoolColumn get isAdult => boolean().withDefault(const Constant(false))();
  BoolColumn get ispan => boolean().withDefault(const Constant(false))();
  IntColumn get readTimes => integer().nullable()();
  IntColumn get articleType => integer().nullable()();

  /// When the summary row was last written (drives "recently viewed" order).
  DateTimeColumn get cachedAt => dateTime()();

  /// When the full detail payload was last fetched; null for summary-only rows.
  DateTimeColumn get detailCachedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {articleId};
}
