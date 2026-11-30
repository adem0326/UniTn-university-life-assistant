import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/services/campus_profile_service.dart';
import 'planner_event.dart';

class PlannerException implements Exception {
  const PlannerException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PlannerService {
  final CampusProfileService _profiles = CampusProfileService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  String? get currentUserId => _profiles.currentUserId;

  Stream<User?> get authStateChanges => _profiles.authStateChanges;

  CollectionReference<Map<String, dynamic>> _events(String uid) =>
      _firestore.collection('users').doc(uid).collection('planner_events');

  Stream<List<PlannerEvent>> watchEvents(String uid) {
    final ownerUid = _requireUid(uid);
    try {
      return _events(ownerUid)
          .orderBy('start', descending: false)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(PlannerEvent.fromFirestore)
                .toList(growable: false),
          );
    } on Object catch (error) {
      return Stream<List<PlannerEvent>>.error(error);
    }
  }

  Future<void> createEvent(
    String uid, {
    required String title,
    required String type,
    required String location,
    required DateTime start,
    DateTime? end,
  }) async {
    final ownerUid = _requireUid(uid);
    final values = _validated(
      title: title,
      type: type,
      location: location,
      start: start,
      end: end,
    );
    final ref = _events(ownerUid).doc();
    try {
      await ref.set(<String, Object?>{
        ...values.toMap(eventId: ref.id),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on Object catch (error) {
      throw PlannerException('Could not create planner item. $error');
    }
  }

  Future<void> updateEvent(String uid, PlannerEvent event) async {
    final ownerUid = _requireUid(uid);
    final values = _validated(
      title: event.title,
      type: event.type,
      location: event.location,
      start: event.start,
      end: event.end,
    );
    try {
      await _events(ownerUid)
          .doc(event.id)
          .update(values.toMap(eventId: event.id));
    } on Object catch (error) {
      throw PlannerException('Could not update planner item. $error');
    }
  }

  Future<void> setCompleted(String uid, String eventId, bool completed) async {
    final ownerUid = _requireUid(uid);
    try {
      await _events(ownerUid).doc(eventId).update(<String, Object?>{
        'isCompleted': completed,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on Object catch (error) {
      throw PlannerException('Could not update planner item. $error');
    }
  }

  Future<void> deleteEvent(String uid, String eventId) async {
    final ownerUid = _requireUid(uid);
    try {
      await _events(ownerUid).doc(eventId).delete();
    } on Object catch (error) {
      throw PlannerException('Could not delete planner item. $error');
    }
  }

  String _requireUid(String uid) {
    final trimmed = uid.trim();
    if (trimmed.isEmpty || currentUserId != trimmed) {
      throw const PlannerException('Sign in to manage your planner.');
    }
    return trimmed;
  }

  static PlannerEvent _validated({
    required String title,
    required String type,
    required String location,
    required DateTime start,
    DateTime? end,
  }) {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw const PlannerException('Enter a planner item title.');
    }
    if (end != null && !end.isAfter(start)) {
      throw const PlannerException('End time must be after the start time.');
    }
    return PlannerEvent(
      id: '',
      title: trimmedTitle,
      type: type.trim().isEmpty ? 'Personal' : type.trim(),
      location: location.trim().isEmpty ? 'No location added' : location.trim(),
      start: start,
      end: end,
    );
  }
}
