import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/notifications/data/app_notification.dart';

void main() {
  group('NotificationFeed', () {
    test('counts only unread notifications', () {
      const feed = NotificationFeed(
        notifications: [
          AppNotification(
            id: 'a',
            type: AppNotificationType.announcement,
            title: 'A',
            body: 'A body',
            relatedId: 'a',
          ),
          AppNotification(
            id: 'b',
            type: AppNotificationType.event,
            title: 'B',
            body: 'B body',
            relatedId: 'b',
          ),
        ],
        readIds: {'a'},
      );

      expect(feed.unreadCount, 1);
    });
  });

  group('AppNotification.relativeTime', () {
    final now = DateTime(2026, 11, 30, 12);

    test('formats recent and older timestamps', () {
      expect(
        AppNotification.relativeTime(
          now.subtract(const Duration(minutes: 5)),
          now: now,
        ),
        '5m ago',
      );
      expect(
        AppNotification.relativeTime(
          now.subtract(const Duration(hours: 3)),
          now: now,
        ),
        '3h ago',
      );
      expect(
        AppNotification.relativeTime(
          now.subtract(const Duration(days: 2)),
          now: now,
        ),
        '2d ago',
      );
      expect(AppNotification.relativeTime(null, now: now), '');
    });
  });
}
