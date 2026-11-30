import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/campus_profile_service.dart';
import '../../../core/services/cloudinary_service.dart';
import 'lost_found_item.dart';

class LostFoundException implements Exception {
  const LostFoundException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LostFoundService {
  final CampusProfileService _profiles = CampusProfileService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _items =>
      _firestore.collection('lost_found_items');

  String? get currentUserId => _profiles.currentUserId;

  Stream<User?> get authStateChanges => _profiles.authStateChanges;

  Stream<List<CampusItem>> watchItems() {
    try {
      return _items.orderBy('createdAt', descending: true).snapshots().map(
            (snapshot) =>
                snapshot.docs.map(CampusItem.fromFirestore).toList(growable: false),
          );
    } on Object catch (error) {
      return Stream<List<CampusItem>>.error(error);
    }
  }

  Future<CampusItem?> getItem(String itemId) async {
    final doc = await _items.doc(itemId).get();
    if (!doc.exists) return null;
    return CampusItem.fromFirestore(doc);
  }

  Future<void> publishItem({
    required String title,
    required String description,
    required CampusItemType type,
    required String category,
    required String location,
    required String contactInfo,
    String? itemDateLabel,
    XFile? image,
  }) async {
    final uid = _requireUid();
    final values = _validated(
      title: title,
      description: description,
      category: category,
      location: location,
      contactInfo: contactInfo,
    );
    final uploaded = await _uploadImage(image);
    final profile = await _profiles.getProfile(uid);
    final itemRef = _items.doc();
    final now = FieldValue.serverTimestamp();
    final parsedDate = _parseDate(itemDateLabel);

    await itemRef.set(<String, Object?>{
      'itemId': itemRef.id,
      'title': values.title,
      'description': values.description,
      'type': type == CampusItemType.lost ? 'lost' : 'found',
      'category': values.category,
      'location': values.location,
      'itemDate': parsedDate == null ? null : Timestamp.fromDate(parsedDate),
      'itemDateLabel': parsedDate == null ? values.itemDateLabel : null,
      'imageUrl': uploaded?.url,
      'imagePublicId': uploaded?.publicId,
      'ownerId': uid,
      'ownerName': profile.fullName,
      'ownerPhotoUrl': profile.photoUrl,
      'ownerUniversity': profile.university,
      'contactInfo': values.contactInfo,
      'status': 'open',
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<void> updateItem({
    required String itemId,
    required String title,
    required String description,
    required CampusItemType type,
    required String category,
    required String location,
    required String contactInfo,
    String? itemDateLabel,
    XFile? image,
    bool removeImage = false,
  }) async {
    final uid = _requireUid();
    final values = _validated(
      title: title,
      description: description,
      category: category,
      location: location,
      contactInfo: contactInfo,
    );
    final itemRef = _items.doc(itemId);
    final uploaded = await _uploadImage(image);
    final parsedDate = _parseDate(itemDateLabel);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(itemRef);
      if (!snapshot.exists) {
        throw const LostFoundException('This report is no longer available.');
      }
      if (snapshot.data()?['ownerId'] != uid) {
        throw const LostFoundException(
          'You can only edit reports you published.',
        );
      }

      final data = snapshot.data()!;
      String? imageUrl = data['imageUrl'] as String?;
      String? imagePublicId = data['imagePublicId'] as String?;
      if (uploaded != null) {
        imageUrl = uploaded.url;
        imagePublicId = uploaded.publicId;
      } else if (removeImage) {
        imageUrl = null;
        imagePublicId = null;
      }

      transaction.update(itemRef, <String, Object?>{
        'title': values.title,
        'description': values.description,
        'type': type == CampusItemType.lost ? 'lost' : 'found',
        'category': values.category,
        'location': values.location,
        'itemDate': parsedDate == null ? null : Timestamp.fromDate(parsedDate),
        'itemDateLabel': parsedDate == null ? values.itemDateLabel : null,
        'imageUrl': imageUrl,
        'imagePublicId': imagePublicId,
        'contactInfo': values.contactInfo,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> deleteItem(String itemId) async {
    final uid = _requireUid();
    final itemRef = _items.doc(itemId);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(itemRef);
      if (!snapshot.exists) return;
      if (snapshot.data()?['ownerId'] != uid) {
        throw const LostFoundException(
          'You can only delete reports you published.',
        );
      }
      transaction.delete(itemRef);
    });
  }

  Future<void> setResolved(String itemId, bool resolved) async {
    final uid = _requireUid();
    final itemRef = _items.doc(itemId);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(itemRef);
      if (!snapshot.exists) {
        throw const LostFoundException('This report is no longer available.');
      }
      if (snapshot.data()?['ownerId'] != uid) {
        throw const LostFoundException(
          'You can only update reports you published.',
        );
      }
      transaction.update(itemRef, <String, Object?>{
        'status': resolved ? 'resolved' : 'open',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  String _requireUid() {
    final uid = currentUserId;
    if (uid == null) {
      throw const LostFoundException('Sign in to manage Lost & Found reports.');
    }
    return uid;
  }

  Future<_UploadedImage?> _uploadImage(XFile? image) async {
    if (image == null) return null;
    final bytes = await image.readAsBytes();
    final url = await CloudinaryService.uploadBytes(bytes, image.name);
    if (!CampusProfileService.isUsableImageUrl(url)) {
      throw const LostFoundException(
        'Image upload failed. Check your Cloudinary configuration and try again.',
      );
    }
    return _UploadedImage(
      url: url!,
      publicId: CampusProfileService.publicIdFromCloudinaryUrl(url) ?? image.name,
    );
  }

  static _ValidatedValues _validated({
    required String title,
    required String description,
    required String category,
    required String location,
    required String contactInfo,
    String? itemDateLabel,
  }) {
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedCategory = category.trim();
    final trimmedLocation = location.trim();
    final trimmedContact = contactInfo.trim();

    if (trimmedTitle.isEmpty) {
      throw const LostFoundException('Enter the item name.');
    }
    if (trimmedCategory.isEmpty) {
      throw const LostFoundException('Choose a category.');
    }
    if (trimmedLocation.isEmpty) {
      throw const LostFoundException('Enter where the item was last seen.');
    }
    if (trimmedDescription.isEmpty) {
      throw const LostFoundException('Describe the item.');
    }
    if (trimmedContact.isEmpty) {
      throw const LostFoundException(
        'Add an email, phone number, or contact link.',
      );
    }

    return _ValidatedValues(
      title: trimmedTitle,
      description: trimmedDescription,
      category: trimmedCategory,
      location: trimmedLocation,
      contactInfo: trimmedContact,
      itemDateLabel: itemDateLabel?.trim(),
    );
  }

  static DateTime? _parseDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return DateTime.tryParse(value.trim());
  }
}

class _ValidatedValues {
  const _ValidatedValues({
    required this.title,
    required this.description,
    required this.category,
    required this.location,
    required this.contactInfo,
    this.itemDateLabel,
  });

  final String title;
  final String description;
  final String category;
  final String location;
  final String contactInfo;
  final String? itemDateLabel;
}

class _UploadedImage {
  const _UploadedImage({required this.url, required this.publicId});

  final String url;
  final String publicId;
}
