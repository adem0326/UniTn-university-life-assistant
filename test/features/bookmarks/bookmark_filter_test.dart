import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/bookmarks/data/bookmark_filter.dart';
import 'package:uni_tn/features/bookmarks/data/bookmark_item.dart';

void main() {
  BookmarkItem item({
    required BookmarkType type,
    required String title,
    String subtitle = 'Campus',
  }) {
    return BookmarkItem(
      type: type,
      id: 'id',
      title: title,
      subtitle: subtitle,
      savedAt: null,
    );
  }

  group('filterBookmarks', () {
    test('returns all items for an empty query', () {
      final items = [
        item(type: BookmarkType.post, title: 'Post A'),
        item(type: BookmarkType.event, title: 'Event B'),
      ];

      expect(filterBookmarks(items, '  '), hasLength(2));
    });

    test('filters by title, subtitle and type label', () {
      final items = [
        item(type: BookmarkType.post, title: 'Linear algebra notes'),
        item(
          type: BookmarkType.marketplace,
          title: 'Desk lamp',
          subtitle: 'Stanford',
        ),
        item(type: BookmarkType.event, title: 'HCI workshop'),
      ];

      expect(
        filterBookmarks(items, 'linear').single.title,
        'Linear algebra notes',
      );
      expect(filterBookmarks(items, 'stanford').single.title, 'Desk lamp');
      expect(filterBookmarks(items, 'Events').single.title, 'HCI workshop');
      expect(filterBookmarks(items, 'missing'), isEmpty);
    });
  });
}
