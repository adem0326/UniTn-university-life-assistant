import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/services/campus_profile_service.dart';
import '../../community/data/community_service.dart';
import '../../events/data/event_service.dart';
import '../../lost_and_found/data/lost_found_service.dart';
import '../../marketplace/data/marketplace_service.dart';
import '../../resources/data/resource_service.dart';
import '../../study_groups/data/study_group_service.dart';
import 'bookmark_item.dart';

class BookmarkException implements Exception {
  const BookmarkException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BookmarkSource {
  const BookmarkSource({
    required this.id,
    required this.title,
    required this.subtitle,
    this.imageUrl,
  });

  final String id;
  final String title;
  final String subtitle;
  final String? imageUrl;
}

class BookmarkService {
  final CampusProfileService _profiles = CampusProfileService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  String? get currentUserId => _profiles.currentUserId;

  Stream<User?> get authStateChanges => _profiles.authStateChanges;

  CollectionReference<Map<String, dynamic>> _collection(
    BookmarkType type,
    String uid,
  ) => _firestore.collection('users').doc(uid).collection(type.collectionName);

  String _idField(BookmarkType type) => switch (type) {
    BookmarkType.post => 'postId',
    BookmarkType.marketplace => 'productId',
    _ => 'itemId',
  };

  Stream<QuerySnapshot<Map<String, dynamic>>> _savedSnapshots(
    BookmarkType type,
    String uid,
  ) {
    try {
      return _collection(type, uid).snapshots();
    } on Object catch (error) {
      return Stream<QuerySnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<Set<String>> watchIds(BookmarkType type, String uid) {
    if (uid.trim().isEmpty) return Stream<Set<String>>.value(const <String>{});
    return _savedSnapshots(
      type,
      uid,
    ).map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Stream<List<BookmarkItem>> watchItems(String uid) {
    if (uid.trim().isEmpty) {
      return Stream<List<BookmarkItem>>.value(const <BookmarkItem>[]);
    }

    try {
      return Stream<List<BookmarkItem>>.multi((controller) {
        final subscriptions = <StreamSubscription<Object?>>[];
        final sources = <BookmarkType, Map<String, BookmarkSource>>{
          for (final type in BookmarkType.values)
            type: <String, BookmarkSource>{},
        };
        final saved = <BookmarkType, Map<String, Timestamp?>>{
          for (final type in BookmarkType.values) type: <String, Timestamp?>{},
        };
        final loadedSources = <BookmarkType>{};

        void emit() {
          if (controller.isClosed) return;
          final items = <BookmarkItem>[];
          for (final type in BookmarkType.values) {
            if (!loadedSources.contains(type)) continue;
            for (final entry in saved[type]!.entries) {
              final source = sources[type]![entry.key];
              if (source == null) {
                items.add(
                  BookmarkItem(
                    type: type,
                    id: entry.key,
                    title: 'Unavailable item',
                    subtitle: 'This item may have been removed.',
                    savedAt: entry.value,
                    available: false,
                  ),
                );
                continue;
              }
              items.add(
                BookmarkItem(
                  type: type,
                  id: entry.key,
                  title: source.title,
                  subtitle: source.subtitle,
                  savedAt: entry.value,
                  imageUrl: source.imageUrl,
                ),
              );
            }
          }
          items.sort((a, b) {
            final aMillis = a.savedAt?.millisecondsSinceEpoch ?? 0;
            final bMillis = b.savedAt?.millisecondsSinceEpoch ?? 0;
            return bMillis.compareTo(aMillis);
          });
          controller.add(List<BookmarkItem>.unmodifiable(items));
        }

        void onError(Object error, StackTrace stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        }

        void listenSource<T>(
          BookmarkType type,
          Stream<List<T>> stream,
          BookmarkSource Function(T) mapper,
        ) {
          subscriptions.add(
            stream.listen((values) {
              sources[type] = {
                for (final value in values) mapper(value).id: mapper(value),
              };
              loadedSources.add(type);
              emit();
            }, onError: onError),
          );
        }

        listenSource(
          BookmarkType.post,
          CommunityService().watchPosts(),
          (post) => BookmarkSource(
            id: post.id,
            title: post.content,
            subtitle: '${post.authorName} • ${post.university}',
            imageUrl: post.imageUrl,
          ),
        );
        listenSource(
          BookmarkType.marketplace,
          MarketplaceService().watchProducts(),
          (product) => BookmarkSource(
            id: product.id,
            title: product.title,
            subtitle: '${product.priceLabel} • ${product.location}',
            imageUrl: _firstImage(product.imageUrls),
          ),
        );
        listenSource(
          BookmarkType.event,
          EventService().watchEvents(),
          (event) => BookmarkSource(
            id: event.id,
            title: event.title,
            subtitle: event.location.trim().isEmpty
                ? event.category
                : '${event.location} • ${event.startTime}',
            imageUrl: event.imageUrl,
          ),
        );
        listenSource(
          BookmarkType.resource,
          ResourceService().watchResources(),
          (resource) => BookmarkSource(
            id: resource.id,
            title: resource.title,
            subtitle: 'Uploaded by: ${resource.uploadedBy}',
          ),
        );
        listenSource(
          BookmarkType.studyGroup,
          StudyGroupService().watchGroups(),
          (group) => BookmarkSource(
            id: group.id,
            title: group.name,
            subtitle: '${group.course} • ${group.university}',
            imageUrl: group.imageUrl,
          ),
        );
        listenSource(
          BookmarkType.lostFound,
          LostFoundService().watchItems(),
          (item) => BookmarkSource(
            id: item.id,
            title: item.title,
            subtitle: '${item.location} • ${item.statusLabel}',
            imageUrl: item.imageUrl,
          ),
        );

        for (final type in BookmarkType.values) {
          subscriptions.add(
            _savedSnapshots(type, uid).listen((snapshot) {
              saved[type] = {
                for (final doc in snapshot.docs)
                  doc.id: doc.data()['createdAt'] is Timestamp
                      ? doc.data()['createdAt'] as Timestamp
                      : null,
              };
              emit();
            }, onError: onError),
          );
        }

        controller.onCancel = () async {
          for (final subscription in subscriptions) {
            await subscription.cancel();
          }
        };
      });
    } on Object catch (error) {
      return Stream<List<BookmarkItem>>.error(error);
    }
  }

  Future<void> toggle(BookmarkType type, String itemId) async {
    final uid = _requireUid();
    final ref = _collection(type, uid).doc(itemId);
    final field = _idField(type);

    try {
      await _firestore.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(ref);
        if (snapshot.exists) {
          transaction.delete(ref);
        } else {
          transaction.set(ref, <String, Object?>{
            field: itemId,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      });
    } on Object catch (error) {
      throw BookmarkException('Could not update bookmarks. $error');
    }
  }

  Future<void> remove(BookmarkType type, String itemId) async {
    final uid = _requireUid();
    try {
      await _collection(type, uid).doc(itemId).delete();
    } on Object catch (error) {
      throw BookmarkException('Could not remove bookmark. $error');
    }
  }

  String _requireUid() {
    final uid = currentUserId;
    if (uid == null || uid.trim().isEmpty) {
      throw const BookmarkException('Sign in to manage bookmarks.');
    }
    return uid;
  }

  static String? _firstImage(Iterable<String> urls) {
    for (final url in urls) {
      if (CampusProfileService.isUsableImageUrl(url)) return url;
    }
    return null;
  }
}
