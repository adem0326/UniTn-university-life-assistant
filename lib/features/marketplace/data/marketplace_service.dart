import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/campus_profile_service.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../bookmarks/data/bookmark_item.dart';
import '../../bookmarks/data/bookmark_service.dart';
import 'marketplace_product.dart';

class MarketplaceException implements Exception {
  const MarketplaceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MarketplaceService {
  final CampusProfileService _profiles = CampusProfileService();
  final BookmarkService _bookmarkService = BookmarkService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection('marketplace_products');

  String? get currentUserId => _profiles.currentUserId;

  Stream<User?> get authStateChanges => _profiles.authStateChanges;

  Stream<List<MarketplaceProduct>> watchProducts() {
    try {
      return _products
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map(MarketplaceProduct.fromFirestore)
            .toList(growable: false);
      });
    } on Object catch (error) {
      return Stream<List<MarketplaceProduct>>.error(error);
    }
  }

  Future<MarketplaceProduct?> getProduct(String productId) async {
    final doc = await _products.doc(productId).get();
    if (!doc.exists) return null;
    return MarketplaceProduct.fromFirestore(doc);
  }

  Stream<Set<String>> watchBookmarks(String uid) {
    return _bookmarkService.watchIds(BookmarkType.marketplace, uid);
  }

  Future<void> publishProduct({
    required String title,
    required String description,
    required String category,
    String? price,
    required String contactInfo,
    XFile? image,
  }) async {
    final uid = _requireUid();
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedCategory = category.trim();
    final trimmedContact = contactInfo.trim();

    if (trimmedTitle.isEmpty) {
      throw const MarketplaceException('Enter a product title.');
    }
    if (trimmedCategory.isEmpty) {
      throw const MarketplaceException('Choose a category.');
    }
    if (trimmedDescription.isEmpty) {
      throw const MarketplaceException('Enter a description.');
    }
    if (trimmedContact.isEmpty) {
      throw const MarketplaceException(
        'Add an email, phone number, or contact link.',
      );
    }

    final uploaded = await _uploadImage(image);
    final profile = await _profiles.getProfile(uid);
    final productRef = _products.doc();
    final now = FieldValue.serverTimestamp();

    await productRef.set(<String, Object?>{
      'productId': productRef.id,
      'title': trimmedTitle,
      'description': trimmedDescription,
      'price': _cleanPrice(price),
      'category': trimmedCategory,
      'imageUrls': uploaded == null ? <String>[] : <String>[uploaded.url],
      'imagePublicIds':
          uploaded == null ? <String>[] : <String>[uploaded.publicId],
      'sellerId': uid,
      'sellerName': profile.fullName,
      'sellerPhotoUrl': profile.photoUrl,
      'sellerUniversity': profile.university,
      'sellerContact': trimmedContact,
      'createdAt': now,
      'updatedAt': now,
      'status': 'active',
    });
  }

  Future<void> updateProduct({
    required String productId,
    required String title,
    required String description,
    required String category,
    String? price,
    required String contactInfo,
    XFile? image,
  }) async {
    final uid = _requireUid();
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedCategory = category.trim();
    final trimmedContact = contactInfo.trim();

    if (trimmedTitle.isEmpty) {
      throw const MarketplaceException('Enter a product title.');
    }
    if (trimmedCategory.isEmpty) {
      throw const MarketplaceException('Choose a category.');
    }
    if (trimmedDescription.isEmpty) {
      throw const MarketplaceException('Enter a description.');
    }
    if (trimmedContact.isEmpty) {
      throw const MarketplaceException(
        'Add an email, phone number, or contact link.',
      );
    }

    final productRef = _products.doc(productId);
    final uploaded = await _uploadImage(image);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(productRef);
      if (!snapshot.exists) {
        throw const MarketplaceException('This product is no longer available.');
      }
      if (snapshot.data()?['sellerId'] != uid) {
        throw const MarketplaceException(
          'You can only edit products you published.',
        );
      }

      final data = snapshot.data()!;
      final imageUrls = uploaded == null
          ? _readStringList(data['imageUrls'])
          : <String>[uploaded.url];
      final imagePublicIds = uploaded == null
          ? _readStringList(data['imagePublicIds'])
          : <String>[uploaded.publicId];

      transaction.update(productRef, <String, Object?>{
        'title': trimmedTitle,
        'description': trimmedDescription,
        'price': _cleanPrice(price),
        'category': trimmedCategory,
        'imageUrls': imageUrls,
        'imagePublicIds': imagePublicIds,
        'sellerContact': trimmedContact,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> deleteProduct(String productId) async {
    final uid = _requireUid();
    final productRef = _products.doc(productId);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(productRef);
      if (!snapshot.exists) return;
      if (snapshot.data()?['sellerId'] != uid) {
        throw const MarketplaceException(
          'You can only delete products you published.',
        );
      }
      transaction.delete(productRef);
    });
  }

  Future<void> toggleBookmark(String productId) async {
    await _bookmarkService.toggle(BookmarkType.marketplace, productId);
  }

  String _requireUid() {
    final uid = currentUserId;
    if (uid == null) {
      throw const MarketplaceException('Sign in to manage marketplace items.');
    }
    return uid;
  }

  Future<_UploadedImage?> _uploadImage(XFile? image) async {
    if (image == null) return null;
    final bytes = await image.readAsBytes();
    final url = await CloudinaryService.uploadBytes(bytes, image.name);
    if (!CampusProfileService.isUsableImageUrl(url)) {
      throw const MarketplaceException(
        'Image upload failed. Check your Cloudinary configuration and try again.',
      );
    }
    return _UploadedImage(
      url: url!,
      publicId:
          CampusProfileService.publicIdFromCloudinaryUrl(url) ?? image.name,
    );
  }

  static String? _cleanPrice(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _readStringList(Object? value) {
    if (value is! List) return const <String>[];
    return value.whereType<String>().toList(growable: false);
  }
}

class _UploadedImage {
  const _UploadedImage({required this.url, required this.publicId});

  final String url;
  final String publicId;
}
