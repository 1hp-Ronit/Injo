import 'package:drift/drift.dart';

import 'app_database.dart';

part 'check_in_dao.g.dart';

@DriftAccessor(tables: [CheckIns])
class CheckInDao extends DatabaseAccessor<AppDatabase> with _$CheckInDaoMixin {
  CheckInDao(super.db);

  Stream<List<CheckIn>> watchForDate(String localDate) {
    return (select(checkIns)
          ..where((t) => t.localDate.equals(localDate))
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Stream<List<CheckIn>> watchBeforeDate(String beforeLocalDate) {
    return (select(checkIns)
          ..where((t) => t.localDate.isSmallerThanValue(beforeLocalDate))
          ..orderBy([
            (t) => OrderingTerm.desc(t.localDate),
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Future<List<CheckIn>> getForDate(String localDate) {
    return (select(checkIns)
          ..where((t) => t.localDate.equals(localDate))
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
  }

  Future<List<CheckIn>> getAllOrdered() {
    return (select(checkIns)
          ..orderBy([
            (t) => OrderingTerm.desc(t.localDate),
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
  }

  Future<CheckIn?> getById(String id) {
    return (select(checkIns)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<bool> hasCheckInOnDateBefore({
    required String localDate,
    required int cutoffEpochMs,
  }) async {
    final row = await (select(checkIns)
          ..where(
            (t) =>
                t.localDate.equals(localDate) &
                t.createdAt.isSmallerThanValue(cutoffEpochMs),
          )
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  Future<void> insertEntry(CheckInsCompanion entry) {
    return into(checkIns).insert(entry);
  }

  Future<int> updateEntry({
    required String id,
    required String content,
    required int? mood,
    required int createdAt,
    required String localDate,
    required int updatedAt,
  }) {
    return (update(checkIns)..where((t) => t.id.equals(id))).write(
      CheckInsCompanion(
        content: Value(content),
        mood: Value(mood),
        createdAt: Value(createdAt),
        localDate: Value(localDate),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<int> deleteEntry(String id) {
    return (delete(checkIns)..where((t) => t.id.equals(id))).go();
  }
}
