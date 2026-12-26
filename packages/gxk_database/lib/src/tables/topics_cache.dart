import 'package:drift/drift.dart';

/// Offline snapshot of curated game topics.
class TopicsCache extends Table {
  TextColumn get topicKey => text()();
  TextColumn get name => text()();
  IntColumn get count => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {topicKey};
}
