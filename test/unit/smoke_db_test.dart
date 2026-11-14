import 'package:daily/features/calendar/data/drift_events_repository.dart';
import 'package:daily/features/calendar/domain/event.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

void main() {
  test('in-memory drift database opens and round-trips one event', () async {
    final db = openTestDb();
    addTearDown(db.close);
    final repo = DriftEventsRepository(db);
    final e = await repo.add(
      title: 'Smoke',
      type: EventType.event,
      date: '2024-05-10',
    );
    expect(e.title, 'Smoke');
    expect(e.id, isNotEmpty);
  });
}
