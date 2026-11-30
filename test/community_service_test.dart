import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/community/data/community_service.dart';

void main() {
  group('CommunityService image URL validation', () {
    test('accepts a secure Cloudinary URL', () {
      expect(
        CommunityService.isUsableImageUrl(
          'https://res.cloudinary.com/demo/image/upload/v1/post.jpg',
        ),
        isTrue,
      );
    });

    test('rejects the Cloudinary fallback placeholder URL', () {
      expect(
        CommunityService.isUsableImageUrl(
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
        ),
        isFalse,
      );
    });

    test('rejects empty and non-Cloudinary URLs', () {
      expect(CommunityService.isUsableImageUrl(null), isFalse);
      expect(CommunityService.isUsableImageUrl(''), isFalse);
      expect(
        CommunityService.isUsableImageUrl('http://res.cloudinary.com/post.jpg'),
        isFalse,
      );
    });
  });

  group('CommunityProfile', () {
    test('uses the authenticated email when the profile is missing', () {
      final profile = CommunityProfile.fromDocument(
        null,
        uid: 'uid-1',
        fallbackEmail: 'student@example.com',
      );

      expect(profile.uid, 'uid-1');
      expect(profile.name, 'student@example.com');
      expect(profile.email, 'student@example.com');
      expect(profile.university, isEmpty);
      expect(profile.photoUrl, isNull);
    });
  });
}
