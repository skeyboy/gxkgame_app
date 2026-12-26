import 'package:drift/drift.dart';
import 'package:gxk_database/src/gxk_database.dart';
import 'package:gxk_database/src/models/offline_records.dart';
import 'package:gxk_database/src/tables/orders_cache.dart';

part 'orders_cache_dao.g.dart';

/// Data access for locally cached payment orders.
@DriftAccessor(tables: [OrdersCache])
class OrdersCacheDao extends DatabaseAccessor<GxkDatabase>
    with _$OrdersCacheDaoMixin {
  OrdersCacheDao(super.attachedDatabase);

  Future<void> upsert(OrderCacheRecord record) =>
      into(ordersCache).insertOnConflictUpdate(record.toCompanion());

  Future<void> upsertAll(List<OrderCacheRecord> records) async {
    if (records.isEmpty) return;
    await batch(
      (Batch batch) => batch.insertAllOnConflictUpdate(
        ordersCache,
        records
            .map((OrderCacheRecord r) => r.toCompanion())
            .toList(growable: false),
      ),
    );
  }

  Future<OrderCacheRecord?> find(String orderId) async {
    final row = await (select(
      ordersCache,
    )..where((OrdersCache t) => t.orderId.equals(orderId))).getSingleOrNull();
    if (row == null) return null;
    return OrderCacheRecord(
      orderId: row.orderId,
      type: row.type,
      status: row.status,
      amount: row.amount,
      createdAt: row.createdAt,
    );
  }

  Future<List<OrderCacheRecord>> fetchAll({
    String? type,
    int limit = 50,
  }) async {
    final query = select(ordersCache);
    if (type != null && type.isNotEmpty) {
      query.where((OrdersCache t) => t.type.equals(type));
    }
    query
      ..orderBy(<OrderClauseGenerator<OrdersCache>>[
        (OrdersCache t) => OrderingTerm.desc(t.createdAt),
      ])
      ..limit(limit);
    final rows = await query.get();
    return rows
        .map(
          (r) => OrderCacheRecord(
            orderId: r.orderId,
            type: r.type,
            status: r.status,
            amount: r.amount,
            createdAt: r.createdAt,
          ),
        )
        .toList(growable: false);
  }

  Future<int> clear() => delete(ordersCache).go();
}
