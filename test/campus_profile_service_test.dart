import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/core/services/campus_profile_service.dart';

void main() {
  group('CampusProfileService image validation', () {
    test('accepts secure Cloudinary URLs', () {
      expect(
        CampusProfileService.isUsableImageUrl(
          'https://res.cloudinary.com/demo/image/upload/v1710000000/items/photo.jpg',
        ),
        isTrue,
      );
    });

    test('rejects fallback and non-Cloudinary URLs', () {
      expect(CampusProfileService.isUsableImageUrl(null), isFalse);
      expect(CampusProfileService.isUsableImageUrl(''), isFalse);
      expect(
        CampusProfileService.isUsableImageUrl(
          'https://images.unsplash.com/photo-1534528741775',
        ),
        isFalse,
      );
      expect(
        CampusProfileService.isUsableImageUrl('http://res.cloudinary.com/x.jpg'),
        isFalse,
      );
    });

    test('derives a public id from a Cloudinary URL', () {
      expect(
        CampusProfileService.publicIdFromCloudinaryUrl(
          'https://res.cloudinary.com/demo/image/upload/v1710000000/items/photo.jpg',
        ),
        'items/photo',
      );
      expect(
        CampusProfileService.publicIdFromCloudinaryUrl(
          'https://res.cloudinary.com/demo/image/upload/photo.png',
        ),
        'photo',
      );
      expect(
        CampusProfileService.publicIdFromCloudinaryUrl(
          'https://images.unsplash.com/photo-1',
        ),
        isNull,
      );
    });
  });

  group('CampusUserProfile', () {
    test('uses the fallback email when the profile is missing', () {
      final profile = CampusUserProfile.fromDocument(
        null,
        uid: 'uid-1',
        fallbackEmail: 'student@example.com',
      );

      expect(profile.uid, 'uid-1');
      expect(profile.fullName, 'student@example.com');
      expect(profile.email, 'student@example.com');
      expect(profile.university, isEmpty);
      expect(profile.photoUrl, isNull);
    });
  });
}
