import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/services/cloudinary_service.dart';
import 'resource_item.dart';

class ResourceException implements Exception {
  const ResourceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResourceService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _resources =>
      _firestore.collection('resources');

  Stream<List<ResourceItem>> watchResources() {
    try {
      return _resources
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(ResourceItem.fromFirestore)
                .toList(growable: false),
          );
    } on Object catch (error) {
      return Stream<List<ResourceItem>>.error(error);
    }
  }

  Future<ResourceItem?> getResource(String resourceId) async {
    final doc = await _resources.doc(resourceId).get();
    if (!doc.exists) return null;
    return ResourceItem.fromFirestore(doc);
  }

  Future<void> uploadResource({
    required Uint8List bytes,
    required String fileName,
    required String uploadedBy,
  }) async {
    final url = await CloudinaryService.uploadBytes(bytes, fileName);
    if (url == null || url.trim().isEmpty) {
      throw const ResourceException(
        'Upload failed. Check your Cloudinary configuration and try again.',
      );
    }
    try {
      await _resources.add(<String, Object?>{
        'title': fileName,
        'fileUrl': url,
        'uploadedBy': uploadedBy,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on Object catch (error) {
      throw ResourceException('Could not save resource. $error');
    }
  }
}
