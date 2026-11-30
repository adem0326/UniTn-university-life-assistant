import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/lost_and_found/data/lost_found_item.dart';
import 'package:uni_tn/features/lost_and_found/data/lost_found_service.dart';

CampusItem _item({
  CampusItemType type = CampusItemType.lost,
  String status = 'open',
  String itemDateLabel = '',
  String ownerId = 'owner-1',
}) {
  return CampusItem(
    id: 'item-1',
    title: 'Blue water bottle',
    description: 'Left near the library.',
    type: type,
    category: 'Personal items',
    location: 'Library',
    itemDateLabel: itemDateLabel,
    ownerId: ownerId,
    ownerName: 'Alex Morgan',
    contactInfo: 'alex@example.com',
    status: status,
  );
}

void main() {
  group('CampusItem', () {
    test('formats status labels from type and status', () {
      expect(_item().statusLabel, 'LOST');
      expect(
        _item(type: CampusItemType.found, status: 'resolved').statusLabel,
        'FOUND • RESOLVED',
      );
    });

    test('falls back to the date label or Recently', () {
      expect(_item().time, 'Recently');
      expect(_item(itemDateLabel: '2026-11-29 10:30').time, '2026-11-29 10:30');
    });

    test('only recognizes the reporter as owner', () {
      expect(_item().isOwnedBy('owner-1'), isTrue);
      expect(_item().isOwnedBy('other-user'), isFalse);
      expect(_item().isOwnedBy(''), isFalse);
    });
  });

  group('LostFoundException', () {
    test('uses the message for both display and toString', () {
      const exception = LostFoundException('Enter the item name.');
      expect(exception.message, 'Enter the item name.');
      expect(exception.toString(), 'Enter the item name.');
    });
  });
}
