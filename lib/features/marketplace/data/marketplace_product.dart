import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class MarketplaceProduct {
  const MarketplaceProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.price,
    this.imageUrls = const <String>[],
    this.imagePublicIds = const <String>[],
    required this.sellerId,
    required this.sellerName,
    this.sellerPhotoUrl,
    this.sellerUniversity = '',
    this.sellerContact = '',
    this.createdAt,
    this.updatedAt,
    this.status = 'active',
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String? price;
  final List<String> imageUrls;
  final List<String> imagePublicIds;
  final String sellerId;
  final String sellerName;
  final String? sellerPhotoUrl;
  final String sellerUniversity;
  final String sellerContact;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;
  final String status;

  String get location => sellerUniversity.trim().isEmpty
      ? 'Campus community'
      : sellerUniversity.trim();

  String get priceLabel {
    final value = price?.trim() ?? '';
    if (value.isEmpty || value.toLowerCase() == 'free') {
      return 'Free / Exchange';
    }
    if (RegExp(r'^\d+(\.\d+)?$').hasMatch(value)) return '\$$value';
    return value;
  }

  bool get isAvailable => status != 'sold' && status != 'closed';

  bool isOwnedBy(String? uid) => uid != null && uid.isNotEmpty && sellerId == uid;

  IconData get icon {
    switch (category.toLowerCase()) {
      case 'textbooks':
        return Icons.menu_book_outlined;
      case 'electronics':
        return Icons.keyboard_outlined;
      case 'furniture':
        return Icons.lightbulb_outline;
      case 'services':
        return Icons.school_outlined;
      default:
        return Icons.shopping_bag_outlined;
    }
  }

  factory MarketplaceProduct.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    return MarketplaceProduct(
      id: _text(data['productId']) ?? doc.id,
      title: _text(data['title']) ?? 'Untitled item',
      description: _text(data['description']) ?? '',
      category: _text(data['category']) ?? 'Other',
      price: _text(data['price']),
      imageUrls: _stringList(data['imageUrls']),
      imagePublicIds: _stringList(data['imagePublicIds']),
      sellerId: _text(data['sellerId']) ?? '',
      sellerName: _text(data['sellerName']) ?? 'Student',
      sellerPhotoUrl: _text(data['sellerPhotoUrl']),
      sellerUniversity: _text(data['sellerUniversity']) ?? '',
      sellerContact: _text(data['sellerContact']) ?? '',
      createdAt: data['createdAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
      status: _text(data['status']) ?? 'active',
    );
  }

  static String? _text(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const <String>[];
    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}
