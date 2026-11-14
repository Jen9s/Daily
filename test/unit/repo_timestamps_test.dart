import 'package:daily/core/database/app_database.dart';
import 'package:daily/features/calendar/data/drift_events_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

void main() {
  late AppDatabase db;
  late DriftEventsRepository events;

  setUp(() {
    db = openTestDb();
    events = DriftEventsRepository(db);
  });

  tearDown(() async => db.close());

  test('stored timestamps keep millisecond precision', () async {
    // Drift's default DateTime column stores whole seconds. If this fails, two
    // writes in the same second get identical updatedAt values, which weakens
    // the "newest wins" ordering that sync will rely on.
    final t = DateTime.utc(2024, 1, 1, 0, 0, 0, 123);
    await db.into(db.events).insert(EventsCompanion.insert(
          id: 'ms-test',
          createdAt: t,
          updatedAt: t,
          title: 'p',
          type: 'event',
          date: '2024-05-10',
          repeat: 'none',
        ));
    final e = (await events.watchAll().first).single;
    expect(e.createdAt.millisecond, 123);
    expect(e.createdAt.isUtc, isTrue);
  });

  test('a timestamp written as UTC reads back as the same instant', () async {
    final t = DateTime.utc(2024, 6, 15, 12, 30);
    await db.into(db.events).insert(EventsCompanion.insert(
          id: 'utc-test',
          createdAt: t,
          updatedAt: t,
          title: 'p',
          type: 'event',
          date: '2024-05-10',
          repeat: 'none',
          time: const Value('12:30'),
        ));
    final e = (await events.watchAll().first).single;
    expect(e.createdAt.isAtSameMomentAs(t), isTrue);
    expect(e.createdAt.toUtc().hour, 12);
  });
}
