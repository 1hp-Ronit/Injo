import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'check_in_dao.dart';

part 'app_database.g.dart';

@TableIndex(name: 'idx_check_ins_local_date', columns: {#localDate})
class CheckIns extends Table {
  TextColumn get id => text()();
  TextColumn get content => text()();
  IntColumn get mood => integer().nullable()();
  IntColumn get createdAt => integer()();
  TextColumn get localDate => text()();
  IntColumn get updatedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [CheckIns], daos: [CheckInDao])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'injo'));

  @override
  int get schemaVersion => 1;
}
