import 'package:cloud_firestore/cloud_firestore.dart';

class StudyGroup {
  const StudyGroup({
    required this.id,
    required this.groupId,
    required this.name,
    required this.description,
    required this.course,
    required this.university,
    required this.fieldOfStudy,
    required this.academicLevel,
    required this.createdBy,
    required this.creatorName,
    required this.membersCount,
    required this.category,
    this.creatorPhotoUrl,
    this.imageUrl,
    this.maxMembers,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String groupId;
  final String name;
  final String description;
  final String course;
  final String university;
  final String fieldOfStudy;
  final String academicLevel;
  final String createdBy;
  final String creatorName;
  final String? creatorPhotoUrl;
  final String? imageUrl;
  final int membersCount;
  final int? maxMembers;
  final String category;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  bool get isFull =>
      maxMembers != null && membersCount >= maxMembers!;

  factory StudyGroup.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return StudyGroup(
      id: doc.id,
      groupId: _readString(data['groupId'], fallback: doc.id),
      name: _readString(data['name']),
      description: _readString(data['description']),
      course: _readString(data['course']),
      university: _readString(data['university']),
      fieldOfStudy: _readString(data['fieldOfStudy']),
      academicLevel: _readString(data['academicLevel']),
      createdBy: _readString(data['createdBy']),
      creatorName: _readString(data['creatorName']),
      creatorPhotoUrl: _readOptionalString(data['creatorPhotoUrl']),
      imageUrl: _readOptionalString(data['imageUrl']),
      membersCount: _readCount(data['membersCount']),
      maxMembers: _readOptionalCount(data['maxMembers']),
      category: _readString(data['category'], fallback: 'Public'),
      createdAt: data['createdAt'] is Timestamp
          ? data['createdAt'] as Timestamp
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? data['updatedAt'] as Timestamp
          : null,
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

  static int? _readOptionalCount(Object? value) {
    if (value == null) return null;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

class StudyGroupMember {
  const StudyGroupMember({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.university,
    required this.role,
    this.photoUrl,
    this.joinedAt,
  });

  final String id;
  final String userId;
  final String fullName;
  final String? photoUrl;
  final String university;
  final String role;
  final Timestamp? joinedAt;

  factory StudyGroupMember.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return StudyGroupMember(
      id: doc.id,
      userId: StudyGroup._readString(data['userId'], fallback: doc.id),
      fullName: StudyGroup._readString(data['fullName']),
      photoUrl: StudyGroup._readOptionalString(data['photoUrl']),
      university: StudyGroup._readString(data['university']),
      role: StudyGroup._readString(data['role'], fallback: 'member'),
      joinedAt: data['joinedAt'] is Timestamp
          ? data['joinedAt'] as Timestamp
          : null,
    );
  }
}

class StudySession {
  const StudySession({
    required this.id,
    required this.sessionId,
    required this.title,
    required this.description,
    required this.location,
    required this.createdBy,
    this.date,
    this.createdAt,
  });

  final String id;
  final String sessionId;
  final String title;
  final String description;
  final String location;
  final String createdBy;
  final Timestamp? date;
  final Timestamp? createdAt;

  factory StudySession.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return StudySession(
      id: doc.id,
      sessionId: StudyGroup._readString(data['sessionId'], fallback: doc.id),
      title: StudyGroup._readString(data['title']),
      description: StudyGroup._readString(data['description']),
      location: StudyGroup._readString(data['location']),
      createdBy: StudyGroup._readString(data['createdBy']),
      date: data['date'] is Timestamp ? data['date'] as Timestamp : null,
      createdAt: data['createdAt'] is Timestamp
          ? data['createdAt'] as Timestamp
          : null,
    );
  }
}
