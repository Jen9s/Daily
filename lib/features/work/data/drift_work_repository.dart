import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/ids.dart';
import '../domain/work_day.dart';
import '../domain/work_repository.dart';

class DriftWorkRepository implements WorkRepository {
  DriftWorkRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<WorkDay?> watchDay(String dateKey) {
    final query = _db.select(_db.workDays)
      ..where((t) => t.dateKey.equals(dateKey) & t.deletedAt.isNull())
      ..limit(1);
    return query.watchSingleOrNull().map((r) => r == null ? null : _toDomain(r));
  }

  @override
  Stream<List<WorkDay>> watchAll() {
    final query = _db.select(_db.workDays)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.dateKey)]);
    return query.watch().map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  @override
  Future<void> setArrival(String dateKey, DateTime at) {
    return _upsert(dateKey, arrivedAt: at.toUtc());
  }

  @override
  Future<void> setDeparture(String dateKey, DateTime at) {
    return _upsert(dateKey, leftAt: at.toUtc());
  }

  @override
  Future<void> clearDeparture(String dateKey) {
    return _db.transaction(() async {
      final now = nowUtc();
      await (_db.update(_db.workDays)
            ..where((t) => t.dateKey.equals(dateKey) & t.deletedAt.isNull()))
          .write(WorkDaysCompanion(leftAt: const Value(null), updatedAt: Value(now)));
    });
  }

  @override
  Future<void> clearDay(String dateKey) {
    return _db.transaction(() async {
      final now = nowUtc();
      await (_db.update(_db.workDays)
            ..where((t) => t.dateKey.equals(dateKey) & t.deletedAt.isNull()))
          .write(WorkDaysCompanion(deletedAt: Value(now), updatedAt: Value(now)));
    });
  }

  /// Writes one field of the live record for [dateKey], inserting it if absent.
  Future<void> _upsert(String dateKey, {DateTime? arrivedAt, DateTime? leftAt}) {
    return _db.transaction(() async {
      final now = nowUtc();
      final existing = await (_db.select(_db.workDays)
            ..where((t) => t.dateKey.equals(dateKey) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (existing != null) {
        await (_db.update(_db.workDays)..where((t) => t.id.equals(existing.id))).write(
          WorkDaysCompanion(
            arrivedAt: arrivedAt != null ? Value(arrivedAt) : const Value.absent(),
            leftAt: leftAt != null ? Value(leftAt) : const Value.absent(),
            updatedAt: Value(now),
          ),
        );
      } else {
        await _db.into(_db.workDays).insert(
              WorkDaysCompanion.insert(
                id: newId(),
                createdAt: now,
                updatedAt: now,
                dateKey: dateKey,
                arrivedAt: Value<DateTime?>(arrivedAt),
                leftAt: Value<DateTime?>(leftAt),
              ),
            );
      }
    });
  }

  WorkDay _toDomain(WorkDayRow r) {
    return WorkDay(
      id: r.id,
      dateKey: r.dateKey,
      arrivedAt: r.arrivedAt?.toUtc(),
      leftAt: r.leftAt?.toUtc(),
      createdAt: r.createdAt.toUtc(),
      updatedAt: r.updatedAt.toUtc(),
      deletedAt: r.deletedAt?.toUtc(),
    );
  }
}
