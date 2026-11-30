import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../events/data/announcement_service.dart';
import '../../../events/data/event_service.dart';
import '../../../events/presentation/pages/events_page.dart';
import '../../data/app_notification.dart';
import '../../data/notification_service.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    super.key,
    this.service,
    this.announcementService,
    this.eventService,
  });

  final NotificationService? service;
  final AnnouncementService? announcementService;
  final EventService? eventService;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late final NotificationService _service =
      widget.service ?? NotificationService();
  late final AnnouncementService _announcements =
      widget.announcementService ?? AnnouncementService();
  late final EventService _events = widget.eventService ?? EventService();

  @override
  Widget build(BuildContext context) {
    final uid = _service.currentUserId;
    if (uid == null || uid.trim().isEmpty) {
      return Scaffold(
        key: const Key('notifications_page'),
        appBar: AppBar(title: const Text('Notifications')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Sign in to view your notifications.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return StreamBuilder<NotificationFeed>(
      stream: _service.watchFeed(uid),
      builder: (context, snapshot) {
        final feed = snapshot.data ?? const NotificationFeed();
        return Scaffold(
          key: const Key('notifications_page'),
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              IconButton(
                key: const Key('notifications_mark_all_read'),
                tooltip: 'Mark all as read',
                onPressed: feed.unreadCount == 0
                    ? null
                    : () => _markAllRead(uid, feed),
                icon: const Icon(Icons.done_all),
              ),
            ],
          ),
          body: _buildBody(context, snapshot, feed, uid),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<NotificationFeed> snapshot,
    NotificationFeed feed,
    String uid,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Could not load notifications: ${snapshot.error}',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (feed.notifications.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            "You're all caught up. New announcements and events will appear here.",
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: feed.notifications.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final notification = feed.notifications[index];
        final isRead = feed.isRead(notification);
        return Card(
          child: ListTile(
            key: Key('notification_tile_${notification.id}'),
            leading: CircleAvatar(
              backgroundColor: isRead
                  ? AppColors.surfaceSoft
                  : AppColors.primaryContainer,
              child: Icon(
                notification.type == AppNotificationType.announcement
                    ? Icons.campaign_outlined
                    : Icons.event_outlined,
                color: isRead ? AppColors.textSecondary : AppColors.primary,
              ),
            ),
            title: Text(
              notification.title,
              style: TextStyle(
                fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  notification.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  AppNotification.relativeTime(notification.dateTime),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            isThreeLine: true,
            trailing: isRead
                ? null
                : Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
            onTap: () => _openNotification(uid, notification),
          ),
        );
      },
    );
  }

  Future<void> _markAllRead(String uid, NotificationFeed feed) async {
    try {
      await _service.markAllAsRead(
        uid,
        feed.notifications
            .where((notification) => !feed.isRead(notification))
            .map((notification) => notification.id),
      );
    } on Object catch (error) {
      _showMessage('Could not update notifications. $error');
    }
  }

  Future<void> _openNotification(
    String uid,
    AppNotification notification,
  ) async {
    try {
      await _service.markAsRead(uid, notification.id);
    } on Object catch (error) {
      _showMessage('Could not mark notification as read. $error');
    }

    if (!mounted) return;
    if (notification.type == AppNotificationType.announcement) {
      final announcement = await _announcements.getAnnouncement(
        notification.relatedId,
      );
      if (!mounted) return;
      if (announcement == null) {
        _showMessage('This announcement is no longer available.');
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AnnouncementDetailPage(
            announcement: announcement,
            service: _announcements,
          ),
        ),
      );
      return;
    }

    final event = await _events.getEvent(notification.relatedId);
    if (!mounted) return;
    if (event == null) {
      _showMessage('This event is no longer available.');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EventDetailPage(event: event, service: _events),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }
}
