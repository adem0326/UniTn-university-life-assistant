import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum CampusItemType { lost, found }

class CampusItem {
  const CampusItem({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.category,
    required this.location,
    this.itemDate,
    this.itemDateLabel,
    this.imageUrl,
    this.imagePublicId,
    required this.ownerId,
    required this.ownerName,
    this.ownerPhotoUrl,
    this.ownerUniversity = '',
    this.contactInfo = '',
    this.status = 'open',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final CampusItemType type;
  final String category;
  final String location;
  final Timestamp? itemDate;
  final String? itemDateLabel;
  final String? imageUrl;
  final String? imagePublicId;
  final String ownerId;
  final String ownerName;
  final String? ownerPhotoUrl;
  final String ownerUniversity;
  final String contactInfo;
  final String status;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  bool get isLost => type == CampusItemType.lost;
  bool get isResolved => status == 'resolved';

  String get statusLabel {
    final base = isLost ? 'LOST' : 'FOUND';
    return isResolved ? '$base • RESOLVED' : base;
  }

  String get time {
    final date = itemDate?.toDate() ?? createdAt?.toDate();
    if (date != null) {
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '${date.day}/${date.month}/${date.year} • $hour:$minute';
    }
    final label = itemDateLabel?.trim() ?? '';
    return label.isEmpty ? 'Recently' : label;
  }

  bool isOwnedBy(String? uid) => uid != null && uid.isNotEmpty && ownerId == uid;

  IconData get icon {
    final value = category.toLowerCase();
    if (value.contains('card') || value.contains('id')) {
      return Icons.badge_outlined;
    }
    if (value.contains('electronic')) return Icons.headphones_outlined;
    if (value.contains('book') || value.contains('note')) {
      return Icons.menu_book_outlined;
    }
    if (value.contains('clothing')) return Icons.checkroom_outlined;
    return Icons.water_drop_outlined;
  }

  factory CampusItem.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawType = _text(data['type'])?.toLowerCase() ?? 'lost';

    return CampusItem(
      id: _text(data['itemId']) ?? doc.id,
      title: _text(data['title']) ?? 'Untitled item',
      description: _text(data['description']) ?? '',
      type: rawType == 'found' ? CampusItemType.found : CampusItemType.lost,
      category: _text(data['category']) ?? 'Other',
      location: _text(data['location']) ?? 'Campus',
      itemDate: data['itemDate'] as Timestamp?,
      itemDateLabel: _text(data['itemDateLabel']),
      imageUrl: _text(data['imageUrl']),
      imagePublicId: _text(data['imagePublicId']),
      ownerId: _text(data['ownerId']) ?? '',
      ownerName: _text(data['ownerName']) ?? 'Student',
      ownerPhotoUrl: _text(data['ownerPhotoUrl']),
      ownerUniversity: _text(data['ownerUniversity']) ?? '',
      contactInfo: _text(data['contactInfo']) ?? '',
      status: _text(data['status']) ?? 'open',
      createdAt: data['createdAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
    );
  }

  static String? _text(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }
}
