import 'package:drift/drift.dart';
import 'package:gxk_database/src/gxk_database.dart';
import 'package:gxk_database/src/models/offline_records.dart';
import 'package:gxk_database/src/tables/checkin_records.dart';

part 'checkin_dao.g.dart';

/// Data access for local daily check-in records (`date` = `yyyy-MM-dd`).
@DriftAccessor(tables: [CheckinRecords])
class CheckinDao extends DatabaseAccessor<GxkDatabase> with _$CheckinDaoMixin {
  CheckinDao(super.attachedDatabase);

  Future<void> record(String date, {int pointsAwarded = 0}) =>
      into(checkinRecords).insertOnConflictUpdate(
        CheckinCacheRecord(
          date: date,
          pointsAwarded: pointsAwarded,
        ).toCompanion(),
      );

  Future<CheckinCacheRecord?> find(String date) async {
    final row = await (select(
      checkinRecords,
    )..where((CheckinRecords t) => t.date.equals(date))).getSingleOrNull();
    if (row == null) return null;
    return CheckinCacheRecord(date: row.date, pointsAwarded: row.pointsAwarded);
  }

  Future<bool> hasCheckedIn(String date) =>
      find(date).then((CheckinCacheRecord? r) => r != null);

  Future<List<CheckinCacheRecord>> recent({int limit = 30}) async {
    final rows =
        await (select(checkinRecords)
              ..orderBy(<OrderClauseGenerator<CheckinRecords>>[
                (CheckinRecords t) => OrderingTerm.desc(t.date),
              ])
              ..limit(limit))
            .get();
    return rows
        .map(
          (r) =>
              CheckinCacheRecord(date: r.date, pointsAwarded: r.pointsAwarded),
        )
        .toList(growable: false);
  }

  Future<int> count() => checkinRecords.select().count();

  Future<int> clear() => delete(checkinRecords).go();
}
