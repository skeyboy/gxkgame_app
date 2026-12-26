import 'package:drift/drift.dart';

/// Local audit trail of game interactions (open detail, copy link, …).
class DownloadLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get articleId => text()();
  TextColumn get title => text()();

  /// Free-form action tag, e.g. `detail`, `copy_code`, `copy_link`.
  TextColumn get action => text()();
  DateTimeColumn get createdAt => dateTime()();
}
