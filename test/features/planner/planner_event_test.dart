import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/planner/data/planner_event.dart';

void main() {
  test('PlannerEvent identifies task types', () {
    final assignment = PlannerEvent(
      id: 'a1',
      title: 'Problem set',
      type: 'Assignment',
      location: 'Online',
      start: DateTime(2026, 11, 30, 17),
    );
    final lecture = PlannerEvent(
      id: 'l1',
      title: 'Lecture',
      type: 'Lecture',
      location: 'Room 1',
      start: DateTime(2026, 11, 30, 9),
    );

    expect(assignment.isTask, isTrue);
    expect(lecture.isTask, isFalse);
  });

  test('toMap stores Firestore timestamps and the event id', () {
    final start = DateTime(2026, 11, 30, 9);
    final event = PlannerEvent(
      id: '',
      title: 'Study block',
      type: 'Personal',
      location: 'Library',
      start: start,
      end: start.add(const Duration(hours: 1)),
    );

    final map = event.toMap(eventId: 'event-1');

    expect(map['eventId'], 'event-1');
    expect(map['title'], 'Study block');
    expect(map['start'], isNotNull);
    expect(map['end'], isNotNull);
    expect(map['isCompleted'], isFalse);
  });
}
