import 'package:cloud_firestore/cloud_firestore.dart';

class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.description,
    required this.university,
    required this.category,
    this.imageUrl,
    this.imagePublicId,
    required this.creatorId,
    required this.creatorName,
    this.createdAt,
    this.updatedAt,
    this.isImportant = false,
    this.status = 'active',
  });

  final String id;
  final String title;
  final String description;
  final String university;
  final String category;
  final String? imageUrl;
  final String? imagePublicId;
  final String creatorId;
  final String creatorName;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;
  final bool isImportant;
  final String status;

  bool isOwnedBy(String? uid) =>
      uid != null && uid.isNotEmpty && creatorId == uid;

  factory Announcement.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};

    return Announcement(
      id: _text(data['announcementId']) ?? doc.id,
      title: _text(data['title']) ?? 'Untitled announcement',
      description: _text(data['description']) ?? '',
      university: _text(data['university']) ?? '',
      category: _text(data['category']) ?? 'General',
      imageUrl: _text(data['imageUrl']),
      imagePublicId: _text(data['imagePublicId']),
      creatorId: _text(data['creatorId']) ?? '',
      creatorName: _text(data['creatorName']) ?? 'Student',
      createdAt: data['createdAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
      isImportant: data['isImportant'] == true,
      status: _text(data['status']) ?? 'active',
    );
  }

  static String? _text(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }
}
