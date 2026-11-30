import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/cloudinary_service.dart';
import '../../bookmarks/data/bookmark_service.dart';
import '../../bookmarks/data/bookmark_item.dart';
import 'community_post.dart';

class CommunityException implements Exception {
  const CommunityException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CommunityViewer {
  const CommunityViewer({required this.uid, this.email});

  final String uid;
  final String? email;
}

class CommunityProfile {
  const CommunityProfile({
    required this.uid,
    required this.name,
    this.email,
    this.university = '',
    this.fieldOfStudy = '',
    this.academicLevel = '',
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String? email;
  final String university;
  final String fieldOfStudy;
  final String academicLevel;
  final String? photoUrl;

  bool get hasUniversity => university.trim().isNotEmpty;

  factory CommunityProfile.fromDocument(
    DocumentSnapshot<Map<String, dynamic>>? doc, {
    required String uid,
    String? fallbackEmail,
  }) {
    final data = doc?.data() ?? <String, dynamic>{};

    return CommunityProfile(
      uid: uid,
      name: _cleanText(data['fullName']) ??
          _cleanText(fallbackEmail) ??
          'Student',
      email: _cleanText(data['email']) ?? fallbackEmail,
      university: _cleanText(data['university']) ?? '',
      fieldOfStudy: _cleanText(data['fieldOfStudy']) ?? '',
      academicLevel: _cleanText(data['academicLevel']) ?? '',
      photoUrl: _cleanText(data['photoUrl']),
    );
  }

  static String? _cleanText(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }
}

class CommunityService {
  final BookmarkService _bookmarkService = BookmarkService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _firestore.collection('posts');

  CollectionReference<Map<String, dynamic>> _bookmarks(String uid) =>
      _firestore.collection('users').doc(uid).collection('bookmarks');

  String? get currentUserId {
    try {
      return _auth.currentUser?.uid;
    } on Object {
      return null;
    }
  }

  Stream<User?> get authStateChanges {
    try {
      return _auth.authStateChanges();
    } on Object {
      return Stream<User?>.value(null);
    }
  }

  Stream<List<CommunityPost>> watchPosts() {
    try {
      return _posts
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map(CommunityPost.fromFirestore).toList();
      });
    } on Object catch (error) {
      return Stream<List<CommunityPost>>.error(error);
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchUserProfile(String uid) {
    try {
      return _firestore.collection('users').doc(uid).snapshots();
    } on Object catch (error) {
      return Stream<DocumentSnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchBookmarks(String uid) {
    try {
      return _bookmarks(uid).snapshots();
    } on Object catch (error) {
      return Stream<QuerySnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchLike({
    required String postId,
    required String uid,
  }) {
    try {
      return _posts.doc(postId).collection('likes').doc(uid).snapshots();
    } on Object catch (error) {
      return Stream<DocumentSnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchComments(String postId) {
    try {
      return _posts
          .doc(postId)
          .collection('comments')
          .orderBy('createdAt', descending: false)
          .snapshots();
    } on Object catch (error) {
      return Stream<QuerySnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<CommunityViewer?> watchViewer() {
    return authStateChanges.map(
      (user) => user == null
          ? null
          : CommunityViewer(uid: user.uid, email: user.email),
    );
  }

  Stream<CommunityProfile> watchProfile(String uid) {
    return watchUserProfile(uid).map(
      (doc) => CommunityProfile.fromDocument(
        doc,
        uid: uid,
        fallbackEmail: _currentEmail,
      ),
    );
  }

  Stream<Set<String>> watchBookmarkedIds(String uid) {
    return _bookmarkService.watchIds(BookmarkType.post, uid);
  }

  Stream<bool> watchPostLike({
    required String postId,
    required String uid,
  }) {
    return watchLike(postId: postId, uid: uid).map(
      (snapshot) => snapshot.exists,
    );
  }

  Stream<List<CommunityComment>> watchPostComments(String postId) {
    return watchComments(postId).map(
      (snapshot) =>
          snapshot.docs.map(CommunityComment.fromFirestore).toList(),
    );
  }

  String? get _currentEmail {
    try {
      return _auth.currentUser?.email;
    } on Object {
      return null;
    }
  }

  Future<CommunityProfile> getProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return CommunityProfile.fromDocument(
      doc,
      uid: uid,
      fallbackEmail: _auth.currentUser?.email,
    );
  }

  static bool isUsableImageUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    return uri != null &&
        uri.isAbsolute &&
        uri.scheme == 'https' &&
        uri.host == 'res.cloudinary.com';
  }

  Future<void> createPost({
    required String content,
    required String type,
    XFile? image,
  }) async {
    final uid = _requireUid();
    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      throw const CommunityException('Write something before publishing.');
    }

    String? imageUrl;
    if (image != null) {
      final bytes = await image.readAsBytes();
      final uploadedUrl = await CloudinaryService.uploadBytes(bytes, image.name);
      if (!isUsableImageUrl(uploadedUrl)) {
        throw const CommunityException(
          'Image upload failed. Check your Cloudinary configuration and try again.',
        );
      }
      imageUrl = uploadedUrl;
    }

    final profile = await getProfile(uid);
    final postRef = _posts.doc();
    final now = FieldValue.serverTimestamp();

    await postRef.set({
      'postId': postRef.id,
      'authorId': uid,
      'authorName': profile.name,
      'authorPhotoUrl': profile.photoUrl,
      'university': profile.university,
      'fieldOfStudy': profile.fieldOfStudy,
      'academicLevel': profile.academicLevel,
      'content': trimmedContent,
      'imageUrl': imageUrl,
      'createdAt': now,
      'updatedAt': now,
      'likesCount': 0,
      'commentsCount': 0,
      'type': type,
    });
  }

  Future<void> toggleLike(String postId) async {
    final uid = _requireUid();
    final postRef = _posts.doc(postId);
    final likeRef = postRef.collection('likes').doc(uid);

    await _firestore.runTransaction<void>((transaction) async {
      final postSnapshot = await transaction.get(postRef);
      if (!postSnapshot.exists) {
        throw const CommunityException('This post is no longer available.');
      }

      final likeSnapshot = await transaction.get(likeRef);
      final currentCount = _readCount(postSnapshot.data()?['likesCount']);

      if (likeSnapshot.exists) {
        transaction.delete(likeRef);
        transaction.update(postRef, {
          'likesCount': currentCount > 0 ? currentCount - 1 : 0,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(likeRef, {
          'userId': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(postRef, {
          'likesCount': currentCount + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> addComment({
    required String postId,
    required String content,
  }) async {
    final uid = _requireUid();
    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      throw const CommunityException('Write a comment before sending.');
    }

    final profile = await getProfile(uid);
    final postRef = _posts.doc(postId);
    final commentRef = postRef.collection('comments').doc();

    await _firestore.runTransaction<void>((transaction) async {
      final postSnapshot = await transaction.get(postRef);
      if (!postSnapshot.exists) {
        throw const CommunityException('This post is no longer available.');
      }

      final currentCount = _readCount(postSnapshot.data()?['commentsCount']);
      transaction.set(commentRef, {
        'commentId': commentRef.id,
        'authorId': uid,
        'authorName': profile.name,
        'authorPhotoUrl': profile.photoUrl,
        'content': trimmedContent,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(postRef, {
        'commentsCount': currentCount + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> toggleBookmark(String postId) async {
    await _bookmarkService.toggle(BookmarkType.post, postId);
  }

  Future<void> deletePost(CommunityPost post) async {
    final uid = _requireUid();
    if (post.authorId != uid) {
      throw const CommunityException('You can only delete your own posts.');
    }

    final postRef = _posts.doc(post.postId);
    final refs = <DocumentReference<Map<String, dynamic>>>[];

    final likes = await postRef.collection('likes').get();
    refs.addAll(likes.docs.map((doc) => doc.reference));

    final comments = await postRef.collection('comments').get();
    refs.addAll(comments.docs.map((doc) => doc.reference));

    refs.add(_bookmarks(uid).doc(post.postId));
    refs.add(postRef);

    for (var start = 0; start < refs.length; start += 400) {
      final chunk = refs.skip(start).take(400).toList();
      final batch = _firestore.batch();
      for (final ref in chunk) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  String _requireUid() {
    final uid = currentUserId;
    if (uid == null) {
      throw const CommunityException('You must be signed in to do that.');
    }
    return uid;
  }

  static int _readCount(Object? value) {
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
