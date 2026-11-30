import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/notifications/data/app_notification.dart';
import 'package:uni_tn/features/notifications/data/notification_service.dart';
import 'package:uni_tn/features/notifications/presentation/pages/notifications_page.dart';

void main() {
  testWidgets('Notifications page shows unread items and marks all read', (
    tester,
  ) async {
    final service = _FakeNotificationService();
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: NotificationsPage(service: service)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Important announcement'), findsOneWidget);
    expect(find.text('Club fair'), findsOneWidget);
    expect(
      find.byKey(const Key('notification_tile_announcement_a1')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('notifications_mark_all_read')));
    await tester.pumpAndSettle();
    expect(service.markedAll, contains('announcement_a1'));
    expect(service.markedAll, contains('event_e1'));
  });
}

class _FakeNotificationService extends NotificationService {
  @override
  String? get currentUserId => 'test-uid';

  final List<String> markedAll = <String>[];

  @override
  Stream<NotificationFeed> watchFeed(String uid) {
    return Stream.value(
      NotificationFeed(
        notifications: [
          AppNotification(
            id: 'announcement_a1',
            type: AppNotificationType.announcement,
            title: 'Important announcement',
            body: 'Campus closure update',
            relatedId: 'a1',
          ),
          AppNotification(
            id: 'event_e1',
            type: AppNotificationType.event,
            title: 'Club fair',
            body: 'Student center',
            relatedId: 'e1',
          ),
        ],
      ),
    );
  }

  @override
  Future<void> markAllAsRead(
    String uid,
    Iterable<String> notificationIds,
  ) async {
    markedAll.addAll(notificationIds);
  }
}
