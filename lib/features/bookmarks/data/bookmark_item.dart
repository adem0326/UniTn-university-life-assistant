import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum BookmarkType {
  post,
  marketplace,
  event,
  resource,
  studyGroup,
  lostFound;

  String get collectionName => switch (this) {
    BookmarkType.post => 'bookmarks',
    BookmarkType.marketplace => 'marketplaceBookmarks',
    BookmarkType.event => 'savedEvents',
    BookmarkType.resource => 'savedResources',
    BookmarkType.studyGroup => 'savedGroups',
    BookmarkType.lostFound => 'savedLostFound',
  };

  String get label => switch (this) {
    BookmarkType.post => 'Posts',
    BookmarkType.marketplace => 'Marketplace',
    BookmarkType.event => 'Events',
    BookmarkType.resource => 'Resources',
    BookmarkType.studyGroup => 'Study Groups',
    BookmarkType.lostFound => 'Lost & Found',
  };

  IconData get icon => switch (this) {
    BookmarkType.post => Icons.article_outlined,
    BookmarkType.marketplace => Icons.shopping_bag_outlined,
    BookmarkType.event => Icons.event_outlined,
    BookmarkType.resource => Icons.picture_as_pdf_outlined,
    BookmarkType.studyGroup => Icons.groups_outlined,
    BookmarkType.lostFound => Icons.search_outlined,
  };
}

class BookmarkItem {
  const BookmarkItem({
    required this.type,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.savedAt,
    this.imageUrl,
    this.available = true,
  });

  final BookmarkType type;
  final String id;
  final String title;
  final String subtitle;
  final Timestamp? savedAt;
  final String? imageUrl;
  final bool available;
}
