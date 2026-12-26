import 'package:drift/drift.dart';

/// Local search keyword history (unique keyword, most recent first).
class SearchHistories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get keyword => text().unique()();
  DateTimeColumn get createdAt => dateTime()();
}
