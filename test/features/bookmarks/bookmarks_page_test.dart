import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/bookmarks/data/bookmark_item.dart';
import 'package:uni_tn/features/bookmarks/data/bookmark_service.dart';
import 'package:uni_tn/features/bookmarks/presentation/pages/bookmarks_page.dart';

void main() {
  testWidgets('Bookmarks page shows, filters and removes saved items', (
    tester,
  ) async {
    final service = _FakeBookmarkService();
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: BookmarksPage(service: service)));
    await tester.pumpAndSettle();

    expect(find.text('Linear algebra notes'), findsOneWidget);
    expect(find.text('Campus career fair'), findsOneWidget);
    expect(find.byKey(const Key('bookmark_item_post_p1')), findsOneWidget);
    expect(find.byKey(const Key('bookmark_item_event_e1')), findsOneWidget);

    final eventFilter = find.byKey(const Key('bookmark_filter_event'));
    await tester.ensureVisible(eventFilter);
    await tester.pumpAndSettle();
    await tester.tap(eventFilter);
    await tester.pumpAndSettle();
    expect(find.text('Linear algebra notes'), findsNothing);
    expect(find.text('Campus career fair'), findsOneWidget);

    final allFilter = find.byKey(const Key('bookmark_filter_All'));
    await tester.ensureVisible(allFilter);
    await tester.pumpAndSettle();
    await tester.tap(allFilter);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('bookmarks_search_field')),
      'linear',
    );
    await tester.pumpAndSettle();
    expect(find.text('Campus career fair'), findsNothing);
    expect(find.text('Linear algebra notes'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bookmark_remove_post_p1')));
    await tester.pumpAndSettle();
    expect(service.removedItems, contains('BookmarkType.post:p1'));
  });
}

class _FakeBookmarkService extends BookmarkService {
  @override
  String? get currentUserId => 'test-uid';

  final List<String> removedItems = <String>[];

  @override
  Stream<List<BookmarkItem>> watchItems(String uid) {
    return Stream.value([
      BookmarkItem(
        type: BookmarkType.post,
        id: 'p1',
        title: 'Linear algebra notes',
        subtitle: 'Alex • University',
        savedAt: null,
      ),
      BookmarkItem(
        type: BookmarkType.event,
        id: 'e1',
        title: 'Campus career fair',
        subtitle: 'Main hall',
        savedAt: null,
      ),
    ]);
  }

  @override
  Future<void> remove(BookmarkType type, String itemId) async {
    removedItems.add('$type:$itemId');
  }
}
