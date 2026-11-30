import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorName,
    required this.university,
    required this.fieldOfStudy,
    required this.academicLevel,
    required this.content,
    required this.type,
    required this.likesCount,
    required this.commentsCount,
    this.authorPhotoUrl,
    this.imageUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String postId;
  final String authorId;
  final String authorName;
  final String? authorPhotoUrl;
  final String university;
  final String fieldOfStudy;
  final String academicLevel;
  final String content;
  final String? imageUrl;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;
  final int likesCount;
  final int commentsCount;
  final String type;

  int get createdAtMillis => createdAt?.millisecondsSinceEpoch ?? 0;

  factory CommunityPost.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return CommunityPost(
      id: doc.id,
      postId: _readString(data['postId'], fallback: doc.id),
      authorId: _readString(data['authorId']),
      authorName: _readString(data['authorName']),
      authorPhotoUrl: _readOptionalString(data['authorPhotoUrl']),
      university: _readString(data['university']),
      fieldOfStudy: _readString(data['fieldOfStudy']),
      academicLevel: _readString(data['academicLevel']),
      content: _readString(data['content']),
      imageUrl: _readOptionalString(data['imageUrl']),
      createdAt: data['createdAt'] is Timestamp
          ? data['createdAt'] as Timestamp
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? data['updatedAt'] as Timestamp
          : null,
      likesCount: _readCount(data['likesCount']),
      commentsCount: _readCount(data['commentsCount']),
      type: _readString(data['type'], fallback: 'Discussion'),
    );
  }

  static String _readString(Object? value, {String fallback = ''}) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return fallback;
  }

  static String? _readOptionalString(Object? value) {
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  static int _readCount(Object? value) {
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class CommunityComment {
  const CommunityComment({
    required this.id,
    required this.commentId,
    required this.authorId,
    required this.authorName,
    required this.content,
    this.authorPhotoUrl,
    this.createdAt,
  });

  final String id;
  final String commentId;
  final String authorId;
  final String authorName;
  final String? authorPhotoUrl;
  final String content;
  final Timestamp? createdAt;

  factory CommunityComment.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return CommunityComment(
      id: doc.id,
      commentId: CommunityPost._readString(
        data['commentId'],
        fallback: doc.id,
      ),
      authorId: CommunityPost._readString(data['authorId']),
      authorName: CommunityPost._readString(data['authorName']),
      authorPhotoUrl: CommunityPost._readOptionalString(data['authorPhotoUrl']),
      content: CommunityPost._readString(data['content']),
      createdAt: data['createdAt'] is Timestamp
          ? data['createdAt'] as Timestamp
          : null,
    );
  }
}
