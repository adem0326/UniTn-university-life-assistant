import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/campus_profile_service.dart';
import '../../../core/services/cloudinary_service.dart';
import 'campus_event.dart';

class EventException implements Exception {
  const EventException(this.message);

  final String message;

  @override
  String toString() => message;
}

class EventService {
  final CampusProfileService _profiles = CampusProfileService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection('events');

  String? get currentUserId => _profiles.currentUserId;

  Stream<User?> get authStateChanges => _profiles.authStateChanges;

  Stream<List<CampusEvent>> watchEvents() {
    try {
      return _events
          .orderBy('date', descending: false)
          .snapshots()
          .map((snapshot) {
        final events = snapshot.docs.map(CampusEvent.fromFirestore).toList();
        events.sort((a, b) {
          final aMillis = a.eventDate?.millisecondsSinceEpoch ?? 0;
          final bMillis = b.eventDate?.millisecondsSinceEpoch ?? 0;
          return aMillis.compareTo(bMillis);
        });
        return events;
      });
    } on Object catch (error) {
      return Stream<List<CampusEvent>>.error(error);
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchEvent(String eventId) {
    try {
      return _events.doc(eventId).snapshots();
    } on Object catch (error) {
      return Stream<DocumentSnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchParticipation({
    required String eventId,
    required String uid,
  }) {
    try {
      return _events.doc(eventId).collection('participants').doc(uid).snapshots();
    } on Object catch (error) {
      return Stream<DocumentSnapshot<Map<String, dynamic>>>.error(error);
    }
  }

  Stream<Set<String>> watchJoinedEventIds(String uid) {
    try {
      return _firestore
          .collectionGroup('participants')
          .where('userId', isEqualTo: uid)
          .snapshots()
          .map((snapshot) {
        final ids = <String>{};
        for (final doc in snapshot.docs) {
          final eventRef = doc.reference.parent.parent;
          if (eventRef != null && eventRef.parent.id == 'events') {
            ids.add(eventRef.id);
          }
        }
        return ids;
      });
    } on Object catch (error) {
      return Stream<Set<String>>.error(error);
    }
  }

  Future<CampusEvent?> getEvent(String eventId) async {
    final doc = await _events.doc(eventId).get();
    if (!doc.exists) return null;
    return CampusEvent.fromFirestore(doc);
  }

  Future<void> createEvent({
    required String title,
    required String description,
    required String date,
    required String startTime,
    required String location,
    required String university,
    required String category,
    XFile? image,
  }) async {
    final uid = _requireUid();
    final values = _validated(
      title: title,
      description: description,
      date: date,
      startTime: startTime,
      location: location,
      university: university,
      category: category,
    );
    final uploaded = await _uploadImage(image);
    final profile = await _profiles.getProfile(uid);
    final eventRef = _events.doc();
    final now = FieldValue.serverTimestamp();

    await eventRef.set(<String, Object?>{
      'eventId': eventRef.id,
      'title': values.title,
      'description': values.description,
      'imageUrl': uploaded?.url,
      'imagePublicId': uploaded?.publicId,
      'date': Timestamp.fromDate(values.dateTime),
      'startTime': values.startTime,
      'location': values.location,
      'university': values.university.isEmpty
          ? profile.university
          : values.university,
      'category': values.category,
      'creatorId': uid,
      'creatorName': profile.fullName,
      'creatorPhotoUrl': profile.photoUrl,
      'createdAt': now,
      'updatedAt': now,
      'status': 'active',
      'participantsCount': 0,
    });
  }

  Future<void> updateEvent({
    required String eventId,
    required String title,
    required String description,
    required String date,
    required String startTime,
    required String location,
    required String university,
    required String category,
    XFile? image,
  }) async {
    final uid = _requireUid();
    final values = _validated(
      title: title,
      description: description,
      date: date,
      startTime: startTime,
      location: location,
      university: university,
      category: category,
    );
    final eventRef = _events.doc(eventId);
    final uploaded = await _uploadImage(image);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(eventRef);
      if (!snapshot.exists) {
        throw const EventException('This event is no longer available.');
      }
      if (snapshot.data()?['creatorId'] != uid) {
        throw const EventException('You can only edit events you created.');
      }
      final data = snapshot.data()!;

      transaction.update(eventRef, <String, Object?>{
        'title': values.title,
        'description': values.description,
        'imageUrl': uploaded?.url ?? data['imageUrl'],
        'imagePublicId': uploaded?.publicId ?? data['imagePublicId'],
        'date': Timestamp.fromDate(values.dateTime),
        'startTime': values.startTime,
        'location': values.location,
        'university': values.university.isEmpty
            ? data['university']
            : values.university,
        'category': values.category,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> deleteEvent(String eventId) async {
    final uid = _requireUid();
    final eventRef = _events.doc(eventId);
    final snapshot = await eventRef.get();
    if (!snapshot.exists) return;
    if (snapshot.data()?['creatorId'] != uid) {
      throw const EventException('You can only delete events you created.');
    }

    final participants = await eventRef.collection('participants').get();
    for (var start = 0; start < participants.docs.length; start += 400) {
      final batch = _firestore.batch();
      final end = (start + 400 < participants.docs.length)
          ? start + 400
          : participants.docs.length;
      for (final doc in participants.docs.sublist(start, end)) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    await eventRef.delete();
  }

  Future<void> toggleParticipation(String eventId) async {
    final uid = _requireUid();
    final eventRef = _events.doc(eventId);
    final participantRef = eventRef.collection('participants').doc(uid);
    final profile = await _profiles.getProfile(uid);

    await _firestore.runTransaction<void>((transaction) async {
      final eventSnapshot = await transaction.get(eventRef);
      if (!eventSnapshot.exists) {
        throw const EventException('This event is no longer available.');
      }
      final participantSnapshot = await transaction.get(participantRef);
      final count = _readCount(eventSnapshot.data()?['participantsCount']);

      if (participantSnapshot.exists) {
        transaction.delete(participantRef);
        transaction.update(eventRef, <String, Object?>{
          'participantsCount': count > 0 ? count - 1 : 0,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(participantRef, <String, Object?>{
          'userId': uid,
          'fullName': profile.fullName,
          'photoUrl': profile.photoUrl,
          'joinedAt': FieldValue.serverTimestamp(),
          'participationStatus': 'going',
        });
        transaction.update(eventRef, <String, Object?>{
          'participantsCount': count + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  String _requireUid() {
    final uid = currentUserId;
    if (uid == null) {
      throw const EventException('Sign in to manage events.');
    }
    return uid;
  }

  Future<_UploadedImage?> _uploadImage(XFile? image) async {
    if (image == null) return null;
    final bytes = await image.readAsBytes();
    final url = await CloudinaryService.uploadBytes(bytes, image.name);
    if (!CampusProfileService.isUsableImageUrl(url)) {
      throw const EventException(
        'Image upload failed. Check your Cloudinary configuration and try again.',
      );
    }
    return _UploadedImage(
      url: url!,
      publicId: CampusProfileService.publicIdFromCloudinaryUrl(url) ?? image.name,
    );
  }

  static _ValidatedEvent _validated({
    required String title,
    required String description,
    required String date,
    required String startTime,
    required String location,
    required String university,
    required String category,
  }) {
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedStartTime = startTime.trim();
    final trimmedLocation = location.trim();
    final trimmedUniversity = university.trim();
    final trimmedCategory = category.trim();
    final parsedDate = DateTime.tryParse(date.trim());

    if (trimmedTitle.isEmpty) throw const EventException('Enter an event title.');
    if (trimmedDescription.isEmpty) {
      throw const EventException('Enter an event description.');
    }
    if (parsedDate == null) {
      throw const EventException('Enter a valid date as YYYY-MM-DD.');
    }
    if (trimmedStartTime.isEmpty) {
      throw const EventException('Enter a start time.');
    }
    if (trimmedLocation.isEmpty) {
      throw const EventException('Enter an event location.');
    }
    if (trimmedCategory.isEmpty) {
      throw const EventException('Choose an event category.');
    }

    return _ValidatedEvent(
      title: trimmedTitle,
      description: trimmedDescription,
      dateTime: parsedDate,
      startTime: trimmedStartTime,
      location: trimmedLocation,
      university: trimmedUniversity,
      category: trimmedCategory,
    );
  }

  static int _readCount(Object? value) {
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class _ValidatedEvent {
  const _ValidatedEvent({
    required this.title,
    required this.description,
    required this.dateTime,
    required this.startTime,
    required this.location,
    required this.university,
    required this.category,
  });

  final String title;
  final String description;
  final DateTime dateTime;
  final String startTime;
  final String location;
  final String university;
  final String category;
}

class _UploadedImage {
  const _UploadedImage({required this.url, required this.publicId});

  final String url;
  final String publicId;
}
