import 'package:daily/core/database/app_database.dart';
import 'package:daily/features/work/data/drift_work_repository.dart';
import 'package:daily/features/work/domain/work_day.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

const _monday = '2026-12-07';
const _friday = '2026-12-04';

void main() {
  late AppDatabase db;
  late DriftWorkRepository work;

  setUp(() {
    db = openTestDb();
    work = DriftWorkRepository(db);
  });

  tearDown(() async => db.close());

  /// Every row in work_days, including soft-deleted ones.
  Future<List<WorkDayRow>> allRows() => db.select(db.workDays).get();

  group('watchDay', () {
    test('emits null for a day with no record', () async {
      expect(await work.watchDay(_monday).first, isNull);
    });

    test('emits the record after setArrival, then updates after setDeparture',
        () async {
      final arrived = work.watchDay(_monday).firstWhere((d) => d?.arrivedAt != null);
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      expect((await arrived)!.arrivedAt, DateTime.utc(2026, 12, 7, 6));

      final left = work.watchDay(_monday).firstWhere((d) => d?.leftAt != null);
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      expect((await left)!.leftAt, DateTime.utc(2026, 12, 7, 15));
    });

    test('a different day key does not see the record', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      expect(await work.watchDay(_friday).first, isNull);
    });
  });

  group('setArrival / setDeparture upsert', () {
    test('setArrival creates a live row with the arrival in UTC', () async {
      final local = DateTime(2026, 12, 7, 9, 0);
      await work.setArrival(_monday, local);
      final day = await work.watchDay(_monday).first;
      expect(day, isNotNull);
      expect(day!.dateKey, _monday);
      expect(day.arrivedAt!.isUtc, isTrue);
      expect(day.arrivedAt, local.toUtc());
      expect(day.leftAt, isNull);
      expect(day.deletedAt, isNull);
      expect(day.createdAt.isUtc, isTrue);
      expect(day.updatedAt.isUtc, isTrue);
    });

    test('a second setArrival updates the same row (one live row per dateKey)',
        () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      final first = (await work.watchDay(_monday).first)!;
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 7));
      final second = (await work.watchDay(_monday).first)!;

      expect(second.id, first.id);
      expect(second.arrivedAt, DateTime.utc(2026, 12, 7, 7));
      expect((await allRows()).length, 1);
    });

    test('setDeparture alone creates a record with null arrival', () async {
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      final day = (await work.watchDay(_monday).first)!;
      expect(day.arrivedAt, isNull);
      expect(day.leftAt, DateTime.utc(2026, 12, 7, 15));
    });

    test('setArrival after setDeparture keeps the departure', () async {
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      final day = (await work.watchDay(_monday).first)!;
      expect(day.arrivedAt, DateTime.utc(2026, 12, 7, 6));
      expect(day.leftAt, DateTime.utc(2026, 12, 7, 15));
      expect((await allRows()).length, 1);
    });

    test('setDeparture after setArrival keeps the arrival', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      final day = (await work.watchDay(_monday).first)!;
      expect(day.arrivedAt, DateTime.utc(2026, 12, 7, 6));
      expect(day.leftAt, DateTime.utc(2026, 12, 7, 15));
    });

    test('concurrent setArrival and setDeparture still give one live row',
        () async {
      await Future.wait([
        work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6)),
        work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15)),
      ]);
      final rows = await allRows();
      expect(rows.length, 1, reason: 'no duplicate row for the same day');
      expect(rows.single.arrivedAt, DateTime.utc(2026, 12, 7, 6));
      expect(rows.single.leftAt, DateTime.utc(2026, 12, 7, 15));
    });

    test('different days get different rows', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.setArrival(_friday, DateTime.utc(2026, 12, 4, 6));
      expect((await allRows()).length, 2);
      expect((await work.watchDay(_friday).first)!.arrivedAt,
          DateTime.utc(2026, 12, 4, 6));
    });

    test('UTC input stays the same instant regardless of how it was built',
        () async {
      // Same instant expressed as UTC and as a local value in the test zone.
      final instant = DateTime.utc(2026, 12, 7, 6, 30);
      await work.setArrival(_monday, instant.toLocal());
      final day = (await work.watchDay(_monday).first)!;
      expect(day.arrivedAt!.isUtc, isTrue);
      expect(day.arrivedAt!.millisecondsSinceEpoch,
          instant.millisecondsSinceEpoch);
    });
  });

  group('clearDeparture', () {
    test('clears leftAt and keeps arrivedAt', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      await work.clearDeparture(_monday);
      final day = (await work.watchDay(_monday).first)!;
      expect(day.leftAt, isNull);
      expect(day.arrivedAt, DateTime.utc(2026, 12, 7, 6));
      expect(day.deletedAt, isNull);
    });

    test('is a no-op when there is no record (creates nothing)', () async {
      await work.clearDeparture(_monday);
      expect(await allRows(), isEmpty);
      expect(await work.watchDay(_monday).first, isNull);
    });

    test('is a no-op on a soft-deleted day (does not resurrect it)', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.clearDay(_monday);
      await work.clearDeparture(_monday);
      expect(await work.watchDay(_monday).first, isNull);
      expect((await allRows()).length, 1);
    });
  });

  group('clearDay', () {
    test('soft-deletes the record: watchDay emits null, raw row kept', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.clearDay(_monday);
      expect(await work.watchDay(_monday).first, isNull);
      final rows = await allRows();
      expect(rows.length, 1);
      expect(rows.single.deletedAt, isNotNull);
    });

    test('is a no-op when there is no record', () async {
      await work.clearDay(_monday);
      expect(await allRows(), isEmpty);
    });

    test('setArrival after clearDay creates a new live row with a new id',
        () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      final old = (await allRows()).single;
      await work.clearDay(_monday);
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 8));

      final live = (await work.watchDay(_monday).first)!;
      expect(live.id, isNot(old.id));
      expect(live.arrivedAt, DateTime.utc(2026, 12, 7, 8));
      expect((await allRows()).length, 2);
    });

    test('clearDay only affects its own day', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.setArrival(_friday, DateTime.utc(2026, 12, 4, 6));
      await work.clearDay(_monday);
      expect(await work.watchDay(_friday).first, isNotNull);
    });
  });

  group('watchAll', () {
    test('empty database emits an empty list', () async {
      expect(await work.watchAll().first, isEmpty);
    });

    test('excludes soft-deleted days and orders by dateKey ascending', () async {
      await work.setArrival('2026-12-09', DateTime.utc(2026, 12, 9, 6));
      await work.setArrival('2026-12-01', DateTime.utc(2026, 12, 1, 6));
      await work.setArrival('2026-12-31', DateTime.utc(2026, 12, 31, 6));
      await work.clearDay('2026-12-09');

      final all = await work.watchAll().first;
      expect(all.map((d) => d.dateKey), ['2026-12-01', '2026-12-31']);
    });

    test('year boundary keys sort correctly', () async {
      await work.setArrival('2027-01-01', DateTime.utc(2027, 1, 1, 6));
      await work.setArrival('2026-12-31', DateTime.utc(2026, 12, 31, 6));
      final all = await work.watchAll().first;
      expect(all.map((d) => d.dateKey), ['2026-12-31', '2027-01-01']);
    });
  });

  group('WorkDay model', () {
    test('copyWith can clear nullable instants via the closure form', () {
      final d = WorkDay(
        id: 'x',
        dateKey: _monday,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        arrivedAt: DateTime.utc(2026, 12, 7, 6),
        leftAt: DateTime.utc(2026, 12, 7, 15),
      );
      final cleared = d.copyWith(leftAt: () => null);
      expect(cleared.leftAt, isNull);
      expect(cleared.arrivedAt, d.arrivedAt);
    });
  });
}
