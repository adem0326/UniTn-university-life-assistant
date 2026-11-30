import 'bookmark_item.dart';

List<BookmarkItem> filterBookmarks(List<BookmarkItem> items, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return List<BookmarkItem>.unmodifiable(items);

  return items
      .where(
        (item) =>
            item.title.toLowerCase().contains(normalized) ||
            item.subtitle.toLowerCase().contains(normalized) ||
            item.type.label.toLowerCase().contains(normalized),
      )
      .toList(growable: false);
}
