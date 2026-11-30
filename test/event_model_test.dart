import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/events/data/announcement.dart';
import 'package:uni_tn/features/events/data/announcement_service.dart';
import 'package:uni_tn/features/events/data/campus_event.dart';
import 'package:uni_tn/features/events/data/event_service.dart';

CampusEvent _event({Timestamp? eventDate, String creatorId = 'creator-1'}) {
  return CampusEvent(
    id: 'event-1',
    title: 'Campus career fair',
    description: 'Meet recruiters on campus.',
    eventDate: eventDate,
    startTime: '10:00 AM',
    location: 'Main hall',
    university: 'UniTN',
    category: 'Career',
    creatorId: creatorId,
    creatorName: 'Alex Morgan',
    participantsCount: 12,
  );
}

void main() {
  group('CampusEvent', () {
    test('treats undated and future events as upcoming', () {
      expect(_event().isUpcoming, isTrue);
      expect(
        _event(
          eventDate: Timestamp.fromDate(
            DateTime.now().add(const Duration(days: 2)),
          ),
        ).isUpcoming,
        isTrue,
      );
    });

    test('treats old events as past', () {
      final event = _event(
        eventDate: Timestamp.fromDate(
          DateTime.now().subtract(const Duration(days: 2)),
        ),
      );
      expect(event.isUpcoming, isFalse);
      expect(event.dateTime, isNotNull);
    });

    test('only recognizes the organizer as owner', () {
      expect(_event().isOwnedBy('creator-1'), isTrue);
      expect(_event().isOwnedBy('student-1'), isFalse);
      expect(_event().isOwnedBy(null), isFalse);
    });
  });

  group('Announcement', () {
    test('only recognizes the author as owner', () {
      final announcement = Announcement(
        id: 'announcement-1',
        title: 'Library hours',
        description: 'Extended hours this week.',
        university: 'UniTN',
        category: 'Campus life',
        creatorId: 'creator-1',
        creatorName: 'Alex Morgan',
        isImportant: true,
      );

      expect(announcement.isImportant, isTrue);
      expect(announcement.isOwnedBy('creator-1'), isTrue);
      expect(announcement.isOwnedBy('student-1'), isFalse);
    });
  });

  group('Event exceptions', () {
    test('EventException uses the message for toString', () {
      const exception = EventException('Sign in to manage events.');
      expect(exception.message, 'Sign in to manage events.');
      expect(exception.toString(), 'Sign in to manage events.');
    });

    test('AnnouncementException uses the message for toString', () {
      const exception = AnnouncementException('Enter an announcement title.');
      expect(exception.message, 'Enter an announcement title.');
      expect(exception.toString(), 'Enter an announcement title.');
    });
  });
}
