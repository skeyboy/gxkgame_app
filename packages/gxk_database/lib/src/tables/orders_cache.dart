import 'package:drift/drift.dart';

/// Offline snapshot of WeChat Pay orders.
class OrdersCache extends Table {
  TextColumn get orderId => text()();
  TextColumn get type => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant(''))();
  RealColumn get amount => real().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {orderId};
}
