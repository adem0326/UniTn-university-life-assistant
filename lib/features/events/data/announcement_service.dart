import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/campus_profile_service.dart';
import '../../../core/services/cloudinary_service.dart';
import 'announcement.dart';

class AnnouncementException implements Exception {
  const AnnouncementException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AnnouncementService {
  final CampusProfileService _profiles = CampusProfileService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _announcements =>
      _firestore.collection('announcements');

  String? get currentUserId => _profiles.currentUserId;

  Stream<User?> get authStateChanges => _profiles.authStateChanges;

  Stream<List<Announcement>> watchAnnouncements() {
    try {
      return _announcements
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map(Announcement.fromFirestore)
            .toList(growable: false);
      });
    } on Object catch (error) {
      return Stream<List<Announcement>>.error(error);
    }
  }

  Future<Announcement?> getAnnouncement(String announcementId) async {
    final doc = await _announcements.doc(announcementId).get();
    if (!doc.exists) return null;
    return Announcement.fromFirestore(doc);
  }

  Future<void> publishAnnouncement({
    required String title,
    required String description,
    required String university,
    required String category,
    required bool isImportant,
    XFile? image,
  }) async {
    final uid = _requireUid();
    final values = _validated(
      title: title,
      description: description,
      university: university,
      category: category,
    );
    final uploaded = await _uploadImage(image);
    final profile = await _profiles.getProfile(uid);
    final ref = _announcements.doc();
    final now = FieldValue.serverTimestamp();

    await ref.set(<String, Object?>{
      'announcementId': ref.id,
      'title': values.title,
      'description': values.description,
      'university': values.university.isEmpty
          ? profile.university
          : values.university,
      'category': values.category,
      'imageUrl': uploaded?.url,
      'imagePublicId': uploaded?.publicId,
      'creatorId': uid,
      'creatorName': profile.fullName,
      'createdAt': now,
      'updatedAt': now,
      'isImportant': isImportant,
      'status': 'active',
    });
  }

  Future<void> updateAnnouncement({
    required String announcementId,
    required String title,
    required String description,
    required String university,
    required String category,
    required bool isImportant,
    XFile? image,
  }) async {
    final uid = _requireUid();
    final values = _validated(
      title: title,
      description: description,
      university: university,
      category: category,
    );
    final ref = _announcements.doc(announcementId);
    final uploaded = await _uploadImage(image);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        throw const AnnouncementException(
          'This announcement is no longer available.',
        );
      }
      if (snapshot.data()?['creatorId'] != uid) {
        throw const AnnouncementException(
          'You can only edit announcements you created.',
        );
      }
      final data = snapshot.data()!;

      transaction.update(ref, <String, Object?>{
        'title': values.title,
        'description': values.description,
        'university': values.university.isEmpty
            ? data['university']
            : values.university,
        'category': values.category,
        'imageUrl': uploaded?.url ?? data['imageUrl'],
        'imagePublicId': uploaded?.publicId ?? data['imagePublicId'],
        'isImportant': isImportant,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> deleteAnnouncement(String announcementId) async {
    final uid = _requireUid();
    final ref = _announcements.doc(announcementId);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) return;
      if (snapshot.data()?['creatorId'] != uid) {
        throw const AnnouncementException(
          'You can only delete announcements you created.',
        );
      }
      transaction.delete(ref);
    });
  }

  String _requireUid() {
    final uid = currentUserId;
    if (uid == null) {
      throw const AnnouncementException('Sign in to manage announcements.');
    }
    return uid;
  }

  Future<_UploadedImage?> _uploadImage(XFile? image) async {
    if (image == null) return null;
    final bytes = await image.readAsBytes();
    final url = await CloudinaryService.uploadBytes(bytes, image.name);
    if (!CampusProfileService.isUsableImageUrl(url)) {
      throw const AnnouncementException(
        'Image upload failed. Check your Cloudinary configuration and try again.',
      );
    }
    return _UploadedImage(
      url: url!,
      publicId: CampusProfileService.publicIdFromCloudinaryUrl(url) ?? image.name,
    );
  }

  static _ValidatedAnnouncement _validated({
    required String title,
    required String description,
    required String university,
    required String category,
  }) {
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedUniversity = university.trim();
    final trimmedCategory = category.trim();

    if (trimmedTitle.isEmpty) {
      throw const AnnouncementException('Enter an announcement title.');
    }
    if (trimmedDescription.isEmpty) {
      throw const AnnouncementException('Enter an announcement description.');
    }
    if (trimmedCategory.isEmpty) {
      throw const AnnouncementException('Choose a category.');
    }

    return _ValidatedAnnouncement(
      title: trimmedTitle,
      description: trimmedDescription,
      university: trimmedUniversity,
      category: trimmedCategory,
    );
  }
}

class _ValidatedAnnouncement {
  const _ValidatedAnnouncement({
    required this.title,
    required this.description,
    required this.university,
    required this.category,
  });

  final String title;
  final String description;
  final String university;
  final String category;
}

class _UploadedImage {
  const _UploadedImage({required this.url, required this.publicId});

  final String url;
  final String publicId;
}
