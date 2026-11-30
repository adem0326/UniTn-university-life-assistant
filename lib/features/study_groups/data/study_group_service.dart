import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'study_group.dart';

class StudyGroupException implements Exception {
  const StudyGroupException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StudyGroupProfile {
  const StudyGroupProfile({
    required this.uid,
    required this.fullName,
    this.email,
    this.university = '',
    this.fieldOfStudy = '',
    this.academicLevel = '',
    this.photoUrl,
  });

  final String uid;
  final String fullName;
  final String? email;
  final String university;
  final String fieldOfStudy;
  final String academicLevel;
  final String? photoUrl;

  factory StudyGroupProfile.fromDocument(
    DocumentSnapshot<Map<String, dynamic>>? doc, {
    required String uid,
    String? fallbackEmail,
  }) {
    final data = doc?.data() ?? <String, dynamic>{};

    return StudyGroupProfile(
      uid: uid,
      fullName: _cleanText(data['fullName']) ??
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

class StudyGroupService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('study_groups');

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

  Stream<List<StudyGroup>> watchGroups() {
    try {
      return _groups
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map(StudyGroup.fromFirestore).toList();
      });
    } on Object catch (error) {
      return Stream<List<StudyGroup>>.error(error);
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchGroup(String groupId) {
    try {
      return _groups.doc(groupId).snapshots();
    } on Object catch (error) {
      return Stream<DocumentSnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchMembership({
    required String groupId,
    required String uid,
  }) {
    try {
      return _groups.doc(groupId).collection('members').doc(uid).snapshots();
    } on Object catch (error) {
      return Stream<DocumentSnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<Set<String>> watchJoinedGroupIds(String uid) {
    try {
      return _firestore
          .collectionGroup('members')
          .where('userId', isEqualTo: uid)
          .snapshots()
          .map((snapshot) {
        final ids = <String>{};
        for (final doc in snapshot.docs) {
          final groupRef = doc.reference.parent.parent;
          if (groupRef != null && groupRef.parent.id == 'study_groups') {
            ids.add(groupRef.id);
          }
        }
        return ids;
      });
    } on Object catch (error) {
      return Stream<Set<String>>.error(error);
    }
  }

  Stream<List<StudyGroupMember>> watchMembers(String groupId) {
    try {
      return _groups
          .doc(groupId)
          .collection('members')
          .snapshots()
          .map((snapshot) {
        final members = snapshot.docs.map(StudyGroupMember.fromFirestore).toList();
        members.sort((a, b) {
          final aTime = a.joinedAt?.millisecondsSinceEpoch ?? 0;
          final bTime = b.joinedAt?.millisecondsSinceEpoch ?? 0;
          return aTime.compareTo(bTime);
        });
        return members;
      });
    } on Object catch (error) {
      return Stream<List<StudyGroupMember>>.error(error);
    }
  }

  Stream<List<StudySession>> watchSessions(String groupId) {
    try {
      return _groups
          .doc(groupId)
          .collection('sessions')
          .snapshots()
          .map((snapshot) {
        final sessions = snapshot.docs.map(StudySession.fromFirestore).toList();
        sessions.sort((a, b) {
          final aTime = a.date?.millisecondsSinceEpoch ??
              a.createdAt?.millisecondsSinceEpoch ??
              0;
          final bTime = b.date?.millisecondsSinceEpoch ??
              b.createdAt?.millisecondsSinceEpoch ??
              0;
          return aTime.compareTo(bTime);
        });
        return sessions;
      });
    } on Object catch (error) {
      return Stream<List<StudySession>>.error(error);
    }
  }

  Future<StudyGroupProfile> getProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return StudyGroupProfile.fromDocument(
      doc,
      uid: uid,
      fallbackEmail: _auth.currentUser?.email,
    );
  }

  Future<void> createGroup({
    required String name,
    required String course,
    required String description,
    required String category,
  }) async {
    final uid = _requireUid();
    final trimmedName = name.trim();
    final trimmedCourse = course.trim();
    final trimmedDescription = description.trim();

    if (trimmedName.isEmpty) {
      throw const StudyGroupException('Enter a group name.');
    }
    if (trimmedCourse.isEmpty) {
      throw const StudyGroupException('Enter a course or subject.');
    }
    if (trimmedDescription.isEmpty) {
      throw const StudyGroupException('Enter a short description.');
    }
    if (category.trim().isEmpty) {
      throw const StudyGroupException('Choose a visibility option.');
    }

    final profile = await getProfile(uid);
    final groupRef = _groups.doc();
    final memberRef = groupRef.collection('members').doc(uid);
    final now = FieldValue.serverTimestamp();

    await _firestore.runTransaction<void>((transaction) async {
      transaction.set(groupRef, <String, Object?>{
        'groupId': groupRef.id,
        'name': trimmedName,
        'description': trimmedDescription,
        'course': trimmedCourse,
        'university': profile.university,
        'fieldOfStudy': profile.fieldOfStudy,
        'academicLevel': profile.academicLevel,
        'createdBy': uid,
        'creatorName': profile.fullName,
        'creatorPhotoUrl': profile.photoUrl,
        'createdAt': now,
        'updatedAt': now,
        'membersCount': 1,
        'maxMembers': null,
        'category': category.trim(),
        'imageUrl': null,
      });
      transaction.set(memberRef, <String, Object?>{
        'userId': uid,
        'fullName': profile.fullName,
        'photoUrl': profile.photoUrl,
        'university': profile.university,
        'joinedAt': now,
        'role': 'creator',
      });
    });
  }

  Future<void> joinGroup(String groupId) async {
    final uid = _requireUid();
    final groupRef = _groups.doc(groupId);
    final memberRef = groupRef.collection('members').doc(uid);
    final profile = await getProfile(uid);

    await _firestore.runTransaction<void>((transaction) async {
      final groupSnapshot = await transaction.get(groupRef);
      if (!groupSnapshot.exists) {
        throw const StudyGroupException('This group is no longer available.');
      }

      final memberSnapshot = await transaction.get(memberRef);
      if (memberSnapshot.exists) {
        throw const StudyGroupException('You are already a member.');
      }

      final data = groupSnapshot.data() ?? <String, dynamic>{};
      final currentCount = _readCount(data['membersCount']);
      final maxMembers = _readOptionalCount(data['maxMembers']);
      if (maxMembers != null && currentCount >= maxMembers) {
        throw const StudyGroupException('This group has reached its member limit.');
      }
      if (data['createdBy'] == uid) {
        throw const StudyGroupException('You created this group.');
      }

      transaction.set(memberRef, <String, Object?>{
        'userId': uid,
        'fullName': profile.fullName,
        'photoUrl': profile.photoUrl,
        'university': profile.university,
        'joinedAt': FieldValue.serverTimestamp(),
        'role': 'member',
      });
      transaction.update(groupRef, <String, Object?>{
        'membersCount': currentCount + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> leaveGroup(String groupId) async {
    final uid = _requireUid();
    final groupRef = _groups.doc(groupId);
    final memberRef = groupRef.collection('members').doc(uid);

    await _firestore.runTransaction<void>((transaction) async {
      final groupSnapshot = await transaction.get(groupRef);
      if (!groupSnapshot.exists) {
        throw const StudyGroupException('This group is no longer available.');
      }

      final data = groupSnapshot.data() ?? <String, dynamic>{};
      if (data['createdBy'] == uid) {
        throw const StudyGroupException(
          'The creator cannot leave this group.',
        );
      }

      final memberSnapshot = await transaction.get(memberRef);
      if (!memberSnapshot.exists) {
        throw const StudyGroupException('You are not a member of this group.');
      }

      final currentCount = _readCount(data['membersCount']);
      transaction.delete(memberRef);
      transaction.update(groupRef, <String, Object?>{
        'membersCount': currentCount > 0 ? currentCount - 1 : 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  String _requireUid() {
    final uid = currentUserId;
    if (uid == null) {
      throw const StudyGroupException('You must be signed in to do that.');
    }
    return uid;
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
