import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/services/campus_profile_service.dart';
import '../../events/data/announcement_service.dart';
import '../../events/data/event_service.dart';
import 'app_notification.dart';

class NotificationException implements Exception {
  const NotificationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NotificationService {
  final CampusProfileService _profiles = CampusProfileService();
  final AnnouncementService _announcements = AnnouncementService();
  final EventService _events = EventService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _profiles.authStateChanges;

  String? get currentUserId => _profiles.currentUserId;

  CollectionReference<Map<String, dynamic>> _readCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('notificationReads');

  Stream<NotificationFeed> watchFeed(String uid) {
    if (uid.trim().isEmpty) {
      return Stream<NotificationFeed>.value(const NotificationFeed());
    }

    try {
      final announcementStream = _safeStream(_announcements.watchAnnouncements);
      final eventStream = _safeStream(_events.watchEvents);
      final readStream = _safeStream(() => _readCollection(uid).snapshots());

      return Stream<NotificationFeed>.multi((controller) {
        final subscriptions = <StreamSubscription<Object?>>[];
        List<AppNotification> notifications = const <AppNotification>[];
        Set<String> readIds = const <String>{};

        void emit() {
          if (controller.isClosed) return;
          final sorted = [...notifications]
            ..sort((a, b) {
              final aMillis = a.createdAt?.millisecondsSinceEpoch ?? 0;
              final bMillis = b.createdAt?.millisecondsSinceEpoch ?? 0;
              return bMillis.compareTo(aMillis);
            });
          controller.add(
            NotificationFeed(
              notifications: List<AppNotification>.unmodifiable(sorted),
              readIds: Set<String>.unmodifiable(readIds),
            ),
          );
        }

        void onError(Object error, StackTrace stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        }

        subscriptions.add(
          announcementStream.listen((announcements) {
            notifications = [
              ...notifications.where(
                (n) => n.type != AppNotificationType.announcement,
              ),
              ...announcements.map(AppNotification.fromAnnouncement),
            ];
            emit();
          }, onError: onError),
        );

        subscriptions.add(
          eventStream.listen((events) {
            notifications = [
              ...notifications.where(
                (n) => n.type != AppNotificationType.event,
              ),
              ...events.map(AppNotification.fromEvent),
            ];
            emit();
          }, onError: onError),
        );

        subscriptions.add(
          readStream.listen((snapshot) {
            readIds = snapshot.docs.map((doc) => doc.id).toSet();
            emit();
          }, onError: onError),
        );

        controller.onCancel = () async {
          for (final subscription in subscriptions) {
            await subscription.cancel();
          }
        };
      });
    } on Object catch (error) {
      return Stream<NotificationFeed>.error(error);
    }
  }

  Stream<int> watchUnreadCount(String uid) =>
      watchFeed(uid).map((feed) => feed.unreadCount).distinct();

  Future<void> markAsRead(String uid, String notificationId) async {
    final ownerUid = _requireUid(uid);
    try {
      await _readCollection(ownerUid)
          .doc(notificationId)
          .set(<String, Object?>{'readAt': FieldValue.serverTimestamp()});
    } on Object catch (error) {
      throw NotificationException(
        'Could not mark notification as read. $error',
      );
    }
  }

  Future<void> markAllAsRead(
    String uid,
    Iterable<String> notificationIds,
  ) async {
    final ownerUid = _requireUid(uid);
    final ids = notificationIds.toSet();
    if (ids.isEmpty) return;

    try {
      final batch = _firestore.batch();
      for (final id in ids) {
        batch.set(_readCollection(ownerUid).doc(id), <String, Object?>{
          'readAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } on Object catch (error) {
      throw NotificationException('Could not update notifications. $error');
    }
  }

  static Stream<T> _safeStream<T>(Stream<T> Function() create) {
    try {
      return create();
    } on Object catch (error) {
      return Stream<T>.error(error);
    }
  }

  String _requireUid(String uid) {
    final trimmed = uid.trim();
    if (trimmed.isEmpty || currentUserId != trimmed) {
      throw const NotificationException('Sign in to manage notifications.');
    }
    return trimmed;
  }
}
