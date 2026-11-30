import 'package:cloud_firestore/cloud_firestore.dart';

import '../../events/data/announcement.dart';
import '../../events/data/campus_event.dart';

enum AppNotificationType { announcement, event }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.relatedId,
    this.createdAt,
    this.imageUrl,
  });

  final String id;
  final AppNotificationType type;
  final String title;
  final String body;
  final String relatedId;
  final Timestamp? createdAt;
  final String? imageUrl;

  DateTime? get dateTime => createdAt?.toDate();

  factory AppNotification.fromAnnouncement(Announcement announcement) {
    return AppNotification(
      id: 'announcement_${announcement.id}',
      type: AppNotificationType.announcement,
      title: announcement.title,
      body: announcement.isImportant
          ? 'Important announcement • ${announcement.description}'
          : announcement.description,
      relatedId: announcement.id,
      createdAt: announcement.createdAt,
      imageUrl: announcement.imageUrl,
    );
  }

  factory AppNotification.fromEvent(CampusEvent event) {
    final when = event.dateTime != null
        ? '${event.dateTime} • ${event.startTime}'
        : event.startTime;
    final locationText = event.location.trim().isEmpty
        ? 'Campus'
        : event.location;
    return AppNotification(
      id: 'event_${event.id}',
      type: AppNotificationType.event,
      title: event.title,
      body: 'Event at $locationText${when.isEmpty ? '' : ' • $when'}',
      relatedId: event.id,
      createdAt: event.createdAt,
      imageUrl: event.imageUrl,
    );
  }

  static String relativeTime(DateTime? time, {DateTime? now}) {
    if (time == null) return '';
    final reference = now ?? DateTime.now();
    final difference = reference.difference(time);
    if (difference.isNegative) return 'Just now';
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${difference.inDays ~/ 7}w ago';
  }
}

class NotificationFeed {
  const NotificationFeed({
    this.notifications = const <AppNotification>[],
    this.readIds = const <String>{},
  });

  final List<AppNotification> notifications;
  final Set<String> readIds;

  int get unreadCount =>
      notifications.where((notification) => !isRead(notification)).length;

  bool isRead(AppNotification notification) =>
      readIds.contains(notification.id);
}
