import 'package:drift/drift.dart';
import 'package:gxk_database/src/gxk_database.dart';

/// Plain data-transfer records for the new offline cache tables.
///
/// Keeps drift's generated row and `Value<T>` types inside `gxk_database` so
/// feature modules only exchange plain Dart objects. DAOs construct these from
/// typed drift rows.
class FavoriteCacheRecord {
  const FavoriteCacheRecord({
    required this.articleId,
    required this.title,
    this.categoryName,
    required this.addedAt,
  });

  final String articleId;
  final String title;
  final String? categoryName;
  final DateTime addedAt;

  FavoritesCompanion toCompanion() => FavoritesCompanion.insert(
    articleId: articleId,
    title: title,
    categoryName: Value<String?>(categoryName),
    addedAt: addedAt,
  );
}

class CheckinCacheRecord {
  const CheckinCacheRecord({required this.date, this.pointsAwarded = 0});

  final String date;
  final int pointsAwarded;

  CheckinRecordsCompanion toCompanion() => CheckinRecordsCompanion.insert(
    date: date,
    pointsAwarded: Value<int>(pointsAwarded),
  );
}

class OrderCacheRecord {
  const OrderCacheRecord({
    required this.orderId,
    this.type = '',
    this.status = '',
    this.amount = 0,
    required this.createdAt,
  });

  final String orderId;
  final String type;
  final String status;
  final double amount;
  final DateTime createdAt;

  OrdersCacheCompanion toCompanion() => OrdersCacheCompanion.insert(
    orderId: orderId,
    type: Value<String>(type),
    status: Value<String>(status),
    amount: Value<double>(amount),
    createdAt: createdAt,
  );
}

class TopicCacheRecord {
  const TopicCacheRecord({
    required this.topicKey,
    required this.name,
    this.count = 0,
    required this.updatedAt,
  });

  final String topicKey;
  final String name;
  final int count;
  final DateTime updatedAt;

  TopicsCacheCompanion toCompanion() => TopicsCacheCompanion.insert(
    topicKey: topicKey,
    name: name,
    count: Value<int>(count),
    updatedAt: updatedAt,
  );
}
