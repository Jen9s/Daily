import 'package:daily/core/database/app_database.dart';
import 'package:daily/features/work/data/drift_work_repository.dart';
import 'package:daily/features/work/domain/work_break.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

const _monday = '2026-12-07';
const _friday = '2026-12-04';

/// Lets drift's watch streams deliver pending emissions.
Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  late AppDatabase db;
  late DriftWorkRepository work;

  setUp(() {
    db = openTestDb();
    work = DriftWorkRepository(db);
  });

  tearDown(() async => db.close());

  /// Every row in work_breaks, including soft-deleted ones.
  Future<List<WorkBreakRow>> allBreakRows() => db.select(db.workBreaks).get();

  Future<void> arriveMonday() =>
      work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));

  group('startBreak no-op rules', () {
    test('no record for the day: nothing is created', () async {
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      expect(await allBreakRows(), isEmpty);
      expect(await work.watchBreaks(_monday).first, isEmpty);
    });

    test('departure without arrival: no-op', () async {
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      expect(await allBreakRows(), isEmpty);
    });

    test('after departure: no-op', () async {
      await arriveMonday();
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 16));
      expect(await allBreakRows(), isEmpty);
    });

    test('second start while a break is open is ignored', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 10));
      final rows = await allBreakRows();
      expect(rows.length, 1);
      expect(rows.single.startAt, DateTime.utc(2026, 12, 7, 9));
      expect(rows.single.endAt, isNull);
    });

    test('after the open break is ended, a new break can start', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 10));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 10));
      final live = await work.watchBreaks(_monday).first;
      expect(live.length, 2);
      expect(live.where((b) => b.isOpen).length, 1);
      expect(live.last.startAt, DateTime.utc(2026, 12, 7, 10));
    });

    test('soft-deleted day: no-op', () async {
      await arriveMonday();
      await work.clearDay(_monday);
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      expect(await work.watchBreaks(_monday).first, isEmpty);
      expect(await allBreakRows(), isEmpty);
    });

    test('after clearDeparture the day is open again and a break can start',
        () async {
      await arriveMonday();
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      await work.clearDeparture(_monday);
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 16));
      expect((await work.watchBreaks(_monday).first).single.isOpen, isTrue);
    });

    test('an open break on another day does not block this day', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.setArrival(_friday, DateTime.utc(2026, 12, 4, 6));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.startBreak(_friday, DateTime.utc(2026, 12, 4, 9));
      expect((await work.watchBreaks(_monday).first).single.isOpen, isTrue);
      expect((await work.watchBreaks(_friday).first).single.isOpen, isTrue);
    });

    test('after the open break is removed, a new break can start', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      final id = (await allBreakRows()).single.id;
      await work.removeBreak(id);
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 10));
      final live = await work.watchBreaks(_monday).first;
      expect(live.length, 1);
      expect(live.single.startAt, DateTime.utc(2026, 12, 7, 10));
      expect(live.single.isOpen, isTrue);
    });
  });

  group('endBreak', () {
    test('closes the open break at the given instant', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 20));
      final b = (await work.watchBreaks(_monday).first).single;
      expect(b.isOpen, isFalse);
      expect(b.endAt, DateTime.utc(2026, 12, 7, 9, 20));
    });

    test('with no open break: no-op, no error, closed break unchanged', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 20));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 11));
      final b = (await work.watchBreaks(_monday).first).single;
      expect(b.endAt, DateTime.utc(2026, 12, 7, 9, 20));
    });

    test('with no open break and no record: no-op, no error', () async {
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      expect(await allBreakRows(), isEmpty);
    });

    test('end earlier than start is clamped to start', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 8, 50));
      final b = (await work.watchBreaks(_monday).first).single;
      expect(b.endAt, DateTime.utc(2026, 12, 7, 9));
      expect(b.endAt!.isBefore(b.startAt), isFalse);
    });

    test('only ends the open break of its own day', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.setArrival(_friday, DateTime.utc(2026, 12, 4, 6));
      await work.startBreak(_friday, DateTime.utc(2026, 12, 4, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 5));
      expect((await work.watchBreaks(_friday).first).single.isOpen, isTrue);
    });
  });

  group('setDeparture closes an open break', () {
    test('open break ends at the departure instant', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 12));
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      final b = (await work.watchBreaks(_monday).first).single;
      expect(b.isOpen, isFalse);
      expect(b.endAt, DateTime.utc(2026, 12, 7, 15));
    });

    test('departure earlier than the break start: end clamped to start', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 12));
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 11));
      final b = (await work.watchBreaks(_monday).first).single;
      expect(b.endAt, DateTime.utc(2026, 12, 7, 12));
    });

    test('closed breaks keep their end; only the open one is closed', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 10));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 10));
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 17));
      final breaks = await work.watchBreaks(_monday).first;
      expect(breaks.length, 2);
      expect(breaks[0].endAt, DateTime.utc(2026, 12, 7, 9, 10));
      expect(breaks[1].endAt, DateTime.utc(2026, 12, 7, 17));
    });

    test('departure with no open break creates no break rows', () async {
      await arriveMonday();
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      expect(await allBreakRows(), isEmpty);
    });

    test('departure does not close a break on another day', () async {
      await work.setArrival(_friday, DateTime.utc(2026, 12, 4, 6));
      await work.startBreak(_friday, DateTime.utc(2026, 12, 4, 12));
      await arriveMonday();
      await work.setDeparture(_monday, DateTime.utc(2026, 12, 7, 15));
      expect((await work.watchBreaks(_friday).first).single.isOpen, isTrue);
    });
  });

  group('removeBreak', () {
    test('soft-deletes: hidden from watchBreaks, raw row kept with deletedAt', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 10));
      final id = (await allBreakRows()).single.id;

      await work.removeBreak(id);

      expect(await work.watchBreaks(_monday).first, isEmpty);
      final raw = await allBreakRows();
      expect(raw.length, 1);
      expect(raw.single.deletedAt, isNotNull);
    });

    test('removes only the given break', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 10));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 11));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 11, 5));
      final first = (await allBreakRows()).first.id;

      await work.removeBreak(first);

      final live = await work.watchBreaks(_monday).first;
      expect(live.length, 1);
      expect(live.single.startAt, DateTime.utc(2026, 12, 7, 11));
    });

    test('unknown id: no error, nothing changes', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.removeBreak('does-not-exist');
      expect((await work.watchBreaks(_monday).first).length, 1);
    });

    test('second removal keeps the original deletedAt', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      final id = (await allBreakRows()).single.id;
      await work.removeBreak(id);
      final firstDeletedAt = (await allBreakRows()).single.deletedAt;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await work.removeBreak(id);
      expect((await allBreakRows()).single.deletedAt, firstDeletedAt);
    });
  });

  group('clearDay', () {
    test('soft-deletes the day breaks: watchBreaks empty, raw rows deletedAt set',
        () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 10));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 11));

      await work.clearDay(_monday);

      expect(await work.watchBreaks(_monday).first, isEmpty);
      final raw = await allBreakRows();
      expect(raw.length, 2);
      expect(raw.every((r) => r.deletedAt != null), isTrue);
    });

    test('leaves the breaks of other days alone', () async {
      await arriveMonday();
      await work.setArrival(_friday, DateTime.utc(2026, 12, 4, 6));
      await work.startBreak(_friday, DateTime.utc(2026, 12, 4, 9));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));

      await work.clearDay(_monday);

      final friday = await work.watchBreaks(_friday).first;
      expect(friday.single.isOpen, isTrue);
    });

    test('with no record: no-op', () async {
      await work.clearDay(_monday);
      expect(await allBreakRows(), isEmpty);
    });
  });

  group('watchBreaks', () {
    test('empty day emits an empty list', () async {
      expect(await work.watchBreaks(_monday).first, isEmpty);
    });

    test('orders by startAt ascending even when inserted out of order', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 12));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 12, 10));
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 10));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 10, 5));

      final list = await work.watchBreaks(_monday).first;
      expect(list.map((b) => b.startAt), [
        DateTime.utc(2026, 12, 7, 10),
        DateTime.utc(2026, 12, 7, 12),
      ]);
    });

    test('only lists breaks of its own dateKey', () async {
      await work.setArrival(_monday, DateTime.utc(2026, 12, 7, 6));
      await work.setArrival(_friday, DateTime.utc(2026, 12, 4, 6));
      await work.startBreak(_friday, DateTime.utc(2026, 12, 4, 9));
      expect(await work.watchBreaks(_monday).first, isEmpty);
    });

    test('re-emits after startBreak and after endBreak', () async {
      await arriveMonday();
      final seen = <List<WorkBreak>>[];
      final sub = work.watchBreaks(_monday).listen(seen.add);
      await _settle();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await _settle();
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 10));
      await _settle();
      await sub.cancel();

      expect(seen.first, isEmpty);
      expect(seen.any((l) => l.length == 1 && l.single.isOpen), isTrue,
          reason: 'open break emitted');
      expect(seen.last.single.isOpen, isFalse);
      expect(seen.last.single.endAt, DateTime.utc(2026, 12, 7, 9, 10));
    });

    test('re-emits without the break after removeBreak', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      final id = (await allBreakRows()).single.id;
      final seen = <List<WorkBreak>>[];
      final sub = work.watchBreaks(_monday).listen(seen.add);
      await _settle();
      await work.removeBreak(id);
      await _settle();
      await sub.cancel();
      expect(seen.last, isEmpty);
    });
  });

  group('UTC storage', () {
    test('startBreak given a local DateTime stores the same UTC instant', () async {
      final local = DateTime(2026, 12, 7, 9, 30);
      await arriveMonday();
      await work.startBreak(_monday, local);
      final b = (await work.watchBreaks(_monday).first).single;
      expect(b.startAt.isUtc, isTrue);
      expect(b.startAt.millisecondsSinceEpoch, local.millisecondsSinceEpoch);
    });

    test('endBreak and setDeparture store UTC instants', () async {
      final startLocal = DateTime(2026, 12, 7, 9);
      final endLocal = DateTime(2026, 12, 7, 10, 15);
      await arriveMonday();
      await work.startBreak(_monday, startLocal);
      await work.endBreak(_monday, endLocal);
      var b = (await work.watchBreaks(_monday).first).single;
      expect(b.endAt!.isUtc, isTrue);
      expect(b.endAt!.millisecondsSinceEpoch, endLocal.millisecondsSinceEpoch);

      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 11));
      final departLocal = DateTime(2026, 12, 7, 17);
      await work.setDeparture(_monday, departLocal);
      final closed = (await work.watchBreaks(_monday).first).last;
      expect(closed.endAt!.isUtc, isTrue);
      expect(closed.endAt!.millisecondsSinceEpoch,
          departLocal.millisecondsSinceEpoch);
    });

    test('createdAt and updatedAt are UTC on new and updated breaks', () async {
      await arriveMonday();
      await work.startBreak(_monday, DateTime.utc(2026, 12, 7, 9));
      await work.endBreak(_monday, DateTime.utc(2026, 12, 7, 9, 10));
      final b = (await work.watchBreaks(_monday).first).single;
      expect(b.createdAt.isUtc, isTrue);
      expect(b.updatedAt.isUtc, isTrue);
      expect(b.deletedAt, isNull);
    });
  });
}
