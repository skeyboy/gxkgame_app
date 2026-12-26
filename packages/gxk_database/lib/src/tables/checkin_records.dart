import 'package:drift/drift.dart';

/// Local check-in cache used to decide "checked in today" while offline.
/// [date] uses `yyyy-MM-dd` in local time.
class CheckinRecords extends Table {
  TextColumn get date => text()();
  IntColumn get pointsAwarded => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {date};
}
