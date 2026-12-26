import 'package:drift/drift.dart';

/// Offline favorites mirror of the remote `favList` endpoint.
class Favorites extends Table {
  TextColumn get articleId => text()();
  TextColumn get title => text()();
  TextColumn get categoryName => text().nullable()();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {articleId};
}
