import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/marketplace/data/marketplace_product.dart';
import 'package:uni_tn/features/marketplace/data/marketplace_service.dart';

MarketplaceProduct _product({
  String price = '25',
  String status = 'active',
  String sellerId = 'seller-1',
  String university = 'UniTN',
}) {
  return MarketplaceProduct(
    id: 'product-1',
    title: 'Calculus textbook',
    description: 'Good condition.',
    category: 'Textbooks',
    price: price,
    sellerId: sellerId,
    sellerName: 'Alex Morgan',
    sellerUniversity: university,
    status: status,
  );
}

void main() {
  group('MarketplaceProduct', () {
    test('formats price labels', () {
      expect(_product(price: '25').priceLabel, r'$25');
      expect(_product(price: 'free').priceLabel, 'Free / Exchange');
      expect(_product(price: 'Negotiable').priceLabel, 'Negotiable');
    });

    test('derives availability and campus location', () {
      expect(_product().isAvailable, isTrue);
      expect(_product(status: 'sold').isAvailable, isFalse);
      expect(_product().location, 'UniTN');
      expect(_product(university: '  ').location, 'Campus community');
    });

    test('only recognizes the seller as owner', () {
      expect(_product().isOwnedBy('seller-1'), isTrue);
      expect(_product().isOwnedBy('other-user'), isFalse);
      expect(_product().isOwnedBy(null), isFalse);
    });
  });

  group('MarketplaceException', () {
    test('uses the message for both display and toString', () {
      const exception = MarketplaceException('Sign in to sell an item.');
      expect(exception.message, 'Sign in to sell an item.');
      expect(exception.toString(), 'Sign in to sell an item.');
    });
  });
}
