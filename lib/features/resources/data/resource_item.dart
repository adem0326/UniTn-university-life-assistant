import 'package:cloud_firestore/cloud_firestore.dart';

class ResourceItem {
  const ResourceItem({
    required this.id,
    required this.title,
    required this.fileUrl,
    required this.uploadedBy,
    this.createdAt,
  });

  final String id;
  final String title;
  final String fileUrl;
  final String uploadedBy;
  final Timestamp? createdAt;

  factory ResourceItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return ResourceItem(
      id: doc.id,
      title: _text(data['title'], fallback: 'Untitled Resource'),
      fileUrl: _text(data['fileUrl']),
      uploadedBy: _text(data['uploadedBy'], fallback: 'Unknown'),
      createdAt: data['createdAt'] is Timestamp
          ? data['createdAt'] as Timestamp
          : null,
    );
  }

  static String _text(Object? value, {String fallback = ''}) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return fallback;
  }
}
